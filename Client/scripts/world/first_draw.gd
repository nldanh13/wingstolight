class_name FirstDraw
extends Node3D
## Vẽ trước mỗi hiệu ứng của đảo một lần, để điện thoại dịch shader sẵn và không khựng khi rồng chọc phá hay rơi xuống nước lần đầu.
## Mỗi thứ nằm dưới mặt đất ngay giữa khung hình: có được vẽ mà người chơi không thấy. Làm từng thứ một rồi tự dọn.

const DEEP: float = 3.0
const FRAMES_EACH: int = 3

var _camera: IslandCamera
var _left: Array[Callable] = []
var _shown: Node3D
var _frames: int = 0


func _init(camera: IslandCamera) -> void:
	_camera = camera
	_left = samples()


## Mỗi hàm dựng một thứ dùng cách vẽ riêng: hạt, luồng phun, lửa bén, khối băng, nước.
static func samples() -> Array[Callable]:
	var out: Array[Callable] = []
	for kind: PrankFx.Kind in PrankFx.LOOKS:
		out.append(_bits.bind(kind))
	out.append(_stream)
	out.append(TailFire.new.bind(0.5))
	out.append(IceBlock.new.bind(Vector2.ONE * 0.5, 0.5))
	out.append(_water)
	return out


func _process(_delta: float) -> void:
	# Màn hình lớn đang che đảo thì đảo không được vẽ, chờ mở lại.
	if get_viewport().disable_3d:
		return
	_frames -= 1
	if _frames > 0:
		return
	if _shown != null:
		_shown.queue_free()
		_shown = null
	if _left.is_empty():
		queue_free()
		return
	_frames = FRAMES_EACH
	position = _camera.ground_at(get_viewport().get_visible_rect().get_center()) + Vector3.DOWN * DEEP
	_shown = (_left.pop_front() as Callable).call()
	add_child(_shown)


static func _bits(kind: PrankFx.Kind) -> Node3D:
	var bits: PrankFx = PrankFx.new(kind, 2, 1.0, 0.5)
	bits.explosiveness = 1.0
	bits.ready.connect(bits.set_emitting.bind(true))
	return bits


static func _stream() -> Node3D:
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = QuadMesh.new()
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = FxPool.shader("breath")
	paint.set_shader_parameter(&"grain", FxPool.GRAIN)
	sheet.material_override = paint
	return sheet


static func _water() -> Node3D:
	var water: WaterFx = WaterFx.new()
	water.ready.connect(water.splash.bind(Vector3.ZERO, 0.5))
	return water
