class_name ResearchScreen
extends GameWindow
## Học viện (S70). Mỗi nhánh một tab, trong đó các thời đại xếp từ trên xuống nên chuỗi nút tiên quyết nằm trọn trên một màn cuộn.
## Tham số tùy chọn: `tech` chọn sẵn một nút.

const TOTALS: String = "totals"
const STATES: Dictionary[ResearchRules.Status, String] = {
	ResearchRules.Status.DONE: "ui.research.done", ResearchRules.Status.RUNNING: "ui.research.running", ResearchRules.Status.QUEUED: "ui.research.queued",
	ResearchRules.Status.READY: "ui.research.ready", ResearchRules.Status.LATER: "ui.research.later",
}
## Hình theo tác dụng (nút chưa có tác dụng thì theo mã nút), dùng lại hình người chơi đã quen ở màn khác.
const BRANCHES: Dictionary[String, String] = {"economy": "build", "dragon": "dragons", "combat": "pve", "exploration": "world"}
const BUILDINGS: Dictionary[String, String] = {
	"production_buffer": "BLD_008", "building_specialization": "BLD_005", "research_slots": ResearchCatalog.ACADEMY, "gather_speed": "BLD_006",
	"hatch_slots": "BLD_003", "TEC_019": "BLD_012", "TEC_025": "BLD_008", "TEC_030": "BLD_013", "TEC_031": IslandState.HQ,
	"TEC_035": "BLD_008", "TEC_039": "BLD_014", "TEC_043": "BLD_011", "TEC_048": "BLD_015",
}
const ITEMS: Dictionary[String, String] = {
	"growth_speed": "ITM_087", "hatch_speed": "ITM_087", "evolution_queue_slots": "ITM_007", "potential_analysis": "ITM_006",
	"dragon_attack": "ITM_014", "dragon_defense": "ITM_015", "expedition_cargo": "ITM_012",
	"ruins_tier_2": "ITM_081", "ruins_tier_3": "ITM_083", "ruins_tier_4": "ITM_085",
	"TEC_032": "ITM_012", "TEC_038": "ITM_014", "TEC_040": "ITM_012", "TEC_049": "ITM_012",
}
const SIGNS: Dictionary[String, Array] = {
	"hunger_decay": ["food", Palette.HUNGER], "energy_recovery": ["bolt", Palette.ENERGY], "gene_analysis_level": ["helix", Palette.XP],
	"advanced_gene_prediction": ["helix", Palette.XP], "complete_genome_analysis": ["helix", Palette.XP],
	"element_resistance": ["shield", Palette.ENERGY], "resource_scan_range_tiles": ["search", Palette.WOOD], "expedition_travel_speed": ["fast", Palette.MOSS],
	"TEC_029": ["shield", Palette.PLANK], "TEC_046": ["shield", Palette.XP],
}

var _tab: String = ResearchCatalog.BRANCHES[0]
var _picked: String = ""


func _init() -> void:
	super("ui.research.title")


func _ready() -> void:
	if Session.state != null:
		_choose(args.get("tech", _suggested(Session.state)) as String)
	super()


func _spends() -> Array[String]:
	return ["gold", "wood", "stone", "crystal"]


func _chip_text() -> String:
	return I18n.t("ui.hud.level", {"n": str(ResearchRules.academy_level(Session.state))})


## Nút đang chạy, rồi nút làm được ngay, rồi nút đầu tiên.
static func _suggested(state: IslandState) -> String:
	for wanted: ResearchRules.Status in [ResearchRules.Status.RUNNING, ResearchRules.Status.READY] as Array[ResearchRules.Status]:
		for tech: ResearchCatalog.Tech in ResearchCatalog.p2().techs:
			if ResearchRules.status(tech, state) == wanted:
				return tech.id
	return ResearchCatalog.p2().techs[0].id


func _choose(id: String) -> void:
	_picked = id
	_tab = ResearchCatalog.p2().tech(id).branch


