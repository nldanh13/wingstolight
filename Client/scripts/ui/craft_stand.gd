class_name CraftStand
extends Control
## Món đồ đặt trên gốc cây giữa cảnh đảo: hình chính của thẻ chi tiết ở màn Chế tạo.

const RADIUS: float = 16.0
## Mặt gốc cây theo phần chiều cao của khung.
const TOP: Vector2 = Vector2(0.44, 0.11)
const MIDDLE: float = 0.74
const ITEM: float = 0.62

var _item: Control


func _init(item: Control, height: float) -> void:
	custom_minimum_size.y = height
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view: Vista = Vista.behind("", RADIUS)
	var stump: Control = Control.new()
	stump.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stump.draw.connect(_draw_stump.bind(stump))
	for part: Control in [view, stump]:
		add_child(part)
		UiKit.fill(part)
	_item = item
	_item.custom_minimum_size = Vector2.ZERO # Cỡ theo khung, xem _place.
	add_child(item)
	resized.connect(_place)


func _place() -> void:
	_item.size = Vector2.ONE * size.y * ITEM
	_item.position = Vector2((size.x - _item.size.x) / 2, size.y * (MIDDLE + 0.03) - _item.size.y)


func _draw_stump(on: Control) -> void:
	var at: Vector2 = Vector2(size.x / 2, size.y * MIDDLE)
	var room: Vector2 = TOP * size.y
	var foot: float = size.y * 0.94
	EggNest.oval(on, Vector2(at.x, foot), room * Vector2(1.25, 0.6), Color(Palette.TEXT, 0.16))
	var trunk: PackedVector2Array = [at + Vector2(-room.x, 0), at + Vector2(room.x, 0), Vector2(at.x + room.x * 1.12, foot), Vector2(at.x - room.x * 1.12, foot)]
	on.draw_colored_polygon(trunk, Palette.WOOD_DARK)
	for i: int in 5:
		var along: float = -0.76 + i * 0.38
		on.draw_line(at + Vector2(room.x * along, room.y * 0.8), Vector2(at.x + room.x * along * 1.1, foot - 4), Palette.WOOD, maxf(2.0, size.y * 0.018), true)
	EggNest.oval(on, at, room, Palette.WOOD)
	for ring: Array in [[0.88, Palette.PLANK], [0.6, Palette.WOOD], [0.54, Palette.PLANK]]:
		EggNest.oval(on, at, room * ring[0], ring[1])
	EggNest.oval(on, at, room * Vector2(0.62, 0.5), Color(Palette.TEXT, 0.18))
