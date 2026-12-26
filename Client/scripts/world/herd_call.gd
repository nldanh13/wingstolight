class_name HerdCall
extends Node3D
## Người chơi chạm bãi cỏ trống: vài con rồng rảnh gần đó chạy tới, đứng vây quanh chỗ chạm rồi mừng.
## Chạm chỗ khác giữa chừng thì chúng đổi hướng theo. Chỉ để vui, không gửi gì lên máy chủ.

const HEAR: float = 10.0
const MOST: int = 3
## Chạy nhanh hơn lúc đi dạo.
const HURRY: float = 1.8
## Hai con đứng cạnh nhau quanh chỗ chạm lệch chừng này độ.
const APART: float = 80.0
const RING_TIME: float = 0.55

var _paths: IslandPaths
var _herd: Dictionary[String, DragonView]
## Những con đang chạy tới, còn đổi hướng được.
var _coming: Dictionary[String, bool] = {}


func _init(paths: IslandPaths, herd: Dictionary[String, DragonView]) -> void:
	_paths = paths
	_herd = herd


## Trả về số con chạy tới.
func beckon(spot: Vector3) -> int:
	if Settings.reduced_motion or not _paths.is_free(IslandPaths.cell_of(spot)):
		return 0
	_ring(spot)
	var near: Array[DragonView] = []
	for view: DragonView in _herd.values() as Array[DragonView]:
		if _can_come(view) and view.position.distance_to(spot) <= HEAR:
			near.append(view)
	near.sort_custom(func(one: DragonView, two: DragonView) -> bool: return one.position.distance_squared_to(spot) < two.position.distance_squared_to(spot))
	_coming.clear()
	near = near.filter(func(view: DragonView) -> bool: return not _paths.route(view.position, spot).is_empty()).slice(0, MOST)
	# Ai tới từ bên nào thì đứng bên đó, theo đúng thứ tự, để đường chạy tỏa ra chứ không cắt nhau.
	var middle: Vector3 = Vector3.ZERO
	for view: DragonView in near:
		middle += (view.position - spot).normalized()
	var front: float = _bearing(middle)
	near.sort_custom(func(one: DragonView, two: DragonView) -> bool:
		return angle_difference(front, _bearing(one.position - spot)) < angle_difference(front, _bearing(two.position - spot)))
	var best: Array[Vector3] = []
	var most: int = 0
	# Xoay cả vòng cho tới khi con nào cũng có chỗ; mép cát và nhà cửa có thể chắn mất vài chỗ.
	for turn: float in [0.0, 30.0, -30.0, 60.0, -60.0, 100.0, -100.0]:
		var places: Array[Vector3] = _around(near, spot, front + deg_to_rad(turn))
		var fits: int = places.size() - places.count(Vector3.INF)
		if fits > most:
			most = fits
			best = places
		if fits == near.size():
			break
	for i: int in best.size():
		if best[i] != Vector3.INF:
			_coming[near[i].dragon_id] = true
			near[i].come_to(best[i], _arrive.bind(near[i], spot), HURRY)
	return _coming.size()


func _can_come(view: DragonView) -> bool:
	return view.is_playful() or _coming.has(view.dragon_id) and not view.held and view.mood == MoodRules.Mood.FREE


## Chỗ đứng của từng con quanh chỗ chạm, chính giữa nhìn về hướng [param front]. INF là không tới được.
func _around(near: Array[DragonView], spot: Vector3, front: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in near.size():
		var angle: float = front + deg_to_rad(APART) * (i - (near.size() - 1) / 2.0)
		var place: Vector3 = spot + Vector3.BACK.rotated(Vector3.UP, angle) * (near[i].model().reach + 0.6)
		var open: bool = _paths.is_free(IslandPaths.cell_of(place)) and not _paths.route(near[i].position, place).is_empty()
		out.append(place if open else Vector3.INF)
	return out


static func _bearing(way: Vector3) -> float:
	return atan2(way.x, way.z)


func _arrive(view: DragonView, spot: Vector3) -> void:
	_coming.erase(view.dragon_id)
	var way: Vector3 = spot - view.position
	view.gesture_at(_bearing(way), &"happy")


## Vòng sáng lan ra ở chỗ chạm, như tiếng gọi vang đi.
func _ring(spot: Vector3) -> void:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.outer_radius = 1.0
	mesh.inner_radius = 0.86
	mesh.rings = 32
	mesh.ring_segments = 6
	var ring: MeshInstance3D = MeshKit.add(self, mesh, Color(Palette.HONEY, 0.9), spot + Vector3.UP * 0.08)
	var paint: StandardMaterial3D = ring.material_override.duplicate()
	ring.material_override = paint
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3.ONE * 0.05
	var tween: Tween = ring.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "scale", Vector3(1.3, 0.5, 1.3), RING_TIME)
	tween.tween_property(paint, "albedo_color:a", 0.0, RING_TIME)
	tween.chain().tween_callback(ring.queue_free)
