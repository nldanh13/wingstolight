extends TestCase
## Vòng nút gợi ý trên đầu con rồng vừa chạm.

const PranksTest := preload("res://tests/unit/test_dragon_pranks.gd")


func _menu(scene: PranksTest.Scene, card: BottomCard) -> DragonMenu:
	scene.host.add_child(card)
	card.show()
	var menu := DragonMenu.new(scene.camera, scene.pranks, card)
	scene.host.add_child(menu)
	return menu


func test_only_offers_what_the_dragon_can_do_now() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	equal(scene.pranks.offers(one), PackedStringArray(["stroke", "show_off", "fetch", "bathe"]), "nobody near to tease")
	var other := scene.add("DRG_001", Vector3(2.6, 0, 0))
	equal(scene.pranks.offers(one), PackedStringArray(["stroke", "show_off", "tease", "fetch", "bathe"]), "a friend is near")
	one.mood = MoodRules.Mood.ASLEEP
	equal(scene.pranks.offers(one), PackedStringArray(["stroke"]), "asleep: only a gentle stroke")
	one.mood = MoodRules.Mood.FREE
	scene.pranks.start(other, one)
	check(scene.pranks.offers(one).is_empty(), "busy in a prank")
	scene.pranks._clock.stop()
	scene.pranks._think()
	check(not scene.pranks._clock.is_stopped(), "keeps thinking of pranks after this one")
	scene.pranks._stop()
	Settings.reduced_motion = true
	equal(scene.pranks.offers(one), PackedStringArray(["stroke"]), "reduced motion")
	scene.host.free()
	Settings.reduced_motion = before


func test_buttons_follow_the_dragon_and_close_with_the_card() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	scene.add("DRG_001", Vector3(2.6, 0, 0))
	var card := BottomCard.new()
	var menu := _menu(scene, card)
	menu.open(one)
	check(menu.visible, "opens")
	equal(menu.get_child_count(), 5, "one button for each trick")
	for node: Node in menu.get_children():
		var button := node as Button
		check(button != null and not button.accessibility_name.is_empty(), "%s can be read aloud" % node.name)
	var spot := (menu.get_child(0) as Control).position
	one.position.x += 1.0
	menu._follow()
	check((menu.get_child(0) as Control).position != spot, "follows the dragon")
	card.hide()
	menu._process(0.1)
	check(not menu.visible, "closes with the card")
	card.show()
	menu.open(one)
	scene.herd.erase(one.dragon_id)
	one.free()
	menu._process(0.1)
	check(not menu.visible, "closes when the dragon leaves")
	scene.host.free()
	Settings.reduced_motion = before


func test_each_button_does_its_trick() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	var friend := scene.add("DRG_001", Vector3(2.6, 0, 0))
	var card := BottomCard.new()
	var menu := _menu(scene, card)
	menu.open(one)
	(menu.get_node("stroke") as Button).pressed.emit()
	check(one.clips().current_animation in ["happy", "stretch"] and card.visible, "enjoys it, card stays")
	(menu.get_node("show_off") as Button).pressed.emit()
	equal(one.clips().current_animation, "breathe", "shows its breath")
	friend._gesture_ends = 0
	(menu.get_node("tease") as Button).pressed.emit()
	check(not card.visible, "card makes room")
	check(scene.pranks.is_busy() or one._is_walking(), "sneaks up or starts at once")
	scene.pranks._stop()
	one._halt()
	one._walk = null
	scene.pranks.ask(one, "bathe")
	check(one.held and scene.pranks.is_busy(), "off to the sea")
	var swam: Array[bool] = [false]
	scene.finish(func() -> void:
		var dip := DragonDip.of(one)
		swam[0] = swam[0] or dip != null and dip.phase == DragonDip.Phase.SWIM)
	check(swam[0] and not one.held, "swims and comes back")
	scene.host.free()
	Settings.reduced_motion = before


func test_a_dragon_fetches_the_ball_and_brings_it_home() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	var home := one.position
	scene.pranks.ask(one, "fetch")
	check(one.held and scene.pranks.is_busy(), "ready to run")
	var ball := scene.pranks._play.ball
	var seen: Dictionary[String, float] = {"far": 0.0, "carried": 0.0}
	scene.finish(func() -> void:
		seen["far"] = maxf(seen["far"], one.position.distance_to(home))
		if is_instance_valid(ball) and ball._carrier == one:
			seen["carried"] += 1.0)
	check(seen["far"] > 1.5, "runs after it: %.1f" % seen["far"])
	check(seen["carried"] > 10, "carries it in its mouth")
	check(one.position.distance_to(home) < 0.3 and not one.held, "back where it started, free")
	# Bị nhấc lên giữa chừng thì bóng biến mất, không theo mãi trong miệng.
	scene.pranks.ask(one, "fetch")
	ball = scene.pranks._play.ball
	ball.carry(one)
	var grip: RemoteTransform3D = ball._hook.get_child(0)
	one.rotation.y += 1.0
	check(grip.get_node(grip.remote_path) == ball and grip.global_position.distance_to(DragonPranks.mouth(one)) < 0.2, "held at the tip of its nose")
	scene.pranks._stop()
	check(ball._carrier == null and not one.held, "stopping lets the ball go")
	scene.host.free()
	Settings.reduced_motion = before


