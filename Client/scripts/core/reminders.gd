class_name Reminders
extends Node
## Rời game thì đặt lời nhắc cho những việc sắp xong, trở lại thì gỡ hết. Luật nằm ở [ReminderRules].

static var phone: PhoneAlarms = PhoneAlarms.new()


func _ready() -> void:
	clear()
	Session.receipt_received.connect(_on_receipt)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		schedule()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		clear()
		_follow_link.call_deferred()


static func clear() -> void:
	phone.replace([])


static func schedule() -> void:
	if Session.state == null or not phone.is_ready():
		return
	var now: int = Session.server_now()
	# Đồng hồ điện thoại có thể lệch với máy chủ, còn lời nhắc thì chạy theo điện thoại.
	var drift: int = int(Time.get_unix_time_from_system()) - now
	var list: Array[Dictionary] = []
	for reminder: ReminderRules.Reminder in planned(Session.state, now):
		list.append({"at": (reminder.at + drift) * 1000, "text": reminder.text(), "link": reminder.link()})
	phone.replace(list)


static func planned(state: IslandState, now: int) -> Array[ReminderRules.Reminder]:
	var wanted: Array[ReminderRules.Kind] = []
	if Settings.reminders:
		wanted = ReminderRules.kinds(state).filter(func(kind: ReminderRules.Kind) -> bool: return Settings.reminds(kind))
	return ReminderRules.plan(ReminderRules.events(state, now), now, Time.get_time_zone_from_system().get("bias", 0) * 60, wanted)


func _follow_link() -> void:
	var link: String = phone.take_link()
	if not link.is_empty() and Session.state != null and Router.depth() == 0 and link in ReminderRules.LINKS.values():
		Router.open(link)


## Xin quyền sau quả trứng thứ hai, một lần, có lời giải thích trước hộp của Android (UX06 §5.2).
func _on_receipt(receipt: CommandReceipt) -> void:
	var egg: bool = receipt.started_job != null and receipt.started_job.kind == JobState.Kind.INCUBATE
	if egg and not receipt.pending and Session.state.account.tutorial_done and Settings.reminders and not Settings.reminders_asked and phone.can_ask():
		Router.open.call_deferred("remind")