func _render(state: IslandState) -> void:
	UiKit.clear(body)
	body.add_child(_slots(state))
	var tabs: Array[String] = ResearchCatalog.BRANCHES.duplicate()
	tabs.append(TOTALS)
	var captions: PackedStringArray = []
	for tab: String in tabs:
		captions.append(I18n.t("ui.research.tab.totals" if tab == TOTALS else "ui.research.branch." + tab))
	var line: HBoxContainer = UiKit.tabs(tabs, captions, _tab, _set_tab)
	for button: Button in line.get_children():
		UiKit.flexible(button, 90)
	body.add_child(line)
	if _tab == TOTALS:
		_totals(state)
		return
	var columns: HBoxContainer = UiKit.row(16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	columns.add_child(UiKit.share(keep_scroll("tree_" + _tab, _tree(state)), 58))
	var side: VBoxContainer = UiKit.column(8)
	columns.add_child(UiKit.share(UiKit.panel("CardPanel", side), 42))
	_detail(side, state, ResearchCatalog.p2().tech(_picked))


# ── Ô nghiên cứu ────────────────────────────────────────────────────────────

func _slots(state: IslandState) -> Control:
	var line: HBoxContainer = UiKit.row()
	var list: Array[ResearchState.Slot] = ResearchRules.slots(state)
	for i: int in list.size():
		var card: Control = _slot(list[i], i, state)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(card)
	if EventRules.is_running(state, Session.server_now()):
		line.add_child(_event())
	elif state.events_enabled:
		count_down(EventRules.weekend_start(Session.server_now()), func(_left: int) -> void: pass) # tới lúc đó màn dựng lại và có nhãn
	return line


## Nhãn sự kiện đang bớt thời gian; chạm để xem luật.
func _event() -> Button:
	var node: Button = _small("", Router.open.bind("event", {"pick": FestivalScreen.WEEKEND}))
	node.custom_minimum_size.x *= Settings.text_scale
	node.accessibility_name = I18n.t("ui.event.weekend.name")
	count_down(EventRules.weekend_end(Session.server_now()), func(left: int) -> void:
		node.text = I18n.t("ui.event.chip", {"n": str(ResearchCatalog.p2().weekend_cut), "t": I18n.countdown(left)}))
	return node


static func _two_lines(text: String, variation: String) -> Label:
	var node: Label = UiKit.paragraph(text, variation, 100)
	node.max_lines_visible = 2
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	return node


func _slot(slot: ResearchState.Slot, index: int, state: IslandState) -> Control:
	var content: HBoxContainer = UiKit.row(14)
	content.custom_minimum_size.y = 64
	if slot.is_idle():
		content.add_child(Glyph.new("book", Palette.PLANK, 40))
		var free: Label = UiKit.trimmed(UiKit.label(I18n.t("ui.research.slot_free"), "SoftLabel"))
		free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(free)
		return UiKit.panel("ChipPanel", content)
	var running: VBoxContainer = null
	content.add_child(picture(ResearchCatalog.p2().tech(slot.tech_id), 48) if not slot.tech_id.is_empty() else Glyph.new("clock", Palette.WOOD, 40) as Control)
	if not slot.tech_id.is_empty():
		var bar: ProgressBar = UiKit.bar(0.0, " ")
		var caption: Label = bar.get_child(0)
		var span: int = maxi(1, slot.end_at - slot.start_at)
		count_down(slot.end_at, func(left: int) -> void:
			bar.value = 1.0 - float(left) / span
			caption.text = I18n.t("ui.godot.time_left", {"t": I18n.countdown(left)}))
		var words: String = "%s · %s" % [ResearchRules.name_of(slot.tech_id), I18n.t("ui.hud.level", {"n": str(slot.level)})]
		running = UiKit.column(2)
		running.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		running.alignment = BoxContainer.ALIGNMENT_CENTER
		running.add_child(_two_lines(words, "NumberLabel"))
		running.add_child(bar)
		content.add_child(running)
	var free_at: int = slot.end_at - SpecRules.free_research_seconds(state)
	var finish: bool = not slot.tech_id.is_empty() and free_at <= Session.server_now()
	if not slot.tech_id.is_empty() and not finish:
		count_down(free_at, func(_left: int) -> void: pass) # tới lúc đó màn dựng lại và có nút Xong
		var job: JobState = BagRules.research_job(slot)
		if BagRules.best_speedup(job, state, Session.server_now()) != null:
			content.add_child(UiKit.glyph_button("bolt", "ui.bag.tab.speedup", Router.open.bind("bag", {"job": job.id})))
	if not slot.queued_id.is_empty():
		var key: String = "ui.research.slot_next" if not slot.tech_id.is_empty() else "ui.research.slot_blocked"
		var source: Button = null
		var waiting: String = I18n.t(key, {"name": ResearchRules.name_of(slot.queued_id), "n": str(slot.queued_level)})
		if slot.tech_id.is_empty():
			var cost: Dictionary[String, int] = ResearchCatalog.p2().tech(slot.queued_id).levels[slot.queued_level - 1].cost
			var short: String = BuildRules.missing_text(cost, state)
			if not short.is_empty():
				source = UiKit.flexible(ShortageView.button(cost, self), 240)
				source.size_flags_horizontal = Control.SIZE_FILL
				waiting = "%s · %s" % [ResearchRules.name_of(slot.queued_id), short]
		# Tên dài và lý do đang thiếu đều xuống dòng chứ không bị cắt. Việc kế nằm dưới việc đang chạy.
		var next: Label = _two_lines(waiting, "SoftLabel")
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(content if running == null else running as Control).add_child(next)
		if source != null:
			content.add_child(source)
		content.add_child(_small(I18n.t("ui.research.unqueue"), Session.send.bind(ResearchRules.UNQUEUE, "", "slot=%d" % index)))
	elif not finish:
		content.add_child(_small(I18n.t("ui.btn.cancel"), _ask_cancel.bind(index)))
	if finish:
		content.add_child(_small(I18n.t("ui.spec.finish"), Session.send.bind(ResearchRules.FINISH, "", "slot=%d" % index)))
	return UiKit.panel("ChipPanel", content)


static func _small(text: String, action: Callable) -> Button:
	var node: Button = UiKit.flexible(UiKit.button(text, action), 180)
	node.size_flags_horizontal = Control.SIZE_FILL
	return node


func _ask_cancel(index: int) -> void:
	open_dialog(func(column: VBoxContainer) -> void:
		var slot: ResearchState.Slot = ResearchRules.slots(Session.state)[index]
		if slot.tech_id.is_empty():
			close_dialog.call_deferred()
			return
		column.add_child(UiKit.centred(I18n.t("ui.research.cancel_title", {"name": ResearchRules.name_of(slot.tech_id)}), "TitleLabel"))
		column.add_child(UiKit.centred(I18n.t("ui.research.cancel_lost"), "NumberLabel"))
		var back: HBoxContainer = UiKit.amounts(ResearchRules.refund(slot))
		back.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(back)
		var line: HBoxContainer = UiKit.row(20)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(UiKit.button(I18n.t("ui.research.cancel_confirm"), func() -> void:
			if Session.send(ResearchRules.CANCEL, "", "slot=%d" % index):
				close_dialog()))
		line.add_child(UiKit.button(I18n.t("ui.btn.keep"), close_dialog, "PrimaryButton"))
		column.add_child(line))


# ── Cây ─────────────────────────────────────────────────────────────────────

func _tree(state: IslandState) -> Control:
	var list: VBoxContainer = UiKit.column(8)
	for era: int in range(1, ResearchCatalog.ERAS + 1):
		var techs: Array[ResearchCatalog.Tech] = ResearchCatalog.p2().of(_tab, era)
		var hq: int = techs[0].unlock_hq
		list.add_child(UiKit.section(I18n.t("ui.research.era.%d" % era), "" if state.account.hq_level >= hq else I18n.t("ui.reason.hq", {"n": str(hq)})))
		var grid: GridContainer = GridContainer.new()
		# Cỡ chữ lớn nhất cần cả bề ngang để tên không bị cắt mất nghĩa.
		grid.columns = 1 if Settings.text_scale > 1.2 else 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for tech: ResearchCatalog.Tech in techs:
			grid.add_child(_cell(tech, state))
		list.add_child(grid)
	return list


func _cell(tech: ResearchCatalog.Tech, state: IslandState) -> Control:
	var status: ResearchRules.Status = ResearchRules.status(tech, state)
	var level: String = I18n.t("ui.research.level", {"a": str(state.research.level_of(tech.id)), "b": str(tech.levels.size())})
	var note: Label = UiKit.label(I18n.t(STATES[status]) if status == ResearchRules.Status.LATER else "%s · %s" % [level, I18n.t(STATES[status])] if STATES.has(status) else level, "SoftLabel")
	if status == ResearchRules.Status.READY:
		note.add_theme_color_override("font_color", Contrast.ink(Palette.SUCCESS_TEXT))
	var line: HBoxContainer = UiKit.row(8)
	line.add_child(_marked(tech, status))
	var words: VBoxContainer = UiKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_two_lines(ResearchRules.name_of(tech.id), "NumberLabel"))
	words.add_child(UiKit.trimmed(note))
	line.add_child(words)
	if status == ResearchRules.Status.LATER:
		line.modulate = Color(1, 1, 1, 0.62)
	var node: Button = UiKit.cell(line, _pick.bind(tech.id), tech.id == _picked, 8)
	node.accessibility_name = ResearchRules.name_of(tech.id)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


