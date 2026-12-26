class_name PersonModel
extends Node3D
## Người trên đảo theo model của họa sĩ (tools/import_people.gd): thủ lĩnh hai mẫu, thợ xây và bốn nhân vật cốt truyện.
## Cả người là một lưới bám mười một xương nên chỉ tốn một lượt vẽ, thêm một lượt nếu cầm đồ hoặc quàng khăn. Mặt quay về +Z như rồng.

## Bốn mẫu cuối là Bà Mây lái đò, Cả Đẽo thợ cả, Thầy Lục giữ sổ và Ngàn gác đỉnh gió. Thứ tự khớp PER_01 đến PER_07.
enum Look { LEADER_F, LEADER_M, BUILDER, FERRY, CARVER, SCRIBE, WATCHER }
enum Bone { HIPS, CHEST, HEAD, ARM_L, ARM_R, LEG_L, LEG_R, FORE_L, FORE_R, SHIN_L, SHIN_R }

const HEIGHT: float = 1.75
const ELBOW_LOOSE: float = 10.0
const NAMES: PackedStringArray = ["hips", "chest", "head", "arm_l", "arm_r", "leg_l", "leg_r", "fore_l", "fore_r", "shin_l", "shin_r"]
const PARENTS: PackedInt32Array = [-1, 0, 1, 1, 1, 0, 0, 3, 4, 5, 6]
const FOLDER: String = "res://assets/models/people/"
const HIPS_AT: Vector3 = Vector3(0, 0.46, 0)
## Đồ cầm tay có model riêng: tên, xương, chỗ đặt khi buông tay.
const HELD: Dictionary[Look, Array] = {
	Look.FERRY: ["PER_P1", Bone.FORE_L, Vector3(0.27, 0.17, 0.04)],
	Look.SCRIBE: ["PER_P2", Bone.FORE_L, Vector3(0.3, 0.44, 0.1)],
	Look.WATCHER: ["PER_P3", Bone.FORE_R, Vector3(-0.36, 0.0, 0.08)],
}
## Trang phục ngày lễ là ảnh màu khác trên cùng lưới; khăn theo mùa quàng thêm ở cổ.
const DYED: Dictionary[String, String] = {"outfit.holiday.tet": "tet", "outfit.holiday.halloween": "halloween", "outfit.holiday.christmas": "christmas"}
const SCARVES: Dictionary[String, Array] = {"outfit.season.1": ["dd5a48", "ffe9a8"], "outfit.season.12": ["4c78b8", "d6f1fb"]}
## Độ dài từng clip, giây; clip lặp thì đầu và cuối trùng dáng.
const LENGTHS: Dictionary[StringName, float] = {&"idle": 3.0, &"walk": 0.8, &"hammer": 1.0, &"wave": 1.5, &"pet": 2.0, &"point": 1.2, &"cheer": 1.5, &"carry": 1.0, &"rest": 3.0, &"talk": 4.0}
const LOOPS: Array[StringName] = [&"idle", &"walk", &"hammer", &"carry", &"rest"]
const RATE: float = 16.0
const FAR: float = 130.0

static var _clips: AnimationLibrary
## Đồ dựng từ khối, theo mẫu người hoặc mã khăn.
static var _things: Dictionary[String, ArrayMesh] = {}
static var _planks: ArrayMesh

## Dáng quay về khi làm xong một cử chỉ.
var rest: StringName = &"idle":
	set(value):
		rest = value
		if is_node_ready() and not is_acting():
			_settle()

var _player: AnimationPlayer = AnimationPlayer.new()
var _load: BoneAttachment3D


