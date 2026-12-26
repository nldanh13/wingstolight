class_name ReminderRules
extends RefCounted
## Những lời nhắc điện thoại sẽ hiện khi người chơi đã rời game (UX06 §5.2, INTERNATIONAL-MARKETS §4).
## Hàm thuần: [Reminders] chỉ đặt đúng danh sách trả về, mọi giờ tính theo giờ máy chủ.

enum Kind { ECONOMY, HATCH, EVOLVE, RESEARCH, QUEST }

const DAY: int = 86400
## Không nhắc trong giờ này của máy; việc rơi vào đó dời tới lúc hết giờ yên tĩnh.
const QUIET_FROM: int = 22 * 3600
const QUIET_TO: int = 8 * 3600
## Các việc xong trong cùng khoảng này gom thành một lời.
const BATCH: int = 30 * 60
const MOST_A_DAY: int = 3
## Vừa rời game thì chưa nhắc ngay.
const SOONEST: int = 60
## Nghiên cứu và nhiệm vụ ngày mặc định tắt.
const OFF_AT_FIRST: Array[Kind] = [Kind.RESEARCH, Kind.QUEST]
## Màn mở ra khi chạm vào lời nhắc; kinh tế thì về đảo.
const LINKS: Dictionary[Kind, String] = {Kind.HATCH: "hatch", Kind.EVOLVE: "dragons", Kind.RESEARCH: "research", Kind.QUEST: "quests"}

class Event extends RefCounted:
	var kind: Kind
	var at: int

	func _init(p_kind: Kind, p_at: int) -> void:
		kind = p_kind
		at = p_at

class Reminder extends RefCounted:
	var at: int
	var events: Array[Event] = []

	func text() -> String:
		var kinds: Dictionary[Kind, bool] = {}
		for event: Event in events:
			kinds[event.kind] = true
		return I18n.t("ui.remind.many", {"n": str(events.size())}) if events.size() > 1 and kinds.size() > 1 else I18n.t("ui.remind." + ReminderRules.name_of(events[0].kind), {"n": str(events.size())})

	func link() -> String:
		for event: Event in events:
			if event.kind != events[0].kind:
				return ""
		return LINKS.get(events[0].kind, "")


static func name_of(kind: Kind) -> String:
	return (Kind.keys()[kind] as String).to_lower()


## Loại nào có nghĩa trên đảo này.
static func kinds(state: IslandState) -> Array[Kind]:
	var out: Array[Kind] = [Kind.HATCH]
	if state.evolution_enabled:
		out.append(Kind.EVOLVE)
	out.append(Kind.ECONOMY)
	if state.research.enabled:
		out.append(Kind.RESEARCH)
	out.append(Kind.QUEST)
	return out


## Những việc sẽ xong sau [param now]. Kho đã đầy lúc rời đi thì người chơi đã thấy, không nhắc.
static func events(state: IslandState, now: int) -> Array[Event]:
	var out: Array[Event] = []
	if not state.account.tutorial_done:
		return out
	for job: JobState in state.jobs:
		if job.kind == JobState.Kind.INCUBATE:
			out.append(Event.new(Kind.HATCH, job.end_at))
	if state.evolution != null:
		var done: int = state.evolution.end_at
		out.append(Event.new(Kind.EVOLVE, done))
		for waiting: EvolutionRules.Running in state.evolution_queue:
			done += EvolutionRules.seconds(Catalog.p1().evolution(waiting.node))
			out.append(Event.new(Kind.EVOLVE, done))
	for slot: ResearchState.Slot in state.research.used_slots:
		if not slot.tech_id.is_empty():
			out.append(Event.new(Kind.RESEARCH, slot.end_at))
	var full: int = 0
	for building: BuildingState in state.buildings:
		var at: int = building.reaches_at(building.buffer_cap, now)
		if at > now and (full == 0 or at < full):
			full = at
	if full > 0:
		out.append(Event.new(Kind.ECONOMY, full))
	out.append(Event.new(Kind.QUEST, (now / DAY + 1) * DAY))
	return out.filter(func(event: Event) -> bool: return event.at > now)


## [param offset] là số giây giờ máy nhanh hơn UTC, [param wanted] là các loại người chơi đang bật.
static func plan(all: Array[Event], now: int, offset: int, wanted: Array[Kind]) -> Array[Reminder]:
	var due: Array[Event] = []
	for event: Event in all:
		if wanted.has(event.kind):
			due.append(Event.new(event.kind, after_quiet(maxi(event.at, now + SOONEST), offset)))
	due.sort_custom(func(a: Event, b: Event) -> bool: return a.at < b.at or a.at == b.at and a.kind < b.kind)
	var out: Array[Reminder] = []
	var first: int = 0
	for event: Event in due:
		if out.is_empty() or event.at - first >= BATCH:
			var reminder: Reminder = Reminder.new()
			out.append(reminder)
			first = event.at
		# Nhắc lúc việc muộn nhất trong nhóm xong, không báo trước.
		out[-1].at = event.at
		out[-1].events.append(event)
	var days: Dictionary[int, int] = {}
	return out.filter(func(reminder: Reminder) -> bool:
		var day: int = (reminder.at + offset) / DAY
		days[day] = days.get(day, 0) + 1
		return days[day] <= MOST_A_DAY)


## Lúc sớm nhất từ [param at] nằm ngoài giờ yên tĩnh của máy.
static func after_quiet(at: int, offset: int) -> int:
	var clock: int = posmod(at + offset, DAY)
	if clock >= QUIET_FROM:
		return at + DAY - clock + QUIET_TO
	return at + QUIET_TO - clock if clock < QUIET_TO else at
