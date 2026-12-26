class_name DragonStage
extends PanelContainer
## Rồng 3D trên bục trong hồ sơ, đúng loài và đúng tuổi. Kéo ngang để xoay, chạm để rồng mừng, đang đói thì đòi ăn.

## Thấp nhất; còn chỗ thì khung cao hết cột.
const HEIGHT: float = 260.0
## Lùi máy để rồng còn khoảng trời quanh mình.
const DISTANCE: float = 4.4
const TURN: float = 0.5
## Ngón tay đi quá chừng này thì là kéo, không phải chạm.
const TAP_SLOP: float = 12.0

## Đo trên lưới đã chạy hai nhịp nhảy mừng, khi xoay trọn vòng ở ba tuổi.
## X, Y, Z lần lượt là non, lớn và trưởng thành. Số 0 giữ khung mặc định.
## Khoảng cách tối thiểu theo chiều cao rồng (tối thiểu 1,4) để giữ cả cánh ở trên và đuôi ở dưới.
const MIN_DISTANCE: Dictionary[String, Vector3] = {
	"DRG_013": Vector3(4.7, 4.85, 5.0),
	"DRG_014": Vector3(0, 4.5, 4.7),
	"DRG_016": Vector3(4.6, 0, 0),
	"DRG_017": Vector3(4.6, 0, 0),
	"DRG_019": Vector3(0, 4.65, 4.9),
	"DRG_020": Vector3(0, 0, 4.65),
	"DRG_021": Vector3(0, 0, 4.9),
	"DRG_022": Vector3(0, 0, 4.5),
	"DRG_023": Vector3(0, 0, 5.5),
	"DRG_024": Vector3(0, 0, 4.85),
	"DRG_025": Vector3(0, 0, 4.9),
	"DRG_026": Vector3(0, 0, 4.65),
	"DRG_027": Vector3(4.5, 4.8, 5.05),
	"DRG_028": Vector3(0, 4.75, 5.0),
	"DRG_029": Vector3(4.6, 4.95, 5.25),
	"DRG_030": Vector3(4.7, 5.0, 5.3),
}
## Phần nhô ngang thêm so với bán kính DragonDiorama đã tính, theo chiều cao thân.
## Khung đủ rộng thì không cần lùi thêm. Không đọc lại lưới khi người chơi kéo.
const EXTRA_SWEEP: Dictionary[String, Vector3] = {
	"DRG_001": Vector3(0, 0, 0.10),
	"DRG_006": Vector3(0, 0, 0.07),
	"DRG_007": Vector3(0, 0, 0.06),
	"DRG_008": Vector3(0, 0.05, 0.19),
	"DRG_021": Vector3(0, 0, 0.07),
	"DRG_023": Vector3(0, 0, 0.06),
	"DRG_026": Vector3(0.18, 0.24, 0.32),
	"DRG_027": Vector3(0.30, 0.40, 0.48),
	"DRG_028": Vector3(0.30, 0.40, 0.49),
	"DRG_029": Vector3(0.35, 0.46, 0.55),
	"DRG_030": Vector3(0.43, 0.45, 0.54),
}

## Đang đói thì chạm vào sẽ đòi ăn.
var hungry: bool = false
var _species: String
var _age: DragonState.Age
var _form: String
var _look: String
var _rarity: String
var _element: String
var _model: DragonModel
var _pressed_at := Vector2.INF
var _travel: float = 0.0


func _init(dragon: DragonState, form: String) -> void:
	_form = form
	_species = dragon.species_id
	_age = dragon.age
	_look = GeneLook.key(dragon.known_genes)
	_rarity = dragon.rarity
	_element = dragon.element
	var glow: Color = Palette.ELEMENTS.get(dragon.element, Palette.PLANK)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Palette.WOOD_DARK
	# Bậc Phổ thông màu xám nên dùng khung gỗ cho ấm.
	back.border_color = Palette.WOOD if dragon.rarity == "Common" else Palette.RARITY[dragon.rarity]
	back.set_border_width_all(4)
	back.border_width_bottom = 8
	back.set_corner_radius_all(24)
	back.set_content_margin_all(4)
	back.content_margin_bottom = 8
	add_theme_stylebox_override("panel", back)
	custom_minimum_size.y = HEIGHT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	accessibility_name = dragon.display_name(I18n.locale)
	add_child(Vista.behind(dragon.element, 20))
	# Chừa đỉnh khung cho cú nhảy mừng, kể cả cặp sừng dài.
	var distance := DISTANCE if dragon.known_genes.get("horn", "") in GeneLook.PLAIN else 4.5
	if MIN_DISTANCE.has(_species):
		distance = maxf(distance, MIN_DISTANCE[_species][_age])
	var scene: DragonDiorama = DragonDiorama.new(dragon, form, distance)
	scene.keep_whole(0.82)
	add_child(scene)
	var extra_sweep := EXTRA_SWEEP[_species][_age] if EXTRA_SWEEP.has(_species) else 0.0
	if not GeneLook.PLAIN.has(dragon.known_genes.get("tail", "")):
		if _species == "DRG_018":
			extra_sweep = 0.05
		elif _species == "DRG_030":
			extra_sweep = maxf(extra_sweep, 0.46)
	scene.fit_rotation(extra_sweep)
	_model = scene.model
	_model.spirit().on_turntable = true
	var reach: float = scene.reach
	MeshKit.cylinder(_model, Palette.PLANK.lerp(glow, 0.25), reach * 0.7, reach * 0.62, reach * 0.1, Vector3(0, -reach * 0.1, 0))


func shows(dragon: DragonState, form: String) -> bool:
	# Hai cá thể cùng loài và tuổi vẫn có thể khác màu nền, khung và viền sáng.
	return dragon.species_id == _species and dragon.age == _age and form == _form \
			and dragon.rarity == _rarity and dragon.element == _element and GeneLook.key(dragon.known_genes) == _look


func cheer() -> void:
	_model.play(&"happy")
	AudioManager.play_dragon(_species, _age)


func _notification(what: int) -> void:
	# Khi đổi tab, khung rồng được gỡ khỏi cây rồi dùng lại.
	if what in [NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_pressed_at = Vector2.INF


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if _pressed_at != Vector2.INF and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			# Kéo theo hướng nào cũng ngắt cú chạm, chỉ phần ngang làm rồng xoay.
			_travel += motion.relative.length()
			_model.rotation_degrees.y += motion.relative.x * TURN
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var button: InputEventMouseButton = event
		if button.pressed:
			_pressed_at = button.position
			_travel = 0.0
			return
		var start := _pressed_at
		_pressed_at = Vector2.INF
		if button.canceled or start == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(button.position):
			return
		if _travel >= TAP_SLOP or start.distance_to(button.position) >= TAP_SLOP:
			return
		if hungry:
			_model.play(&"beg_food")
			AudioManager.play_weary_dragon(_species, _age)
		else:
			cheer()