## Hình của việc nghiên cứu này làm, để nhận ra không cần đọc tên. Tác dụng chưa có thì lấy hình của nhánh.
static func picture(tech: ResearchCatalog.Tech, side: float) -> Control:
	var stat: String = tech.effects[0].stat if not tech.effects.is_empty() else tech.id
	if stat.ends_with("_production"):
		return UiKit.image(Art.resource_icon(stat.trim_suffix("_production")) if tech.effects.size() == 1 else Art.building(IslandState.HQ), side)
	if BUILDINGS.has(stat):
		return UiKit.image(Art.building(BUILDINGS[stat]), side)
	if ITEMS.has(stat):
		return UiKit.item(Catalog.p1().item(ITEMS[stat]), side)
	if SIGNS.has(stat):
		return Glyph.new(SIGNS[stat][0], SIGNS[stat][1], side)
	return UiKit.image(Art.hud(BRANCHES[tech.branch]), side)


## Hình kèm dấu nhỏ ở góc: khóa, đang chạy hay đã xong. Sẵn sàng và sắp có thì chữ đã nói.
static func _marked(tech: ResearchCatalog.Tech, status: ResearchRules.Status) -> Control:
	var art: Control = picture(tech, 48)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mark: Glyph = null
	match status:
		ResearchRules.Status.DONE: mark = Glyph.new("check", Palette.MOSS, 26)
		ResearchRules.Status.RUNNING, ResearchRules.Status.QUEUED: mark = Glyph.new("clock", Palette.ENERGY, 26)
		ResearchRules.Status.READY, ResearchRules.Status.LATER: return art
		_: mark = Glyph.new("lock", Palette.WOOD, 26)
	var plate: Panel = Panel.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Palette.PANEL
	box.set_corner_radius_all(16)
	plate.add_theme_stylebox_override("panel", box)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(plate)
	plate.show_behind_parent = true
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	return art