## [param outfit] là mã trang phục đang mặc, rỗng khi mặc đồ thường.
func _init(look: Look, outfit: String = "") -> void:
	var title: String = FOLDER + "PER_%02d" % (look + 1)
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = load(title + ".res")
	if DYED.has(outfit):
		var dyed: StandardMaterial3D = body.mesh.surface_get_material(0).duplicate()
		dyed.albedo_texture = load("%s_%s.png" % [title, DYED[outfit]])
		body.material_override = dyed
	var joints: PackedVector3Array = body.mesh.get_meta(&"joints")
	var skeleton: Skeleton3D = Skeleton3D.new()
	skeleton.name = "Skeleton"
	for i: int in NAMES.size():
		skeleton.add_bone(NAMES[i])
		skeleton.set_bone_parent(i, PARENTS[i])
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, joints[i] - (joints[PARENTS[i]] if PARENTS[i] >= 0 else Vector3.ZERO)))
	skeleton.reset_bone_poses()
	add_child(skeleton)
	skeleton.add_child(body)
	body.skin = skeleton.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	# Nhìn xa thì người chỉ còn vài điểm ảnh.
	body.visibility_range_end = FAR
	if HELD.has(look):
		var held: Array = HELD[look]
		_attach(load("%s%s.res" % [FOLDER, held[0]]), held[1], (held[2] as Vector3) - joints[held[1]])
	elif look == Look.BUILDER or look == Look.CARVER:
		_attach(_thing(str(look)), Bone.FORE_R, joints[Bone.ARM_R] - joints[Bone.FORE_R])
	if SCARVES.has(outfit):
		_attach(_thing(outfit), Bone.CHEST, -joints[Bone.CHEST])
	if _clips == null:
		_clips = AnimationLibrary.new()
		for clip: StringName in LENGTHS:
			_clips.add_animation(clip, _animation(clip))
	_player.name = "Clips"
	add_child(_player)
	_player.add_animation_library("", _clips)
	_player.playback_default_blend_time = 0.2


func _ready() -> void:
	_player.animation_finished.connect(func(_clip: StringName) -> void: _settle())
	Settings.reduced_motion_changed.connect(_settle)
	_settle()


## Diễn một lần rồi về dáng [member rest], hoặc lặp nếu là clip lặp.
func play(clip: StringName, pace: float = 1.0) -> void:
	if not Settings.reduced_motion:
		# play() cùng tên sẽ nối tiếp thời gian cũ. Mỗi lần vuốt, chào hay
		# ăn mừng cần đủ một cử chỉ, còn bước chân và nhịp búa phải liền mạch.
		if not LOOPS.has(clip) and _player.current_animation == clip:
			_player.seek(0.0)
		_player.play(clip, -1, pace)


## Vác bó gỗ trên vai, hoặc đặt xuống.
func set_loaded(on: bool) -> void:
	if on == (_load != null):
		return
	if not on:
		_load.queue_free()
		_load = null
		return
	if _planks == null:
		var parts: Node3D = Node3D.new()
		for i: int in 3:
			MeshKit.box(parts, [Color("c99b5f"), Color("b98548"), Color("d4aa70")][i], Vector3(0.13, 0.07, 1.25), Vector3((i % 2) * 0.13, 0.07 * (i / 2), 0.05 * i))
		_planks = DecorModel.merge(parts)
		parts.free()
	_load = _attach(_planks, Bone.CHEST, Vector3(-0.36, 0.44, 0.05))


func _attach(shape: Mesh, bone: Bone, at: Vector3) -> BoneAttachment3D:
	var hook: BoneAttachment3D = BoneAttachment3D.new()
	hook.bone_name = NAMES[bone]
	var thing: MeshInstance3D = MeshInstance3D.new()
	thing.mesh = shape
	thing.material_override = DecorModel.cover(shape)
	thing.position = at
	thing.visibility_range_end = FAR
	hook.add_child(thing)
	get_node("Skeleton").add_child(hook)
	return hook


func clips() -> AnimationPlayer:
	return _player


func is_acting() -> bool:
	return _player.is_playing() and not LOOPS.has(StringName(_player.current_animation))


func _settle() -> void:
	if Settings.reduced_motion:
		# Chuyển hẳn sang dáng nghỉ trước khi dừng, kể cả khi đang vẫy tay.
		_player.play(rest, 0.0)
		_player.seek(0.0, true)
		_player.pause()
	else:
		_player.play(rest)
		# Hai thợ cạnh nhau không gõ cùng một nhịp.
		_player.seek(randf() * LENGTHS[rest])


