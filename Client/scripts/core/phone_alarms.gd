class_name PhoneAlarms
extends RefCounted
## Cầu nối tới phần Android trong tools/reminders. Máy khác không có phần này nên [method is_ready] trả false.
## Mọi lời nhắc nằm trên máy người chơi, không gửi gì ra ngoài.

const PACKAGE: String = "com.wingstolight.reminders.Reminders"

var _java: Object
var _runtime: Object


func _init() -> void:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	_runtime = Engine.get_singleton("AndroidRuntime")
	_java = Engine.get_singleton("JavaClassWrapper").call("wrap", PACKAGE)


func is_ready() -> bool:
	return _java != null


## Người chơi và Android đang cho phép game hiện thông báo.
func is_allowed() -> bool:
	return _ask("isAllowed") == true


## Android 13 trở lên và người chơi chưa trả lời hộp xin quyền.
func can_ask() -> bool:
	return _ask("canAsk") == true


func ask() -> void:
	_ask("ask")


func open_settings() -> void:
	_ask("openSettings")


## Màn mà lời nhắc vừa chạm muốn mở, rỗng nếu game được mở cách khác. Đọc một lần là hết.
func take_link() -> String:
	return str(_ask("takeLink")) if is_ready() else ""


## Thay toàn bộ lời nhắc cũ. Mỗi mục: at (mili giây UTC), text, link.
func replace(reminders: Array[Dictionary]) -> void:
	if is_ready():
		_java.call("replace", _runtime.call("getActivity"), I18n.t("ui.set.tab.notify"), JSON.stringify(reminders))


func _ask(method: String) -> Variant:
	return _java.call(method, _runtime.call("getActivity")) if is_ready() else null
