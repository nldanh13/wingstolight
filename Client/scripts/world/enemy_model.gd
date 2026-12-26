class_name EnemyModel
extends Node3D
## Kẻ địch PvE: model của họa sĩ, nhập bằng tools/import_buildings.gd.
## Mặt nhìn về +Z, chân ở y = 0.

const FOLDER: String = "res://assets/models/enemies/"

var height: float
## Bề ngang và bề dài cả cánh, càng, đuôi.
var spread: Vector2
var _boss: bool
var _rig: EnemyRig


func _init(enemy: PveCatalog.Enemy) -> void:
	_boss = enemy.boss
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = load(FOLDER + enemy.id + ".res") as Mesh
	_rig = EnemyRig.new(enemy.id, _boss)
	_rig.add_child(body)
	add_child(_rig)
	body.skeleton = ^".."
	var size: float = 1.75 if _boss else 1.35
	scale = Vector3.ONE * size
	var box: AABB = body.mesh.get_aabb()
	height = box.end.y * size
	spread = Vector2(box.size.x, box.size.z) * size


func _ready() -> void:
	Settings.changed.connect(_calm)
	_calm()


func _calm() -> void:
	_rig.set_process(not Settings.reduced_motion)
	if Settings.reduced_motion:
		_rig.reset_bone_poses()


## Bề ngang và bề dài của vệt bóng. Cánh và càng xòe không tính, để vệt ôm lấy thân.
func footprint() -> Vector2:
	var box: Vector3 = (_rig.get_node(^"Body") as MeshInstance3D).mesh.get_aabb().size
	return Vector2(minf(box.x, box.y * 1.3), minf(box.z, box.y * 1.6)) * scale.x


## [param rate] khớp lúc chạm đòn với nhịp phát lại, như clip của rồng.
func play(clip: StringName, rate: float = 1.0) -> void:
	if clip == &"attack" or clip == &"breathe":
		_rig.strike(rate)
	elif clip == &"hit":
		_rig.recoil(rate)
	if clip != &"defeat":
		return
	if Settings.reduced_motion or not is_inside_tree():
		hide()
		return
	var fall: Tween = create_tween().set_parallel()
	fall.tween_property(self, "rotation_degrees:z", 75.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.35)
	fall.chain().tween_callback(hide)
