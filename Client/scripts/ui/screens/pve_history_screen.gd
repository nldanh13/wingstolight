class_name PveHistoryScreen
extends GameWindow
## Mười trận gần nhất máy chủ còn giữ. Xem lại dùng đúng nhật ký cũ, không gửi lệnh nào.


func _init() -> void:
	super("ui.pve.history")


func _render(state: IslandState) -> void:
	UiKit.clear(body)
	if state.pve.history.is_empty():
		body.add_child(UiKit.empty(UiKit.image(Art.hud("pve"), 140), I18n.t("ui.history.empty")))
		return
	var list: VBoxContainer = UiKit.column(10)
	for record: BattleRecord in state.pve.history:
		if record.outcome != null:
			list.add_child(_row(record.outcome))
	body.add_child(UiKit.scroll(list))


func _row(battle: BattleState) -> Control:
	var line: HBoxContainer = UiKit.row(16)
	var stage: PveCatalog.Stage = PveCatalog.p1().stage(battle.stage_id)
	if stage != null:
		var foe: Control = EnemyPortrait.new(stage.main_enemy(), 84)
		foe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiKit.badge(foe, "check" if battle.win else "close", Palette.MOSS if battle.win else Palette.HUNGER)
		line.add_child(foe)
	var info: VBoxContainer = UiKit.column(2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiKit.trimmed(UiKit.label(stage.title() if stage != null else battle.stage_id, "HeadingLabel")))
	var outcome: Label = UiKit.label("%s · %s" % [I18n.t("ui.result.win" if battle.win else "ui.result.lose"), BattleScreen.clock(battle.seconds)], "NumberLabel")
	outcome.add_theme_color_override("font_color", Contrast.ink(Palette.SUCCESS_TEXT if battle.win else Palette.DANGER_TEXT))
	info.add_child(outcome)
	line.add_child(info)
	for id: String in battle.team:
		var portrait: BattleState.Portrait = battle.portraits.get(id)
		if portrait != null:
			line.add_child(UiKit.sticker(UiKit.image(Art.species(portrait.species_id), 56)))
	if not battle.events.is_empty():
		var again: Button = UiKit.button(I18n.t("ui.replay.again"), BattleScreen.play.bind(battle, true))
		again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(again)
	return UiKit.panel("CardPanel", line)
