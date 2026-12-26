extends TestCase
## Chạm bãi cỏ thì rồng gần đó chạy lại.

const PranksTest := preload("res://tests/unit/test_dragon_pranks.gd")
const STEP: float = 1.0 / 30


func _call(scene: PranksTest.Scene) -> HerdCall:
	var out := HerdCall.new(scene.paths, scene.herd)
	scene.host.add_child(out)
	return out


func _run(scene: PranksTest.Scene) -> void:
	for i: int in 600:
		for view: DragonView in scene.herd.values() as Array[DragonView]:
			if view._walk != null and view._walk.is_valid():
				view._walk.custom_step(STEP)


func test_free_dragons_nearby_gather_around_the_spot() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var herd: Array[DragonView] = []
	for i: int in 5:
		herd.append(scene.add(["DRG_006", "DRG_001", "DRG_011", "DRG_016", "DRG_021"][i], Vector3(-4.0 + i * 2.0, 0, -3)))
	herd[1].mood = MoodRules.Mood.ASLEEP
	var spot := IslandCamera.CENTER + Vector3(0, 0, 1)
	var calls := _call(scene)
	equal(calls.beckon(spot), HerdCall.MOST, "only a few come")
	check(not herd[1]._is_walking(), "a sleeping one sleeps on")
	var came: Array[DragonView] = herd.filter(func(view: DragonView) -> bool: return view._is_walking())
	_run(scene)
	for view: DragonView in came:
		check(view.position.distance_to(spot) < view.model().reach + 0.8, "%s stands close" % view.dragon_id)
		equal(view._clips.current_animation, "happy", "%s is glad" % view.dragon_id)
		for other: DragonView in came:
			check(other == view or other.position.distance_to(view.position) > 0.9, "nobody shares a place")
	scene.host.free()
	Settings.reduced_motion = before


func test_a_second_tap_turns_them_around() -> void:
	var before := Settings.reduced_motion
	Settings.reduced_motion = false
	var scene := PranksTest.Scene.new()
	var one := scene.add("DRG_006", Vector3.ZERO)
	var calls := _call(scene)
	equal(calls.beckon(IslandCamera.CENTER + Vector3(5, 0, 0)), 1, "it sets off")
	var other := IslandCamera.CENTER + Vector3(-4, 0, 0)
	equal(calls.beckon(other), 1, "it can change its mind on the way")
	_run(scene)
	check(one.position.distance_to(other) < one.model().reach + 0.8, "it ends at the second spot")
	one._halt()
	one._walk = null
	Settings.reduced_motion = true
	equal(calls.beckon(other), 0, "reduced motion: nobody runs")
	scene.host.free()
	Settings.reduced_motion = before
