@tool
extends EditorPlugin
## Kèm thư viện nhắc việc vào bản Android. tools/build-android.mjs dựng tệp .aar ngay trước khi xuất.

var _export: AddLibrary = AddLibrary.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class AddLibrary extends EditorExportPlugin:
	const LIBRARY: String = "res://build/reminders.aar"

	func _get_name() -> String:
		return "Reminders"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return [LIBRARY]
