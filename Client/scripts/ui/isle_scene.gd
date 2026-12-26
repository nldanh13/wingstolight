class_name IsleScene
extends Control
## Hòn đảo nhỏ giữa biển mang thứ có ở nơi đang chọn trên quần đảo: công trình khai thác, bến nhà, hay sương mù khi chưa tới.

const RADIUS: float = 16.0
const HORIZON: float = 0.4
## Đảo theo phần chiều cao của khung.
const ISLE: Vector2 = Vector2(0.72, 0.2)
const MIDDLE: float = 0.72
const SUBJECT: float = 0.74

var _subject: Control
var _foggy: bool


func _init(subject: Control, foggy: bool, least: float) -> void:
	_subject = subject
	_foggy = foggy
	custom_minimum_size.y = least
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_subject.custom_minimum_size = Vector2.ZERO # Cỡ theo khung, xem _place.
	add_child(_subject)
	var front: Control = Control.new()
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.draw.connect(_draw_front.bind(front))
	add_child(front)
	UiKit.fill(front)
	resized.connect(_place)


## Cảnh của một nơi, kèm hình đại diện cho việc làm được ở đó.
static func of(poi: WorldCatalog.Poi, known: bool, least: float) -> IsleScene:
	if not known:
		var mark: Label = UiKit.sized(UiKit.label("?", "TitleLabel", HORIZONTAL_ALIGNMENT_CENTER), 72)
		return IsleScene.new(mark, true, least)
	if poi.id == WorldCatalog.HOME:
		return IsleScene.new(UiKit.image(Art.building(IslandState.HQ), 96), false, least)
	for building: Catalog.Building in Catalog.p1().buildings:
		if not poi.resource.is_empty() and building.produces == poi.resource:
			return IsleScene.new(UiKit.image(Art.building(building.id), 96), false, least)
	return IsleScene.new(Glyph.new("star", Palette.HONEY, 96), false, least)


func _place() -> void:
	_subject.size = Vector2.ONE * minf(size.y, size.x) * SUBJECT
	_subject.position = Vector2((size.x - _subject.size.x) / 2, size.y * (MIDDLE + 0.07) - _subject.size.y)


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var frame: PackedVector2Array = PaintedBox.outline(Rect2(Vector2.ZERO, size), RADIUS)
	var colors: PackedColorArray = []
	for point: Vector2 in frame:
		colors.append(Color("8ecdea") if point.y < size.y / 2 else Palette.ENERGY.lightened(0.05))
	draw_polygon(frame, colors)
	# Trời nhạt dần về chân trời, dưới là biển.
	var line: float = size.y * HORIZON
	draw_rect(Rect2(0, line - size.y * 0.12, size.x, size.y * 0.12), Color(1, 1, 1, 0.28))
	draw_rect(Rect2(0, line, size.x, size.y * 0.24), Palette.SEA.lerp(Palette.ENERGY, 0.35))
	draw_rect(Rect2(0, line, size.x, 2), Color(1, 1, 1, 0.55))
	for i: int in 9:
		var at: Vector2 = Vector2(fposmod(i * 0.7549 + 0.1, 1.0) * size.x, lerpf(line + 10, size.y - 12, fposmod(i * 0.5698, 1.0)))
		draw_line(at, at + Vector2(size.y * 0.11, 0), Color(1, 1, 1, 0.4), 2.5, true)
	var unit: float = minf(size.y, size.x / 1.7)
	var middle: Vector2 = Vector2(size.x / 2, size.y * MIDDLE)
	var room: Vector2 = ISLE * unit
	EggNest.oval(self, middle + Vector2(0, room.y * 0.3), room * Vector2(1.1, 1.12), Color(Palette.SEA_FOAM, 0.75))
	EggNest.oval(self, middle + Vector2(0, room.y * 0.22), room, Palette.SAND.darkened(0.12))
	EggNest.oval(self, middle + Vector2(0, room.y * 0.1), room, Palette.SAND)
	EggNest.oval(self, middle, room * Vector2(0.84, 0.76), Palette.GRASS_DARK)
	EggNest.oval(self, middle - Vector2(0, room.y * 0.07), room * Vector2(0.84, 0.74), Palette.GRASS)


## Sương phủ nơi chưa khám phá, vẽ đè lên chân đảo.
func _draw_front(on: Control) -> void:
	if not _foggy:
		return
	var unit: float = minf(size.y, size.x / 1.7)
	for i: int in 7:
		var side: float = unit * (0.13 + (i % 3) * 0.03)
		var at: Vector2 = Vector2(size.x / 2 + (i - 3) * unit * 0.22, size.y * (0.8 + (i % 2) * 0.05))
		on.draw_circle(at, side, Color(Palette.FOG, 0.92), true, -1.0, true)