# ── Chi tiết ────────────────────────────────────────────────────────────────

func _detail(side: VBoxContainer, state: IslandState, tech: ResearchCatalog.Tech) -> void:
	var plan: ResearchRules.Plan = ResearchRules.plan_for(tech, state)
	var info: VBoxContainer = UiKit.column(8)
	var title: Label = UiKit.paragraph(ResearchRules.name_of(tech.id), "HeadingLabel")
	var level_text: String = I18n.t("ui.research.level", {"a": str(state.research.level_of(tech.id)), "b": str(tech.levels.size())})
	var head: HBoxContainer = UiKit.row()
	if not Settings.is_large_text():
		head.add_child(picture(tech, 56))
	head.add_child(title)
	head.add_child(UiKit.label(level_text, "SoftLabel"))
	info.add_child(head)
	for effect: ResearchCatalog.Effect in tech.effects:
		var shown: int = plan.level if plan.level > 0 else tech.levels.size()
		var now: String = ResearchRules.effect_text(effect.stat, effect.values[shown - 2] if shown > 1 else 0)
		var after: String = ResearchRules.effect_text(effect.stat, effect.values[shown - 1])
		# Chữ to thì con số nằm dưới tên, để tên không bị bẻ thành từng vần.
		var line: BoxContainer = UiKit.row() if Settings.text_scale <= 1.2 else UiKit.column(0) as BoxContainer
		line.add_child(UiKit.paragraph(I18n.t("ui.research.stat." + effect.stat), "SoftLabel"))
		line.add_child(UiKit.label(after if plan.level == 0 else "%s → %s" % [now, after], "NumberLabel"))
		info.add_child(line)
	if I18n.has_key("ui.research.note." + tech.id):
		info.add_child(UiKit.paragraph(I18n.t("ui.research.note." + tech.id), "SoftLabel"))
	for id: String in tech.prerequisites:
		info.add_child(_prerequisite(id, tech.prerequisites[id], state))
	side.add_child(keep_scroll("detail_" + tech.id, info))
	if plan.level == 0:
		# Cấp cuối đang chạy thì chưa phải là xong.
		side.add_child(UiKit.centred(I18n.t("ui.research.running" if ResearchRules.status(tech, state) == ResearchRules.Status.RUNNING else "ui.research.done"), "NumberLabel"))
		return
	if not ResearchRules.is_open(tech, state):
		side.add_child(UiKit.centred(plan.block, "SoftLabel"))
		return
	var level: ResearchCatalog.Level = tech.levels[plan.level - 1]
	if not level.cost.is_empty():
		var cost: HBoxContainer = UiKit.amounts(level.cost, state)
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(cost)
	var time: PackedStringArray = _time_text(tech, plan, state).split("\n")
	side.add_child(UiKit.centred(time[0], "SoftLabel"))
	# Nhanh hơn nhờ đâu thì cuộn xuống xem: chữ to mà để cạnh nút thì ba dòng này đẩy cả cửa sổ thu nhỏ.
	if time.size() > 1:
		info.add_child(UiKit.paragraph(time[1], "SoftLabel"))
	var payable: bool = plan.queue or ResearchRules.can_pay(tech, plan.level, state)
	if not plan.block.is_empty() or not payable:
		side.add_child(UiKit.centred(plan.block if not plan.block.is_empty() else BuildRules.missing_text(level.cost, state), "ErrorLabel"))
	elif plan.queue:
		side.add_child(UiKit.centred(I18n.t("ui.research.queue_note"), "SoftLabel"))
	if plan.block.is_empty() and not payable:
		side.add_child(ShortageView.button(level.cost, self))
		return
	var act: Button = UiKit.button(I18n.t("ui.research.queue" if plan.queue else "ui.research.open"), _go.bind(tech), "PrimaryButton")
	act.disabled = not plan.block.is_empty()
	side.add_child(act)


