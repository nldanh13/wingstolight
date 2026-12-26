extends TestCase

const Models := preload("res://tests/unit/test_models.gd")


## Xoay rồng ở từng khung hình. Đo trên lưới đã chạy clip, vì hộp ở dáng nghỉ
## không tính tầm cánh vươn lên và vòng đuôi quét xuống mép khung.
func _check_turn(id: String, age: DragonState.Age, width: int, frame: int, yaw: float, variants: Array[String] = [], clip: StringName = &"happy") -> void:
	var dragon := DragonState.new()
	dragon.species_id = id
	dragon.age = age
	for part: String in variants:
		dragon.known_genes[part] = "variant"
	var stage := DragonStage.new(dragon, "")
	Settings.add_child(stage)
	var scene := stage.get_child(-1) as DragonDiorama
	scene.size = Vector2(width, 288)
	scene.model.rotation_degrees.y = yaw
	scene.model._player.play(clip, 0.0)
	scene.model._player.seek(frame / 30.0, true)
	var bounds := Models._projected_bounds(scene.model, scene._camera, false)
	var inside := Rect2(Vector2.ZERO, scene._view.size).grow(-2.0)
	check(bounds.has_area() and inside.encloses(bounds), "%s age %d width %d %s frame %d: %s" % [id, age, width, clip, frame, bounds])
	stage.free()


## Kéo bục trong cú nhảy mừng. Đo sau nhiều khung liên tiếp để tính cả độ trễ
## của đuôi, vì đặt thẳng góc cuối sẽ bỏ qua quán tính lúc xoay.
func test_dragging_the_stage_keeps_the_moving_tail_inside() -> void:
	for id: String in ["DRG_026", "DRG_029", "DRG_030"]:
		var dragon := DragonState.new()
		dragon.species_id = id
		dragon.age = DragonState.Age.ADULT
		var stage := DragonStage.new(dragon, "")
		Settings.add_child(stage)
		var scene := stage.get_child(-1) as DragonDiorama
		scene.size = Vector2(234, 288)
		var model := scene.model
		var spirit := model.spirit()
		spirit.curious = false
		var skeleton := spirit.get_skeleton()
		model.clips().play(&"happy", 0.0)
		var pose: Array[Quaternion] = []
		for frame: int in 55:
			# Như Skeleton3D, trả xương về tư thế trước lớp chuyển động phụ.
			for bone: int in pose.size():
				skeleton.set_bone_pose_rotation(bone, pose[bone])
			model.clips().seek(frame / 60.0, true)
			pose.clear()
			for bone: int in skeleton.get_bone_count():
				pose.append(skeleton.get_bone_pose_rotation(bone))
			model.rotation_degrees.y = -45.0 + frame * 5.0
			spirit._process_modification_with_delta(1.0 / 60.0)
		var bounds := Models._projected_bounds(model, scene._camera, false)
		var inside := Rect2(Vector2.ZERO, scene._view.size).grow(-2.0)
		check(bounds.has_area() and inside.encloses(bounds), "%s dragged tail: %s" % [id, bounds])
		stage.free()


func test_profile_keeps_turns_inside_narrow_and_wide_frames() -> void:
	_check_turn("DRG_001", DragonState.Age.ADULT, 234, 12, 271, ["tail"])
	_check_turn("DRG_006", DragonState.Age.ADULT, 234, 33, 332)
	_check_turn("DRG_007", DragonState.Age.ADULT, 234, 33, 334)
	_check_turn("DRG_008", DragonState.Age.JUVENILE, 234, 12, 269, ["tail"])
	_check_turn("DRG_013", DragonState.Age.ADULT, 560, 11, 194)
	_check_turn("DRG_014", DragonState.Age.ADULT, 560, 11, 196)
	_check_turn("DRG_016", DragonState.Age.BABY, 560, 15, 183)
	_check_turn("DRG_017", DragonState.Age.BABY, 560, 15, 193)
	_check_turn("DRG_019", DragonState.Age.ADULT, 560, 18, 215, ["tail"])
	_check_turn("DRG_021", DragonState.Age.ADULT, 234, 10, 3)
	_check_turn("DRG_022", DragonState.Age.ADULT, 414, 14, 295)
	_check_turn("DRG_023", DragonState.Age.ADULT, 234, 10, 349)
	for id: String in ["DRG_023", "DRG_024", "DRG_025"]:
		_check_turn(id, DragonState.Age.ADULT, 414, 14, 267)