func test_a_friend_races_for_the_ball() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	var friend := scene.add("DRG_001", Vector3(2.8, 0, 0))
	var home := one.position
	scene.pranks.ask(one, "fetch")
	check(friend.held and scene.pranks._play.helper == friend, "the friend joins in")
	var seen: Dictionary[String, float] = {"far": 0.0, "close": INF}
	scene.finish(func() -> void:
		seen["far"] = maxf(seen["far"], friend.position.distance_to(home))
		seen["close"] = minf(seen["close"], friend.position.distance_to(one.position)))
	check(seen["far"] > 2.8, "it runs too: %.1f" % seen["far"])
	check(seen["close"] > 0.9, "they never run through each other: %.1f" % seen["close"])
	check(not one.held and not friend.held, "both are free")
	check(one._clips.current_animation in [&"nose_touch", &"greet_bow"], "they greet: %s" % one._clips.current_animation)
	scene.host.free()
	Settings.reduced_motion = before


func test_a_sleeping_dragon_can_be_poked_and_a_working_one_cheered() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	one.mood = MoodRules.Mood.ASLEEP
	one.model().rest = &"sleep"
	equal(scene.pranks.offers(one), PackedStringArray(["stroke", "nudge"]), "asleep: stroke or poke")
	var seen: PackedStringArray = []
	for i: int in 4:
		scene.pranks.ask(one, "nudge")
		seen.append(one._clips.current_animation)
		equal(PackedStringArray(one._clips.get_queue()), PackedStringArray(["sleep"]), "goes back to sleep")
	equal(seen, PackedStringArray(["yawn", "shy_turn", "breathe", "yawn"]), "grumpier each time, then calm again")
	one.mood = MoodRules.Mood.WORKING
	one.model().rest = &"work"
	equal(scene.pranks.offers(one), PackedStringArray(["stroke", "cheer_on"]), "at work: stroke or cheer")
	scene.pranks.ask(one, "cheer_on")
	equal(one._clips.current_animation, "happy", "jumps for joy")
	equal(PackedStringArray(one._clips.get_queue()), PackedStringArray(["work"]), "and goes on working")
	scene.host.free()
	Settings.reduced_motion = before


func test_the_leader_comes_to_stroke_the_dragon() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	var people := IslandPeople.new(scene.paths, scene.herd)
	scene.host.add_child(people)
	people.leader = PersonView.new(PersonModel.Look.LEADER_F, scene.paths, one.position + Vector3(5, 0, 0))
	people.add_child(people.leader)
	scene.pranks.caress = people.pet_now
	scene.pranks.ask(one, "stroke")
	check(people.leader.is_walking(), "the leader sets off")
	check(not one._is_walking() and one._rest.time_left > 3.0, "the dragon waits")
	people.leader._walk.custom_step(20.0)
	check(people.leader.position.distance_to(one.position) < one.arm_length() * 1.2, "stands within reach")
	equal(people.leader.model.find_child("Clips", true, false).current_animation, "pet", "strokes")
	equal(one._clips.current_animation, "happy", "the dragon enjoys it")
	# Con ngủ thì được xoa nhẹ mà không tỉnh.
	one.mood = MoodRules.Mood.ASLEEP
	one.model().rest = &"sleep"
	one.model().play(&"sleep")
	scene.pranks.ask(one, "stroke")
	if people.leader.is_walking():
		people.leader._walk.custom_step(20.0)
	equal(one._clips.current_animation, "sleep", "sleeps on")
	people.leader.position = one.position + Vector3(40, 0, 0)
	check(not people.pet_now(one, func() -> void: pass), "too far away: only hearts")
	scene.host.free()
	Settings.reduced_motion = before


func test_the_petted_dragon_strolls_along_with_the_leader() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	var people := IslandPeople.new(scene.paths, scene.herd)
	scene.host.add_child(people)
	people.leader = PersonView.new(PersonModel.Look.LEADER_F, scene.paths, one.position + Vector3(one.arm_length(), 0, 0))
	people.add_child(people.leader)
	people._pet_asked(one.dragon_id, func() -> void: pass)
	one.model().play(&"idle")
	one.attend(5.0)
	check(people._walk_together() and not people.leader.is_walking(), "waits while the player is choosing")
	one._attended_until = 0
	check(people._walk_together(), "sets off")
	check(people.leader.is_walking() and one._is_walking(), "both walk")
	var start := people.leader.position
	var nearest := INF
	var farthest := 0.0
	for i: int in 300:
		if people.leader.is_walking():
			people.leader._walk.custom_step(0.05)
		if one._is_walking():
			one._walk.custom_step(0.05)
		var gap := people.leader.position.distance_to(one.position)
		nearest = minf(nearest, gap)
		farthest = maxf(farthest, gap)
	check(not people.leader.is_walking() and not one._is_walking(), "both arrive")
	check(start.distance_to(people.leader.position) > 3.0, "a real stroll")
	check(nearest > one.arm_length() * 0.8, "never walks into the leader: %.2f of %.2f" % [nearest, one.arm_length()])
	check(farthest < 5.0, "keeps up: %.2f" % farthest)
	equal(one._clips.current_animation, "happy", "glad to catch up")
	check(not people._walk_together(), "only one stroll for each petting")
	scene.host.free()
	Settings.reduced_motion = before
