class_name ProgressScreen
extends GameWindow
## Tiến trình (S54): bên trái là Nhà chính cấp kế còn thiếu gì, bên phải là những gì cấp đó mở ra.

signal building_wanted(id: String)

## Kể thêm bấy nhiêu cấp sau mốc kế, để thấy đường còn dài.
const AHEAD: int = 3


func _init() -> void:
	super("ui.progress.title")


func _render(state: IslandState) -> void:
	UiKit.clear(body)
	var level: int = ProgressRules.next_level(state)
	if level == 0:
		body.add_child(UiKit.empty(UiKit.image(Art.building(IslandState.HQ), 160), I18n.t("ui.progress.max")))
		return
	var columns: HBoxContainer = UiKit.row(16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	columns.add_child(UiKit.share(UiKit.panel("CardPanel", _next(level, state)), 42))
	var list: VBoxContainer = UiKit.column(10)
	list.add_child(UiKit.label(I18n.t("ui.progress.unlocks", {"n": str(level)}), "HeadingLabel"))
	list.add_child(_gains(ProgressRules.unlocks(level, state)))
	for later: int in range(level + 1, level + 1 + AHEAD):
		if ProgressRules.step(later) == null:
			break
		# Dòng cuối luôn là trần cấp công trình, chỉ đáng kể ở mốc kế.
		var gains: Array[ProgressRules.Unlock] = ProgressRules.unlocks(later, state).slice(0, -1)
		if not gains.is_empty():
			list.add_child(UiKit.section(I18n.t("ui.progress.unlocks", {"n": str(later)}), ""))
			list.add_child(_gains(gains))
	columns.add_child(UiKit.share(keep_scroll("unlocks", list), 58))


func _next(level: int, state: IslandState) -> Control:
	var side: VBoxContainer = UiKit.column(12)
	var hall: TextureRect = UiKit.image(Art.building(IslandState.HQ), 96)
	var title: Label = UiKit.paragraph(I18n.t("ui.progress.next", {"n": str(level)}), "HeadingLabel")
	if Settings.is_large_text():
		var top: HBoxContainer = UiKit.row(16)
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(hall)
		top.add_child(title)
		side.add_child(top)
	else:
		side.add_child(IsleScene.new(hall, false, 150))
		side.add_child(title)
	var facts: VBoxContainer = UiKit.column(10)
	var job: JobState = ProgressRules.job(state)
	if job != null:
		facts.add_child(_running(job, state))
	else:
		var step: Catalog.BuildingLevel = ProgressRules.step(level)
		facts.add_child(_costs(step.cost, state))
		facts.add_child(UiKit.label(I18n.t("ui.bld.time", {"t": I18n.countdown(ResearchRules.build_seconds(step.seconds, state))}), "SoftLabel"))
		for need: ProgressRules.Need in ProgressRules.needs(state):
			facts.add_child(_need(need))
	side.add_child(keep_scroll("needs", facts))
	var target: String = state.building_of_type(IslandState.HQ).id
	side.add_child(UiKit.button(I18n.t("ui.progress.go_hq"), func() -> void: building_wanted.emit(target), "PrimaryButton"))
	return side


func _running(job: JobState, state: IslandState) -> Control:
	var pause: WorkPause = state.work_pauses.get(job.target_id)
	if pause != null:
		return UiKit.bar(pause.done(job), I18n.t("ui.crew.paused", {"t": I18n.countdown(pause.left)}))
	var bar: ProgressBar = UiKit.bar(0.0, " ")
	var caption: Label = bar.get_child(0)
	var span: int = maxi(1, job.end_at - job.start_at)
	count_down(job.end_at, func(left: int) -> void:
		bar.value = clampf(1.0 - float(left) / span, 0.0, 1.0)
		caption.text = I18n.t("ui.godot.time_left", {"t": I18n.countdown(left)}))
	return bar


## Giá xuống dòng được, vì cấp cao cần tới bốn loại tài nguyên.
static func _costs(cost: Dictionary[String, int], state: IslandState) -> Control:
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 8)
	for resource: String in cost:
		var one: Dictionary[String, int] = {resource: cost[resource]}
		flow.add_child(UiKit.amounts(one, state))
	return flow


static func _need(need: ProgressRules.Need) -> Control:
	var line: HBoxContainer = UiKit.row(8)
	line.add_child(Glyph.new("check", Palette.MOSS, 26) if need.met else Glyph.new("close", Palette.HUNGER, 26))
	var text: Label = UiKit.paragraph(need.text, "SoftLabel" if need.met else "NumberLabel")
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	return line


static func _gains(unlocks: Array[ProgressRules.Unlock]) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 1 if Settings.is_large_text() else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for unlock: ProgressRules.Unlock in unlocks:
		var card: Control = UiKit.panel("CardPanel", _gain(unlock))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
	return grid


static func _gain(unlock: ProgressRules.Unlock) -> Control:
	var line: HBoxContainer = UiKit.row(12)
	if unlock.stage != null:
		line.add_child(EnemyPortrait.new(unlock.stage.main_enemy(), 80))
	else:
		line.add_child(UiKit.image(Art.hud(unlock.icon) if unlock.target.is_empty() else Art.building(unlock.target), 80))
	var text: Label = UiKit.paragraph(unlock.text, "NumberLabel")
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(text)
	return line
