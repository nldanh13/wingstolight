class_name CoreStage
extends Control
## Lõi Đảo hiện thành cụm tinh thể trên đỉnh đá. Trời, tuyết và ánh sáng đổi theo giai đoạn bão. Vẽ tĩnh.

const RADIUS: float = 16.0
const FLAKES: int = 34
## Các mảnh tinh thể từ sau ra trước: lệch ngang, chân, cao, nửa rộng, độ nghiêng (theo cạnh của cảnh).
const SHARDS: Array[Array] = [
	[-0.12, 0.0, 0.24, 0.05, -0.07], [0.13, 0.0, 0.28, 0.055, 0.08],
	[0.0, 0.01, 0.5, 0.095, 0.0], [-0.07, 0.03, 0.17, 0.04, -0.03], [0.085, 0.035, 0.14, 0.036, 0.04]]

var _phase: CoreRules.Phase


func _init(phase: CoreRules.Phase, least: float) -> void:
	_phase = phase
	custom_minimum_size.y = least
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var core: Control = Control.new()
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core.draw.connect(_draw_core.bind(core))
	for part: Control in [_sky(), core]:
		add_child(part)
		UiKit.fill(part)


func _sky() -> Vista:
	match _phase:
		CoreRules.Phase.WARNING: return Vista.new(Color("8fa6b8"), Color("dfe3dc"), Palette.GRASS.lerp(Palette.STORM, 0.25), RADIUS)
		CoreRules.Phase.STORM: return Vista.new(Palette.STORM.darkened(0.45), Palette.STORM.lightened(0.25), Color("d3e2ee"), RADIUS)
		CoreRules.Phase.RECOVERY: return Vista.new(Color("f0c9a0"), Color("fff3d2"), Color("cfdcb8"), RADIUS)
	return Vista.behind("", RADIUS)


func _draw_core(on: Control) -> void:
	var unit: float = minf(size.y, size.x * 0.9)
	if _phase == CoreRules.Phase.WARNING or _phase == CoreRules.Phase.STORM:
		_overcast(on)
	var foot: Vector2 = Vector2(size.x / 2, size.y * 0.8)
	var tint: Color = Palette.ENERGY.lightened(0.15)
	if _phase == CoreRules.Phase.STORM:
		tint = Palette.STORM.lightened(0.3)
	elif _phase == CoreRules.Phase.RECOVERY:
		tint = Palette.ENERGY.lerp(Color("a9b4bb"), 0.45)
	# Quầng sáng: mạnh nhất lúc đang được chăm.
	var glow: float = {CoreRules.Phase.TENDING: 0.24, CoreRules.Phase.STORM: 0.16, CoreRules.Phase.RECOVERY: 0.05}.get(_phase, 0.12)
	for i: int in 4:
		on.draw_circle(foot - Vector2(0, unit * 0.24), unit * (0.44 - i * 0.08), Color(tint.lightened(0.6), glow), true, -1.0, true)
	_rock(on, foot, unit)
	for shard: Array in SHARDS:
		_shard(on, foot + Vector2(shard[0], shard[1]) * unit, unit * shard[2], unit * shard[3], unit * shard[4], tint)
	if _phase == CoreRules.Phase.WARNING or _phase == CoreRules.Phase.STORM:
		_snow(on, unit)


## Mây dày kín nửa trên, che nắng của phông.
func _overcast(on: Control) -> void:
	var raging: bool = _phase == CoreRules.Phase.STORM
	var tone: Color = Palette.STORM.darkened(0.5) if raging else Color("93a5b3")
	for layer: int in 3:
		var shade: Color = tone.lightened(0.1 * (2 - layer))
		var level: float = 0.34 - layer * 0.12
		# Trên cùng bo theo góc khung nên dải liền chỉ bắt đầu dưới chỗ bo.
		on.draw_colored_polygon(PaintedBox.outline(Rect2(0, 0, size.x, size.y * level), RADIUS), shade)
		var inset: float = 13.0 if layer == 2 else 0.0
		for i: int in 6:
			var lump: float = size.x * (0.1 + ((i * 3 + layer) % 4) * 0.018)
			on.draw_circle(Vector2(clampf(size.x * (i + 0.5 * (layer % 2)) / 5.0, lump + inset, size.x - lump - inset), size.y * level - lump * 0.3), lump, shade, true, -1.0, true)


