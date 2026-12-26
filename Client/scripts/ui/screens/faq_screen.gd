class_name FaqScreen
extends GameWindow
## Câu hỏi thường gặp (S55): câu hỏi bên trái, câu trả lời bên phải, kèm nút tới đúng màn. Đọc được khi mất mạng.

## Mỗi câu và màn làm được việc đó; rỗng nếu không cần đi đâu.
const TOPICS: Dictionary[String, String] = {
	"hungry": "dragons", "grow": "dragons", "full": "quests", "battle": "pve", "repeat": "pve",
	"daily": "quests", "mail": "mail", "breed": "breed", "stats": "dragons", "release": "", "offline": "",
}
## Hình của mỗi câu, để lướt tìm nhanh hơn đọc.
const PICTURES: Dictionary[String, String] = {
	"hungry": "icon.res.food", "grow": "icon.hud.dragons", "full": "icon.res.gold", "battle": "icon.hud.pve", "repeat": "icon.hud.world",
	"daily": "icon.hud.quest", "mail": "icon.hud.mail", "breed": "portrait.building.BLD_003", "stats": "icon.hud.codex", "release": "icon.hud.leader",
	"offline": "icon.hud.settings",
}

var _picked: String = "hungry"


func _init() -> void:
	super("ui.set.faq")


func _render(state: IslandState) -> void:
	UiKit.clear(body)
	var columns: HBoxContainer = UiKit.row(20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	var list: VBoxContainer = UiKit.column(8)
	for topic: String in TOPICS:
		var caption: Label = UiKit.paragraph(I18n.t("ui.faq.q." + topic), "NumberLabel", 200)
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var line: HBoxContainer = UiKit.row(12)
		var picture: TextureRect = UiKit.image(Art.texture(PICTURES[topic]), 44)
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(picture)
		line.add_child(caption)
		var cell: Button = UiKit.cell(line, _pick.bind(topic), topic == _picked)
		cell.custom_minimum_size.y = 64
		cell.accessibility_name = caption.text
		list.add_child(cell)
	columns.add_child(UiKit.share(keep_scroll("questions", list), 42))
	var side: VBoxContainer = UiKit.column(16)
	if not Settings.is_large_text():
		var art: TextureRect = UiKit.image(Art.texture(PICTURES[_picked]), 130)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		side.add_child(art)
	side.add_child(UiKit.paragraph(I18n.t("ui.faq.q." + _picked), "HeadingLabel"))
	side.add_child(UiKit.scroll(UiKit.paragraph(answer(_picked), "")))
	var place: String = TOPICS[_picked]
	if not place.is_empty() and (place != "pve" or state.account.hq_level >= TodoRules.PVE_HQ):
		side.add_child(UiKit.button(I18n.t("ui.quest.go"), Router.open.bind(place)))
	columns.add_child(UiKit.share(UiKit.panel("CardPanel", side), 58))


## Mốc ngày mới tính theo giờ quốc tế, nên đổi ra giờ trên máy người chơi.
static func answer(topic: String) -> String:
	return I18n.t("ui.faq.a." + topic, {"time": I18n.clock(QuestRules.resets_at("daily", Session.server_now()))})


func _pick(topic: String) -> void:
	_picked = topic
	render()