## Đầu cánh DRG_008 nhô xa cả khi đứng yên. Lúc nhảy, sừng và chót đuôi
## của từng loài có thể chạm hai mép khác nhau của khung.
func test_profile_keeps_species_features_inside() -> void:
	_check_turn("DRG_008", DragonState.Age.ADULT, 234, 90, 318, [], &"idle")
	_check_turn("DRG_008", DragonState.Age.ADULT, 234, 0, 323, [], &"beg_food")
	_check_turn("DRG_008", DragonState.Age.ADULT, 234, 33, 329)
	_check_turn("DRG_014", DragonState.Age.ADULT, 560, 11, 196, ["horn", "tail"])
	_check_turn("DRG_019", DragonState.Age.JUVENILE, 560, 18, 211, ["horn", "tail"])
	_check_turn("DRG_019", DragonState.Age.ADULT, 560, 18, 213, ["horn", "tail"])
	_check_turn("DRG_020", DragonState.Age.ADULT, 560, 18, 245, ["horn", "tail"])
	_check_turn("DRG_024", DragonState.Age.ADULT, 414, 14, 257)


func test_profile_keeps_aquatic_tails_through_both_jumps() -> void:
	for id: String in ["DRG_026", "DRG_027", "DRG_028", "DRG_029", "DRG_030"]:
		for age: int in 3:
			_check_turn(id, age as DragonState.Age, 324, 14, 183)
			_check_turn(id, age as DragonState.Age, 234, 27, 187, ["tail"])
			_check_turn(id, age as DragonState.Age, 560, 28, 100, ["tail"])


## Khi góc máy chuyển từ giữ chiều cao sang giữ chiều rộng, rồng vẫn chiếm
## gần như cùng tỷ lệ khung. Đuôi dài buộc máy lùi ở cả hai phía mốc 0,82.
func test_narrow_profile_keeps_the_same_width_when_turning() -> void:
	var dragon := DragonState.new()
	dragon.species_id = "DRG_030"
	dragon.age = DragonState.Age.ADULT
	var stage := DragonStage.new(dragon, "")
	Settings.add_child(stage)
	var scene := stage.get_child(-1) as DragonDiorama
	var view := scene.get_child(0) as SubViewport
	var camera := view.get_camera_3d()
	var center := Vector3.UP * scene.reach * 0.4
	var previous := 0.0
	for width: int in [240, 234, 188, 234, 240]:
		scene.size = Vector2(width, 288)
		var left := camera.unproject_position(center - camera.basis.x * scene.reach)
		var right := camera.unproject_position(center + camera.basis.x * scene.reach)
		var share := left.distance_to(right) / view.size.x
		check(share > 0.0, "visible dragon at %d" % width)
		if previous > 0.0:
			check(absf(share / previous - 1.0) < 0.05, "profile width at %d changed from %.3f to %.3f" % [width, previous, share])
		previous = share
	stage.free()


func test_fire_and_wings_apply_age_once() -> void:
	for age: int in 3:
		var model := DragonModel.new("DRG_006", age as DragonState.Age)
		var bones := model.find_child("Skeleton", true, false) as Skeleton3D
		for side: String in ["wing_l_upper", "wing_r_upper"]:
			var wing := bones.get_bone_pose_scale(bones.find_bone(side)).x
			check(is_equal_approx(wing, DragonModel.AGE_WING[age]), "one growth factor for " + side)
		var fire := model.find_child("TailFire", true, false) as TailFire
		if age == DragonState.Age.BABY:
			check(fire == null, "no flame on the baby")
		else:
			var tip := bones.get_bone_pose_scale(bones.find_bone("tip")).y
			check(fire != null and is_equal_approx(tip * fire.scale.y, TailFire.HEIGHT[age]), "flame grows once with age")
		model.free()