func _rock(on: Control, foot: Vector2, unit: float) -> void:
	var stone: Color = Color("8c8478") if _phase != CoreRules.Phase.STORM else Color("76808e")
	EggNest.oval(on, foot + Vector2(0, unit * 0.12), Vector2(0.4, 0.06) * unit, Color(Palette.TEXT, 0.16))
	var edge: Array[Vector2] = [Vector2(-0.33, 0.12), Vector2(-0.27, 0.01), Vector2(-0.16, -0.035), Vector2(0.15, -0.035), Vector2(0.27, 0.015), Vector2(0.34, 0.12), Vector2(0.18, 0.16), Vector2(-0.17, 0.16)]
	var whole: PackedVector2Array = []
	for point: Vector2 in edge:
		whole.append(foot + point * unit)
	on.draw_colored_polygon(whole, stone)
	on.draw_colored_polygon([whole[1], whole[2], whole[3], whole[4], foot + Vector2(0.1, 0.05) * unit, foot + Vector2(-0.12, 0.055) * unit], stone.lightened(0.22))
	on.draw_colored_polygon([whole[4], whole[5], whole[6], foot + Vector2(0.1, 0.05) * unit], stone.darkened(0.14))
	whole.append(whole[0])
	on.draw_polyline(whole, stone.darkened(0.4), maxf(2.0, unit * 0.012), true)


## Một mảnh có ba mặt: trái sáng, giữa, phải tối, thêm vệt bóng.
func _shard(on: Control, base: Vector2, tall: float, half: float, lean: float, tint: Color) -> void:
	var tip: Vector2 = base + Vector2(lean, -tall)
	var left: Vector2 = base + Vector2(-half + lean * 0.7, -tall * 0.72)
	var right: Vector2 = base + Vector2(half + lean * 0.7, -tall * 0.66)
	var ridge: Vector2 = base + Vector2(-half * 0.2 + lean * 0.65, -tall * 0.6)
	var low_left: Vector2 = base + Vector2(-half * 0.8, 0)
	var low_right: Vector2 = base + Vector2(half * 0.8, 0)
	var low: Vector2 = base + Vector2(-half * 0.1, half * 0.35)
	on.draw_colored_polygon([tip, ridge, left], tint.lightened(0.5))
	on.draw_colored_polygon([tip, right, ridge], tint.lightened(0.12))
	on.draw_colored_polygon([left, ridge, low, low_left], tint.lightened(0.25))
	on.draw_colored_polygon([ridge, right, low_right, low], tint.darkened(0.18))
	on.draw_line(left.lerp(low_left, 0.12) + Vector2(half * 0.22, 0), left.lerp(low_left, 0.55) + Vector2(half * 0.22, 0), Color(1, 1, 1, 0.65), maxf(2.0, half * 0.12), true)
	on.draw_polyline([tip, right, low_right, low, low_left, left, tip], tint.darkened(0.5), maxf(2.0, half * 0.09), true)


## Tuyết báo trước thì thưa, giữa bão thì dày và bay xiên thành vệt.
func _snow(on: Control, unit: float) -> void:
	var raging: bool = _phase == CoreRules.Phase.STORM
	for i: int in FLAKES if raging else FLAKES / 2:
		var at: Vector2 = Vector2(fposmod(i * 0.7549, 1.0), fposmod(i * 0.5698 + 0.13, 1.0)) * size
		var side: float = unit * (0.006 + (i % 3) * 0.004)
		if raging:
			on.draw_line(at, at + Vector2(-0.09, 0.045) * unit * (1.0 + (i % 3) * 0.5), Color(1, 1, 1, 0.55), maxf(1.5, side), true)
		on.draw_circle(at, maxf(2.0, side), Color(1, 1, 1, 0.9), true, -1.0, true)
