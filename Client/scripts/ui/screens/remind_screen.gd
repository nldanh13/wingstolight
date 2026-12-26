class_name RemindScreen
extends SmallWindow
## Hỏi trước khi Android hiện hộp xin quyền thông báo. Chỉ hiện một lần; đổi ý thì vào Cài đặt.


func _init() -> void:
	super("ui.remind.title")


func _ready() -> void:
	Settings.reminders_asked = true
	Settings.save()
	super()


func _draw_body(body: VBoxContainer, _state: IslandState) -> void:
	body.add_child(UiKit.paragraph(I18n.t("ui.remind.why"), "BodyLabel"))
	body.add_child(UiKit.paragraph(I18n.t("ui.remind.calm"), "SoftLabel"))
	var line: HBoxContainer = UiKit.row(16)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(UiKit.button(I18n.t("ui.remind.no"), func() -> void:
		Settings.reminders = false
		Settings.save()
		Router.back()))
	line.add_child(UiKit.button(I18n.t("ui.remind.yes"), func() -> void:
		Router.back()
		Reminders.phone.ask(), "PrimaryButton"))
	body.add_child(line)