# ── Dáng ────────────────────────────────────────────────────────────────────

static func _animation(clip: StringName) -> Animation:
	var made: Animation = Animation.new()
	made.length = LENGTHS[clip]
	made.loop_mode = Animation.LOOP_LINEAR if LOOPS.has(clip) else Animation.LOOP_NONE
	var turns: PackedInt32Array = []
	for title: String in NAMES:
		turns.append(made.add_track(Animation.TYPE_ROTATION_3D))
		made.track_set_path(turns[-1], "Skeleton:" + title)
	var lift: int = made.add_track(Animation.TYPE_POSITION_3D)
	made.track_set_path(lift, "Skeleton:hips")
	var steps: int = ceili(made.length * RATE)
	for step: int in steps + 1:
		var u: float = float(step) / steps
		var pose: PackedVector3Array = pose_at(clip, u)
		for i: int in NAMES.size():
			made.rotation_track_insert_key(turns[i], u * made.length, Quaternion.from_euler(pose[i] * PI / 180.0))
		made.position_track_insert_key(lift, u * made.length, HIPS_AT + pose[NAMES.size()])
	return made


## Góc từng xương theo độ, rồi độ nhấc của hông, ở phần [param u] của clip. Tay và chân đưa ra trước là góc x âm;
## khuỷu gập là x âm, gối gập là x dương.
static func pose_at(clip: StringName, u: float) -> PackedVector3Array:
	var out: PackedVector3Array = []
	out.resize(NAMES.size() + 1)
	var wave: float = sin(TAU * u)
	# Vào và ra êm cho các cử chỉ diễn một lần.
	var ease_in: float = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.8, 1.0, u))
	out[Bone.ARM_L] = Vector3(0, 0, 9)
	out[Bone.ARM_R] = Vector3(0, 0, -9)
	# Tay buông tự nhiên thì khuỷu vẫn hơi chùng.
	out[Bone.FORE_L] = Vector3(-ELBOW_LOOSE, 0, 0)
	out[Bone.FORE_R] = Vector3(-ELBOW_LOOSE, 0, 0)
	match clip:
		&"idle":
			out[Bone.CHEST] = Vector3(1.5 * wave, 0, 0)
			out[Bone.HEAD] = Vector3(-1.5 * wave, 9 * sin(TAU * u + 0.6) * absf(sin(PI * u)), 0)
			out[Bone.ARM_L].x = 3 * wave
			out[Bone.ARM_R].x = -3 * wave
			out[Bone.FORE_L].x -= 4 + 4 * wave
			out[Bone.FORE_R].x -= 4 - 4 * wave
		&"walk":
			_stride(out, u, 30, 46)
			out[Bone.ARM_L].x = 26 * wave
			out[Bone.ARM_R].x = -26 * wave
			# Tay đưa ra trước thì khuỷu gập hơn.
			out[Bone.FORE_L].x = -18 + 10 * wave
			out[Bone.FORE_R].x = -18 - 10 * wave
			out[Bone.CHEST] = Vector3(4, 6 * wave, 0)
			out[Bone.HEAD] = Vector3(-3, -5 * wave, 0)
			out[NAMES.size()].y = 0.035 * absf(cos(TAU * u)) - 0.03
		&"hammer":
			# Vung lên chậm, nện xuống nhanh, nảy nhẹ. Khuỷu gập lúc giơ, duỗi ra lúc nện.
			var swing: float = smoothstep(0.0, 0.42, u) if u < 0.42 else 1.0 - smoothstep(0.42, 0.56, u)
			out[Bone.ARM_R] = Vector3(-42 - 100 * swing, 0, -8 - 20 * swing)
			out[Bone.FORE_R] = Vector3(-18 - 30 * swing, 0, 0)
			out[Bone.ARM_L] = Vector3(-26 - 8 * swing, 0, 12)
			out[Bone.FORE_L] = Vector3(-42 - 8 * swing, 0, 0)
			out[Bone.CHEST] = Vector3(12 - 14 * swing, -6 * swing, 0)
			out[Bone.HEAD] = Vector3(8 + 4 * swing, 0, 0)
			out[Bone.LEG_L] = Vector3(-20, 0, 0)
			out[Bone.LEG_R] = Vector3(8, 0, 0)
			out[Bone.SHIN_L] = Vector3(20 - 8 * swing, 0, 0)
			out[Bone.SHIN_R] = Vector3(10 - 6 * swing, 0, 0)
			out[NAMES.size()].y = -0.02 + 0.01 * swing
		&"carry":
			# Bước ngắn, tay phải gập lên giữ bó gỗ trên vai.
			_stride(out, u, 24, 36)
			out[Bone.ARM_L].x = 18 * wave
			out[Bone.FORE_L].x = -24 + 10 * wave
			out[Bone.ARM_R] = Vector3(-62, 0, -26)
			out[Bone.FORE_R] = Vector3(-98, 0, 0)
			out[Bone.CHEST] = Vector3(6, 0, 3 * wave)
			out[NAMES.size()].y = 0.03 * absf(cos(TAU * u)) - 0.03
		&"rest":
			# Ngồi co gối, chống tay ra sau, thở đều.
			out[Bone.LEG_L] = Vector3(-104, -14, 0)
			out[Bone.LEG_R] = Vector3(-98, 14, 0)
			out[Bone.SHIN_L] = Vector3(48, 0, 0)
			out[Bone.SHIN_R] = Vector3(34, 0, 0)
			out[Bone.ARM_L] = Vector3(34, 0, 16)
			out[Bone.ARM_R] = Vector3(34, 0, -16)
			out[Bone.CHEST] = Vector3(-10 + 2 * wave, 0, 0)
			out[Bone.HEAD] = Vector3(6, 6 * wave, 0)
			out[NAMES.size()].y = -0.33
		&"wave":
			# Cánh tay giơ ngang, cẳng tay vẫy.
			out[Bone.ARM_R] = Vector3(-14 * ease_in, 0, lerpf(-9, -114, ease_in))
			out[Bone.FORE_R] = Vector3(lerpf(-ELBOW_LOOSE, 0, ease_in), 0, (-34 + 28 * sin(TAU * 3 * u)) * ease_in)
			out[Bone.HEAD] = Vector3(-4, 0, 7) * ease_in
			out[Bone.CHEST] = Vector3(0, 0, 3) * ease_in
		&"pet":
			out[Bone.ARM_R] = Vector3(lerpf(0, -58 + 8 * sin(TAU * 3 * u), ease_in), 14 * ease_in * sin(TAU * 3 * u), -9)
			out[Bone.FORE_R].x = lerpf(-ELBOW_LOOSE, -30 - 14 * sin(TAU * 3 * u), ease_in)
			out[Bone.CHEST] = Vector3(12, 0, 0) * ease_in
			out[Bone.HEAD] = Vector3(-8, 0, 6) * ease_in
			for leg: int in 2:
				out[Bone.LEG_L + leg].x = -10 * ease_in
				out[Bone.SHIN_L + leg].x = 20 * ease_in
			out[NAMES.size()].y = -0.008 * ease_in
		&"talk":
			# Hai nhịp tay ra hiệu, đầu gật theo.
			out[Bone.ARM_R] = Vector3(lerpf(0, -22 + 8 * sin(TAU * 2 * u), ease_in), 0, -9 - 12 * ease_in)
			out[Bone.FORE_R].x = lerpf(-ELBOW_LOOSE, -62 + 24 * sin(TAU * 2 * u), ease_in)
			out[Bone.ARM_L] = Vector3(lerpf(0, -12 + 6 * sin(TAU * 2 * u + 2.0), ease_in), 0, 9 + 8 * ease_in)
			out[Bone.FORE_L].x = lerpf(-ELBOW_LOOSE, -44 + 18 * sin(TAU * 2 * u + 2.0), ease_in)
			out[Bone.HEAD] = Vector3(4 * sin(TAU * 3 * u), 7 * sin(TAU * u), 0) * ease_in
			out[Bone.CHEST] = Vector3(3, 0, 0) * ease_in
		&"point":
			out[Bone.ARM_R] = Vector3(lerpf(0, -92, ease_in), 0, -9)
			out[Bone.FORE_R].x = lerpf(-ELBOW_LOOSE, -2, ease_in)
			out[Bone.HEAD] = Vector3(-5, 0, 0) * ease_in
		&"cheer":
			var hop: float = absf(sin(TAU * u)) * ease_in
			out[Bone.ARM_L] = Vector3(0, 0, lerpf(9, 104 + 10 * hop, ease_in))
			out[Bone.ARM_R] = Vector3(0, 0, lerpf(-9, -104 - 10 * hop, ease_in))
			out[Bone.FORE_L] = Vector3(lerpf(-ELBOW_LOOSE, 0, ease_in), 0, (52 - 34 * hop) * ease_in)
			out[Bone.FORE_R] = Vector3(lerpf(-ELBOW_LOOSE, 0, ease_in), 0, (-52 + 34 * hop) * ease_in)
			out[Bone.HEAD] = Vector3(-10, 0, 0) * ease_in
			# Nhảy lên thì co chân.
			out[Bone.LEG_L] = Vector3(-22 * hop, 0, 0)
			out[Bone.LEG_R] = Vector3(-6 * hop, 0, 0)
			out[Bone.SHIN_L] = Vector3(44 * hop, 0, 0)
			out[Bone.SHIN_R] = Vector3(36 * hop, 0, 0)
			out[NAMES.size()].y = 0.2 * hop
	return out


