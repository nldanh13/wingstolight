extends TestCase

const HOUR: int = 3600
## 10:00 ngày 1/3/2027 ở múi giờ UTC+7.
const TEN: int = 1803870000
const OFFSET: int = 7 * HOUR

class FakePhone extends PhoneAlarms:
	var sent: Array[Dictionary] = []
	var asked: int = 0

	func is_ready() -> bool:
		return true

	func is_allowed() -> bool:
		return false

	func can_ask() -> bool:
		return true

	func ask() -> void:
		asked += 1

	func replace(reminders: Array[Dictionary]) -> void:
		sent = reminders


func _plan(events: Array[ReminderRules.Event]) -> Array[ReminderRules.Reminder]:
	var all: Array[ReminderRules.Kind] = []
	all.assign(ReminderRules.Kind.values())
	return ReminderRules.plan(events, TEN, OFFSET, all)


func _event(kind: ReminderRules.Kind, hours: float) -> ReminderRules.Event:
	return ReminderRules.Event.new(kind, TEN + int(hours * HOUR))


static func _clock(at: int) -> String:
	var day: Dictionary = Time.get_datetime_dict_from_unix_time(at + OFFSET)
	return "%d %02d:%02d" % [day.day, day.hour, day.minute]


func test_the_clock_of_this_test_is_right() -> void:
	equal(_clock(TEN), "1 10:00")


func test_night_waits_for_morning_and_becomes_one() -> void:
	var out: Array[ReminderRules.Reminder] = _plan([
		_event(ReminderRules.Kind.HATCH, 12.5), _event(ReminderRules.Kind.EVOLVE, 15), _event(ReminderRules.Kind.ECONOMY, 20)] as Array[ReminderRules.Event])
	equal(out.size(), 1)
	equal(_clock(out[0].at), "2 08:00")
	equal(out[0].events.size(), 3)
	equal(out[0].link(), "", "mixed work opens the island")
	equal(ReminderRules.after_quiet(TEN + 12 * HOUR - 1, OFFSET), TEN + 12 * HOUR - 1, "21:59:59 is fine")
	equal(_clock(ReminderRules.after_quiet(TEN + 12 * HOUR, OFFSET)), "2 08:00", "22:00 is quiet")
	equal(_clock(ReminderRules.after_quiet(TEN + 22 * HOUR, OFFSET)), "2 08:00", "08:00 is not")


func test_close_work_is_told_once_when_the_last_is_done() -> void:
	var out: Array[ReminderRules.Reminder] = _plan([
		_event(ReminderRules.Kind.HATCH, 1), _event(ReminderRules.Kind.HATCH, 1.4), _event(ReminderRules.Kind.EVOLVE, 1.6)] as Array[ReminderRules.Event])
	equal(out.size(), 2)
	equal(_clock(out[0].at), "1 11:24", "never before the work is done")
	equal(out[0].link(), "hatch")
	check(out[0].text().contains("2"), out[0].text())
	equal(out[1].link(), "dragons")


func test_three_a_day_at_most() -> void:
	var many: Array[ReminderRules.Event] = []
	for i: int in 9:
		many.append(_event(ReminderRules.Kind.HATCH, 1 + i))
	many.append(_event(ReminderRules.Kind.HATCH, 24))
	var out: Array[ReminderRules.Reminder] = _plan(many)
	equal(out.size(), 4)
	equal(_clock(out[3].at), "2 10:00")


func test_only_wanted_kinds_and_not_at_once() -> void:
	var events: Array[ReminderRules.Event] = [ReminderRules.Event.new(ReminderRules.Kind.HATCH, TEN + 1), _event(ReminderRules.Kind.RESEARCH, 1)]
	var out: Array[ReminderRules.Reminder] = ReminderRules.plan(events, TEN, OFFSET, [ReminderRules.Kind.HATCH] as Array[ReminderRules.Kind])
	equal(out.size(), 1)
	equal(out[0].at, TEN + ReminderRules.SOONEST)
	check(not Settings.reminds(ReminderRules.Kind.RESEARCH) and Settings.reminds(ReminderRules.Kind.HATCH), "research is off until asked for (D12.24)")


func test_an_island_gives_its_running_work() -> void:
	var state: IslandState = IslandState.new()
	var egg: JobState = JobState.new()
	egg.kind = JobState.Kind.INCUBATE
	egg.end_at = TEN + HOUR
	var build: JobState = JobState.new()
	build.end_at = TEN + HOUR
	state.jobs.append_array([egg, build])
	equal(ReminderRules.events(state, TEN).size(), 0, "not while learning the game")
	state.account.tutorial_done = true
	var kinds: Array = ReminderRules.events(state, TEN).map(func(event: ReminderRules.Event) -> ReminderRules.Kind: return event.kind)
	equal(kinds, [ReminderRules.Kind.HATCH, ReminderRules.Kind.QUEST], "the egg and the next day")
	equal(ReminderRules.events(state, TEN + 2 * HOUR).size(), 1, "a hatched egg is not told again")
	check(not ReminderRules.kinds(state).has(ReminderRules.Kind.RESEARCH), "no switch for a closed feature")


func test_leaving_sets_reminders_and_coming_back_clears_them() -> void:
	var before: IslandState = Session.state
	var real: PhoneAlarms = Reminders.phone
	var phone: FakePhone = FakePhone.new()
	Reminders.phone = phone
	Session.state = IslandState.new()
	Session.state.account.tutorial_done = true
	var egg: JobState = JobState.new()
	egg.kind = JobState.Kind.INCUBATE
	egg.end_at = Session.server_now() + HOUR
	Session.state.jobs.append(egg)
	Reminders.schedule()
	equal(phone.sent.size(), 1)
	check(int(phone.sent[0].at) >= int(Time.get_unix_time_from_system() + HOUR - 5) * 1000, "milliseconds on the phone's clock")
	equal(phone.sent[0].link, "hatch")
	Settings.reminders = false
	Reminders.schedule()
	equal(phone.sent.size(), 0, "the main switch")
	Settings.reminders = true
	Reminders.schedule()
	Reminders.clear()
	equal(phone.sent.size(), 0, "back in the game")
	Reminders.phone = real
	Session.state = before


func test_the_question_and_the_settings_fit() -> void:
	var before: IslandState = Session.state
	var real: PhoneAlarms = Reminders.phone
	Reminders.phone = FakePhone.new()
	Session.state = IslandState.new()
	var ask: RemindScreen = RemindScreen.new()
	ask._draw_body(UiKit.column(), Session.state)
	var settings: SettingsScreen = SettingsScreen.new()
	var list: VBoxContainer = VBoxContainer.new()
	settings._notify(list, Session.state)
	equal(list.get_child_count(), 2 + ReminderRules.kinds(Session.state).size(), "main switch, blocked note, one switch each")
	for node: Node in [ask, settings, list] as Array[Node]:
		node.free()
	Reminders.phone = real
	Session.state = before