static func _time_text(tech: ResearchCatalog.Tech, plan: ResearchRules.Plan, state: IslandState) -> String:
	var at: int = ResearchRules.starts_at(plan, state, Session.server_now())
	var seconds: int = ResearchRules.seconds(tech, plan.level, state, at)
	if seconds == 0:
		return I18n.t("ui.research.instant")
	var text: String = I18n.t("ui.bld.time", {"t": I18n.countdown(seconds)})
	var cut: int = ResearchRules.time_cut(tech, state, at)
	# Thời gian tròn lên phút, nên một cấp quá ngắn có thể không nhanh hơn chút nào.
	if cut == 0 or seconds >= tech.levels[plan.level - 1].seconds:
		return text
	var parts: PackedStringArray = []
	var cuts: Dictionary[String, int] = ResearchRules.cuts(tech, state, at)
	for key: String in cuts:
		parts.append("%s −%d%%" % [I18n.t(key), cuts[key]])
	return "%s (−%d%%)\n%s" % [text, cut, " · ".join(parts)]


## Một nút tiên quyết; chạm để nhảy tới nút đó.
func _prerequisite(id: String, level: int, state: IslandState) -> Control:
	var met: bool = state.research.level_of(id) >= level
	var line: HBoxContainer = UiKit.row(8)
	line.add_child(Glyph.new("check" if met else "lock", Palette.MOSS if met else Palette.PLANK, 28))
	var words: Label = UiKit.paragraph(I18n.t("ui.research.needs", {"name": ResearchRules.name_of(id), "n": str(level)}), "SoftLabel" if met else "ErrorLabel")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	return UiKit.cell(line, _pick.bind(id), false, 8)