## Hai chân bước so le: chân đang đưa ra trước thì co gối cho bàn chân rời đất, chân trụ gần như thẳng.
static func _stride(out: PackedVector3Array, u: float, reach: float, lift: float) -> void:
	for leg: int in 2:
		var side: float = 1.0 - 2.0 * leg
		out[Bone.LEG_L + leg] = Vector3(-reach * side * sin(TAU * u), 0, 0)
		out[Bone.SHIN_L + leg] = Vector3(4 + lift * maxf(0.0, side * cos(TAU * u + 0.35)), 0, 0)


# ── Đồ mang theo ───────────────────────────────────────────────────────────

## Búa của thợ xây và rìu của Cả Đẽo tính từ vai phải, chĩa ra trước khi tay buông; khăn tính từ mặt đất.
static func _thing(key: String) -> ArrayMesh:
	if not _things.has(key):
		var parts: Node3D = Node3D.new()
		if SCARVES.has(key):
			var wool: Color = Color(SCARVES[key][0] as String)
			_scarf(parts, wool, Color(SCARVES[key][1] as String))
		elif key == str(Look.BUILDER):
			MeshKit.cylinder(parts, Color("a8743f"), 0.028, 0.028, 0.42, Vector3(-0.11, -0.6, 0.16), Vector3(90, 0, 0))
			MeshKit.box(parts, Color("7d8790"), Vector3(0.12, 0.26, 0.12), Vector3(-0.11, -0.52, 0.38))
		else:
			MeshKit.cylinder(parts, Color("a8743f"), 0.028, 0.028, 0.5, Vector3(-0.13, -0.68, 0.16), Vector3(90, 0, 0))
			MeshKit.box(parts, Color("a3a8ab"), Vector3(0.05, 0.26, 0.16), Vector3(-0.13, -0.57, 0.4))
		_things[key] = DecorModel.merge(parts)
		parts.free()
	return _things[key]


static func _scarf(to: Node3D, wool: Color, stripe: Color) -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.1
	ring.outer_radius = 0.22
	ring.rings = 16
	ring.ring_segments = 8
	MeshKit.add(to, ring, wool, Vector3(0, 0.95, 0.01), Vector3(8, 0, 0))
	MeshKit.box(to, wool, Vector3(0.11, 0.26, 0.045), Vector3(0.09, 0.67, 0.21), Vector3(-6, 0, 0))
	for y: float in [0.7, 0.76]:
		MeshKit.box(to, stripe, Vector3(0.114, 0.028, 0.05), Vector3(0.09, y, 0.21), Vector3(-6, 0, 0))
