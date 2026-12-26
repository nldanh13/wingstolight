class_name DragonBearing
extends RefCounted
## Nét riêng của từng loài trong một họ có chung khung thân: thế đầu và cổ lúc đứng, đi, và cỡ sừng, mào, tai, cánh, chót đuôi.
## Chỉ kéo giãn các phần đã đắp sẵn trên lưới và nghiêng khớp có sẵn, không gắn thêm vật nào. Loài không có trong bảng giữ nguyên hình của họa sĩ.

## horns, crest, ears, wings, tip: nhân vào cỡ của phần ấy. neck, head: độ ngẩng (âm là cúi). tilt: độ nghiêng đầu sang phải.
const OWN: Dictionary[String, Dictionary] = {
	# Họ có cánh: Rồng Lửa DRG_006 là dáng gốc.
	"DRG_007": {"horns": Vector3(0.85, 0.8, 0.85), "ears": 1.25, "wings": 0.92, "tip": 1.2, "neck": -5.0, "head": 5.0, "tilt": 5.0},
	"DRG_008": {"horns": Vector3(0.95, 1.2, 0.95), "ears": 0.85, "wings": 1.1, "neck": 9.0, "head": -7.0},
	"DRG_009": {"horns": Vector3(0.9, 1.3, 1.0), "ears": 1.1, "wings": 0.95, "head": 6.0},
	"DRG_010": {"horns": Vector3(1.25, 1.2, 1.25), "ears": 0.8, "wings": 1.06, "neck": -9.0, "head": 1.0},
	# Họ nặng: Rồng Đá DRG_011 là dáng gốc.
	"DRG_012": {"horns": Vector3(1.0, 1.15, 1.0), "tip": 1.12, "neck": 5.0, "head": -4.0},
	"DRG_013": {"horns": Vector3(1.1, 1.2, 1.1), "ears": 0.85, "neck": -7.0, "head": 2.0},
	"DRG_014": {"horns": Vector3(1.2, 1.0, 1.1), "tip": 1.15, "head": 6.0},
	"DRG_015": {"horns": Vector3(0.95, 1.2, 0.95), "neck": 8.0, "head": -8.0, "tilt": -4.0},
	# Họ rắn: Rồng Biển DRG_016 là dáng gốc.
	"DRG_017": {"horns": Vector3(1.15, 1.15, 1.15), "ears": 1.15, "neck": 5.0, "head": -4.0},
	"DRG_018": {"horns": Vector3(0.9, 1.2, 0.9), "ears": 1.2, "neck": -4.0, "head": 5.0, "tilt": 6.0},
	"DRG_019": {"horns": Vector3(0.95, 1.25, 0.95), "tip": 1.1, "neck": 8.0, "head": -9.0},
	"DRG_020": {"horns": Vector3(1.1, 1.25, 1.1), "ears": 0.85, "neck": -9.0, "head": 5.0},
	# Họ lông vũ: DRG_021 là dáng gốc.
	"DRG_022": {"crest": 1.25, "horns": Vector3(1.0, 1.15, 1.0), "tip": 1.25, "neck": 8.0, "head": -7.0},
	"DRG_023": {"crest": 1.35, "horns": Vector3(1.05, 1.2, 1.05), "wings": 0.92, "neck": -8.0, "head": 4.0},
	"DRG_024": {"crest": 1.2, "ears": 1.2, "wings": 1.06, "tip": 1.3, "head": 6.0},
	"DRG_025": {"crest": 0.72, "horns": Vector3(0.85, 0.8, 0.85), "ears": 1.25, "neck": -4.0, "tilt": 8.0},
	# Họ nước: DRG_026 là dáng gốc.
	"DRG_027": {"horns": Vector3(1.15, 1.2, 1.15), "ears": 0.9, "head": 6.0, "tilt": 5.0},
	"DRG_028": {"horns": Vector3(1.05, 1.15, 1.05), "ears": 1.2, "neck": 7.0, "head": -6.0},
	"DRG_029": {"horns": Vector3(0.9, 0.8, 0.9), "ears": 0.82, "neck": -6.0, "head": 2.0},
	"DRG_030": {"horns": Vector3(1.0, 1.15, 1.0), "ears": 1.3, "neck": -9.0, "head": 6.0},
}
const PARTS: Dictionary[String, Array] = {
	"horns": ["horns"], "crest": ["crest"], "ears": ["ear_left", "ear_right"], "wings": ["wing_l_upper", "wing_r_upper"], "tip": ["tip"],
}
## Lúc đứng, đi và thủ thế thì giữ thế đầu riêng. Ăn, ngủ, ra đòn phải đúng chỗ nên theo hẳn clip.
const CLIPS: Array[StringName] = [&"idle", &"idle_restless", &"idle_lazy", &"idle_sit", &"walk", &"walk_young", &"walk_tired", &"guard"]


## Nhân cỡ riêng vào các phần của [param skeleton], sau khi gen và tuổi đã đặt cỡ của mình.
static func shape(skeleton: Skeleton3D, id: String) -> void:
	var own: Dictionary = OWN.get(id, {})
	for part: String in PARTS:
		if own.has(part):
			var share: Vector3 = Vector3.ONE
			if part == "horns":
				share = own[part]
			else:
				var size: float = own[part]
				share *= size
			grow(skeleton, part, share)


## Nhân thêm [param share] vào cỡ sẵn có của phần [param part] trong [constant PARTS]; loài không có phần ấy thì thôi.
static func grow(skeleton: Skeleton3D, part: String, share: Vector3) -> void:
	var titles: Array = PARTS[part]
	for title: String in titles:
		var bone: int = skeleton.find_bone(title)
		if bone >= 0:
			skeleton.set_bone_pose_scale(bone, skeleton.get_bone_pose_scale(bone) * share)


## Bản của [param clip] với cổ và đầu mang thế riêng của loài.
static func pose(clip: Animation, id: String) -> Animation:
	var own: Dictionary = OWN.get(id, {})
	var neck: float = own.get("neck", 0.0)
	var made: Animation = clip.duplicate()
	for title: String in ["neck_01", "neck_02", "spine_02", "spine_01"]:
		_lean(made, title, neck / 2.0, 0.0)
	_lean(made, "head", own.get("head", 0.0) as float, own.get("tilt", 0.0) as float)
	return made


static func _lean(clip: Animation, title: String, up: float, tilt: float) -> void:
	var track: int = clip.find_track(NodePath("Skeleton:" + title), Animation.TYPE_ROTATION_3D)
	if track < 0:
		return
	var turn: Quaternion = Quaternion.from_euler(Vector3(-deg_to_rad(up), 0, deg_to_rad(tilt)))
	for key: int in clip.track_get_key_count(track):
		clip.track_set_key_value(track, key, turn * (clip.track_get_key_value(track, key) as Quaternion))