func _go(tech: ResearchCatalog.Tech) -> void:
	var plan: ResearchRules.Plan = ResearchRules.plan_for(tech, Session.state)
	var send: Callable = Session.send.bind(ResearchRules.QUEUE if plan.queue else ResearchRules.START, "", ResearchRules.payload(tech, plan))
	var cost: Dictionary[String, int] = tech.levels[plan.level - 1].cost
	# Đặt trước chưa trừ gì và cấp miễn phí không tốn gì nên không cần hỏi lại.
	if plan.queue or cost.is_empty():
		send.call()
		return
	confirm(I18n.t("ui.research.confirm_title", {"name": ResearchRules.name_of(tech.id)}), func(column: VBoxContainer) -> void:
		var spend: HBoxContainer = UiKit.amounts(cost, Session.state)
		spend.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(spend)
		column.add_child(UiKit.centred(_time_text(tech, plan, Session.state), "SoftLabel")),
		I18n.t("ui.research.open"), send)


# ── Tổng hợp ────────────────────────────────────────────────────────────────

func _totals(state: IslandState) -> void:
	var caps: Dictionary[String, int] = {}
	for tech: ResearchCatalog.Tech in ResearchCatalog.p2().techs:
		for effect: ResearchCatalog.Effect in tech.effects:
			caps[effect.stat] = effect.cap if effect.cap > 0 else maxi(caps.get(effect.stat, 0) as int, effect.values[-1])
	var list: VBoxContainer = UiKit.column(10)
	for stat: String in caps:
		var now: int = ResearchRules.total(stat, state)
		if now > 0:
			list.add_child(_total_row(stat, I18n.t("ui.research.total", {"now": ResearchRules.effect_text(stat, now), "cap": ResearchRules.effect_text(stat, caps[stat])}), state))
	if list.get_child_count() == 0:
		list.free()
		body.add_child(UiKit.empty(UiKit.image(Art.building(ResearchCatalog.ACADEMY), 130), I18n.t("ui.research.totals_empty")))
		return
	body.add_child(keep_scroll(TOTALS, list))


## Một chỉ số đang có; còn nút cho thêm thì chạm để tới nút đó trên cây.
func _total_row(stat: String, text: String, state: IslandState) -> Control:
	var fact: HBoxContainer = UiKit.fact(I18n.t("ui.research.stat." + stat), text)
	var next: ResearchCatalog.Tech = ResearchRules.next_giving(stat, state)
	if next == null:
		return UiKit.panel("CardPanel", fact)
	fact.add_child(Glyph.new("next", Palette.WOOD, 28))
	var cell: Button = UiKit.cell(fact, _jump.bind(next.id))
	cell.accessibility_name = I18n.t("ui.research.stat." + stat)
	return cell


func _jump(id: String) -> void:
	_choose(id)
	render()


func _set_tab(tab: String) -> void:
	_tab = tab
	if tab != TOTALS and ResearchCatalog.p2().tech(_picked).branch != tab:
		var first: Array[ResearchCatalog.Tech] = ResearchCatalog.p2().of(tab, 1)
		_picked = first[0].id
		for tech: ResearchCatalog.Tech in first:
			if ResearchRules.is_open(tech, Session.state):
				_picked = tech.id
				break
	render()


func _pick(id: String) -> void:
	_picked = id
	render()
