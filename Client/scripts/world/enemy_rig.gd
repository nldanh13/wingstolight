class_name EnemyRig
extends Skeleton3D
## Bộ khớp của kẻ địch PvE. Model của họa sĩ là khối liền không xương, nên mỗi loài có một bảng khớp ở đây.
## tools/import_buildings.gd dùng cùng bảng để ghi trọng số vào lưới; đổi bảng thì chạy lại công cụ đó.
## Động tác tính bằng công thức theo dáng loài, không cần clip.

enum Kind { BEAST, GIANT, FLYER, CRAWLER, GHOST, SERPENT }

## Khớp: phần thân nằm quá [member at] theo hướng [member way] thì đi theo khớp này, chuyển dần trong [member soft] mét.
class Joint:
	var title: StringName
	var parent: int
	var at: Vector3
	var way: Vector3
	var soft: float
	## Chỉ những đỉnh trong hộp này; mép hộp cũng chuyển dần.
	var low: Vector3
	var high: Vector3
	## Tay buông sát chân: ranh giới (ngang, cao) từ thấp lên cao, thay cho [member at] và [member way].
	var seam: PackedVector2Array
	## Khớp nằm trọn trong phần của khớp này, như bàn tay trong cánh tay.
	var inside: Joint

	func _init(title_: StringName, parent_: int, at_: Vector3, way_: Vector3, soft_: float, low_: Vector3 = -ANY, high_: Vector3 = ANY) -> void:
		title = title_
		parent = parent_
		at = at_
		way = way_.normalized()
		soft = soft_
		low = low_
		high = high_

	## Đỉnh này thuộc về khớp bao nhiêu phần.
	func hold(spot: Vector3) -> float:
		var past: float = (spot - at).dot(way)
		if not seam.is_empty():
			var edge: float = seam[0].x
			for i: int in seam.size() - 1:
				edge = lerpf(edge, seam[i + 1].x, clampf(inverse_lerp(seam[i].y, seam[i + 1].y, spot.y), 0.0, 1.0))
			past = spot.x * way.x - edge
		var share: float = smoothstep(0.0, soft, past) * (inside.hold(spot) if inside != null else 1.0)
		for axis: int in 3:
			share *= smoothstep(low[axis] - EDGE, low[axis] + EDGE, spot[axis]) * (1.0 - smoothstep(high[axis] - EDGE, high[axis] + EDGE, spot[axis]))
		return share


const ANY: Vector3 = Vector3(9, 9, 9)
const EDGE: float = 0.05
## Lúc chạm đòn và lúc xong, tính bằng giây khi [param rate] là 1; trùng clip của rồng.
const IMPACT: float = 0.5
const STRIKE_SECONDS: float = 1.15
const HIT_SECONDS: float = 0.6
const BLEND: int = 4

## Thú bốn chân: khớp cổ, đầu, gốc đuôi, chót đuôi (độ cao, độ dài tới trước).
const BEASTS: Dictionary[String, Array] = {
	"ENM_002": [Vector2(0.8, 0.4), Vector2(1.0, 0.6), Vector2(0.95, -0.62), Vector2(1.1, -0.82)],
	"ENM_009": [Vector2(0.62, 0.45), Vector2(0.9, 0.62), Vector2(0.42, -0.48), Vector2(0.3, -0.78)],
	"ENM_011": [Vector2(0.45, 0.42), Vector2(0.58, 0.66), Vector2(0.4, -0.42), Vector2(0.2, -0.75)],
	"ENM_018": [Vector2(0.55, 0.42), Vector2(0.78, 0.58), Vector2(0.4, -0.46), Vector2(0.25, -0.78)],
	"ENM_020": [Vector2(0.8, 0.38), Vector2(0.95, 0.62), Vector2(0.6, -0.54), Vector2(0.35, -0.84)],
	"ENM_023": [Vector2(0.55, 0.42), Vector2(0.78, 0.62), Vector2(0.4, -0.46), Vector2(0.25, -0.78)],
	"ENM_024": [Vector2(0.7, 0.38), Vector2(0.92, 0.6), Vector2(0.62, -0.52), Vector2(0.3, -0.84)],
}
## Người đá: hông, cổ, nửa bề ngang đầu, vai (ngang, cao), khuỷu, và khe giữa tay với chân (ngang, cao) từ thấp lên.
const GIANTS: Dictionary[String, Array] = {
	"ENM_007": [0.35, 1.0, 0.32, Vector2(0.46, 0.95), 0.62, Vector2(0.43, 0.3), Vector2(0.46, 0.8)],
	"ENM_013": [0.72, 1.33, 0.3, Vector2(0.4, 1.28), 0.86, Vector2(0.41, 0.4), Vector2(0.34, 0.85)],
	"ENM_017": [0.68, 1.22, 0.24, Vector2(0.34, 1.2), 0.8, Vector2(0.41, 0.33), Vector2(0.325, 0.45), Vector2(0.28, 0.85)],
	"ENM_019": [0.72, 1.3, 0.36, Vector2(0.38, 1.25), 0.84, Vector2(0.48, 0.3), Vector2(0.42, 0.45), Vector2(0.285, 0.85)],
	"ENM_022": [0.66, 1.3, 0.26, Vector2(0.48, 1.25), 0.78, Vector2(0.5, 0.16), Vector2(0.45, 0.25), Vector2(0.435, 0.37), Vector2(0.38, 0.85)],
	"ENM_025": [0.78, 1.38, 0.24, Vector2(0.33, 1.32), 0.92, Vector2(0.32, 0.45), Vector2(0.23, 0.85)],
}
## Loài có cánh: gốc cánh (ngang, cao), khớp giữa cánh, cổ, nửa bề ngang đầu.
const FLYERS: Dictionary[String, Array] = {
	"ENM_003": [Vector2(0.28, 0.8), 0.6, 0.82, 0.5],
	"ENM_006": [Vector2(0.32, 1.0), 0.66, 0.95, 0.42],
	"ENM_014": [Vector2(0.36, 1.0), 0.7, 0.92, 0.42],
}
## Loài bò sát đất, chân cắm yên: mặt đáy của mai, khớp đầu (cao, tới trước), nửa bề ngang đầu, đáy đầu.
const CRAWLERS: Dictionary[String, Array] = {
	"ENM_001": [0.18, Vector2(0.45, 0.42), 0.32, 0.12],
	"ENM_004": [0.35, Vector2(0.95, 0.4), 0.45, 0.8],
	"ENM_008": [0.2, Vector2(0.5, 0.2), 0.4, 0.12],
	"ENM_012": [0.2, Vector2(0.55, 0.42), 0.6, 0.2],
	"ENM_021": [0.3, Vector2(0.55, 0.58), 0.42, 0.25],
}
## Bóng ma: hai khớp dọc thân.
const GHOSTS: Dictionary[String, Vector2] = {"ENM_010": Vector2(0.3, 0.72), "ENM_015": Vector2(0.25, 0.8), "ENM_016": Vector2(0.35, 0.7)}

static var _joints: Dictionary[String, Array] = {}

var kind: Kind
var _bones: Dictionary[StringName, int] = {}
var _time: float = randf() * 10.0
var _strike: float = STRIKE_SECONDS
var _hit: float = HIT_SECONDS
var _rate: float = 1.0
var _heavy: float = 1.0
## Dơi bay tại chỗ, cú đứng dưới đất.
var _hover: bool = false


func _init(id: String, boss: bool = false) -> void:
	name = "Rig"
	kind = kind_of(id)
	_heavy = 0.75 if boss else 1.0
	_hover = id == "ENM_003"
	var list: Array[Joint] = joints(id)
	for i: int in list.size():
		var joint: Joint = list[i]
		add_bone(joint.title)
		_bones[joint.title] = i
		if joint.parent >= 0:
			set_bone_parent(i, joint.parent)
		var from: Vector3 = list[joint.parent].at if joint.parent >= 0 else Vector3.ZERO
		set_bone_rest(i, Transform3D(Basis.IDENTITY, joint.at - from))
	reset_bone_poses()


static func kind_of(id: String) -> Kind:
	if BEASTS.has(id):
		return Kind.BEAST
	if GIANTS.has(id):
		return Kind.GIANT
	if FLYERS.has(id):
		return Kind.FLYER
	if CRAWLERS.has(id):
		return Kind.CRAWLER
	return Kind.GHOST if GHOSTS.has(id) else Kind.SERPENT


## Khớp 0 luôn là gốc, giữ phần không ai nhận (bàn chân).
static func joints(id: String) -> Array[Joint]:
	if _joints.has(id):
		return _joints[id]
	var out: Array[Joint] = [Joint.new(&"root", -1, Vector3.ZERO, Vector3.UP, 0.01)]
	match kind_of(id):
		Kind.BEAST:
			var spots: Array = BEASTS[id]
			var neck: Vector2 = spots[0]
			var head: Vector2 = spots[1]
			var tail: Vector2 = spots[2]
			var tip: Vector2 = spots[3]
			out.append(Joint.new(&"trunk", 0, Vector3(0, 0.15, 0), Vector3.UP, 0.35))
			out.append(Joint.new(&"neck", 1, Vector3(0, neck.x, neck.y - 0.1), Vector3(0, 0.6, 0.8), 0.3))
			out.append(Joint.new(&"head", 2, Vector3(0, head.x, head.y - 0.08), Vector3(0, 0.5, 0.86), 0.2))
			out.append(Joint.new(&"tail", 1, Vector3(0, tail.x, tail.y), Vector3.FORWARD, 0.2))
			out.append(Joint.new(&"tip", 4, Vector3(0, tip.x, tip.y), Vector3.FORWARD, 0.2))
		Kind.GIANT:
			var spots: Array = GIANTS[id]
			var shoulder: Vector2 = spots[3]
			var wide: float = spots[2]
			out.append(Joint.new(&"trunk", 0, Vector3(0, spots[0], 0), Vector3.UP, 0.25))
			out.append(Joint.new(&"head", 1, Vector3(0, spots[1], 0), Vector3.UP, 0.1, Vector3(-wide, -9, -9), Vector3(wide, 9, 9)))
			for side: int in [1, -1]:
				# Bàn chân thò ra ngang tầm tay, nên phần sát đất không thuộc về tay.
				var arm: Joint = Joint.new(&"arm_l" if side > 0 else &"arm_r", 1, Vector3(shoulder.x * side, shoulder.y, 0), Vector3(side, 0, 0), 0.05, Vector3(-9, 0.12 if id == "ENM_022" else 0.18, -9))
				if id == "ENM_022":
					# Cái cây trên vai đứng yên theo lưng.
					arm.high.y = 1.45
				arm.seam = spots.slice(5) + [Vector2(shoulder.x, 1.0)]
				var hand: Joint = Joint.new(&"hand_l" if side > 0 else &"hand_r", out.size(), Vector3((shoulder.x + 0.15) * side, spots[4], 0), Vector3.DOWN, 0.16)
				hand.inside = arm
				out.append(arm)
				out.append(hand)
		Kind.FLYER:
			var spots: Array = FLYERS[id]
			var root: Vector2 = spots[0]
			var wide: float = spots[3]
			out.append(Joint.new(&"trunk", 0, Vector3(0, 0.2, 0), Vector3.UP, 0.3))
			out.append(Joint.new(&"head", 1, Vector3(0, spots[2], 0), Vector3.UP, 0.16, Vector3(-wide, -9, -9), Vector3(wide, 9, 9)))
			for side: int in [1, -1]:
				var wing: int = out.size()
				var top: float = 0.96 if id == "ENM_003" else 9.0
				out.append(Joint.new(&"wing_l" if side > 0 else &"wing_r", 1, Vector3(root.x * side, root.y, 0), Vector3(side, 0, 0), 0.16, Vector3(-9, 0.3, -9), Vector3(9, top, 9)))
				out.append(Joint.new(&"tip_l" if side > 0 else &"tip_r", wing, Vector3((spots[1] as float) * side, root.y, 0), Vector3(side, 0, 0), 0.25))
		Kind.CRAWLER:
			var spots: Array = CRAWLERS[id]
			var head: Vector2 = spots[1]
			var wide: float = spots[2]
			out.append(Joint.new(&"trunk", 0, Vector3(0, spots[0], 0), Vector3.UP, 0.3))
			out.append(Joint.new(&"head", 1, Vector3(0, head.x, head.y), Vector3(0, 0, 1), 0.18, Vector3(-wide, spots[3], -9), Vector3(wide, 9, 9)))
			if id == "ENM_004":
				for side: int in [1, -1]:
					out.append(Joint.new(&"claw_l" if side > 0 else &"claw_r", 1, Vector3(0.6 * side, 0.45, 0.35), Vector3(0, 0, 1), 0.15, Vector3(0 if side > 0 else -9, -9, -9), Vector3(9 if side > 0 else 0, 0.55, 9)))
			elif id == "ENM_008":
				out.append(Joint.new(&"belly", 1, Vector3(0, 0.55, -0.1), Vector3(0, 0, -1), 0.2, Vector3(-0.5, -9, -9), Vector3(0.5, 9, 9)))
		Kind.GHOST:
			var spots: Vector2 = GHOSTS[id]
			out.append(Joint.new(&"trunk", 0, Vector3(0, spots.x, 0), Vector3.UP, 0.4))
			out.append(Joint.new(&"head", 1, Vector3(0, spots.y, 0), Vector3.UP, 0.35))
			if id == "ENM_015":
				out.append(Joint.new(&"hands", 1, Vector3(0, 0.6, 0.3), Vector3(0, 0, 1), 0.2, Vector3(-9, 0.15, -9), Vector3(9, 0.72, 9)))
		Kind.SERPENT:
			out.append(Joint.new(&"tail", 0, Vector3(0, 0.25, -0.45), Vector3(0, 0, -1), 0.3))
			out.append(Joint.new(&"trunk", 0, Vector3(0, 0.3, 0.55), Vector3.UP, 0.35, Vector3(-9, -9, 0.0), ANY))
			out.append(Joint.new(&"neck", 2, Vector3(0, 0.8, 0.45), Vector3.UP, 0.3, Vector3(-9, -9, 0.0), ANY))
			out.append(Joint.new(&"head", 3, Vector3(0, 1.2, 0.5), Vector3(0, 0.3, 1), 0.2, Vector3(-9, 0.85, -9), ANY))
	_joints[id] = out
	return out


## Ghi khớp và trọng số cho lưới, để tools/import_buildings.gd lưu cùng.
static func bind(id: String, arrays: Array) -> void:
	var list: Array[Joint] = joints(id)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	for spot: Vector3 in spots:
		var share: PackedFloat32Array = []
		share.resize(list.size())
		share[0] = 1.0
		for i: int in range(1, list.size()):
			# Lấy phần của mọi khớp phía trên, để bàn tay thấp hơn hông vẫn theo vai.
			var part: float = list[i].hold(spot)
			var above: int = list[i].parent
			while above >= 0 and part > 0.0:
				share[i] += share[above] * part
				share[above] *= 1.0 - part
				above = list[above].parent
		var order: Array = range(list.size())
		order.sort_custom(func(a: int, b: int) -> bool: return share[a] > share[b])
		var total: float = 0.0
		for k: int in BLEND:
			total += share[order[k]] if k < order.size() else 0.0
		for k: int in BLEND:
			bones.append(order[k] if k < order.size() else 0)
			weights.append(share[order[k]] / total if k < order.size() else 0.0)
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights


## Ra đòn, chạm sau [constant IMPACT] giây chia [param rate].
func strike(rate: float) -> void:
	_strike = 0.0
	_rate = rate


func recoil(rate: float) -> void:
	# Đang vung đòn thì để đòn đi hết.
	if _strike >= IMPACT:
		_hit = 0.0
		_rate = rate


func _process(delta: float) -> void:
	_time += delta * _heavy
	_strike = minf(_strike + delta * _rate, STRIKE_SECONDS)
	_hit = minf(_hit + delta * _rate, HIT_SECONDS)
	pose(_time, swing(_strike), jolt(_hit))


## Từ 0 lấy đà xuống -1, bật lên 1 đúng lúc chạm, rồi về 0.
static func swing(seconds: float) -> float:
	if seconds < IMPACT * 0.62:
		return -ease(seconds / (IMPACT * 0.62), 0.5)
	if seconds < IMPACT:
		return lerpf(-1.0, 1.0, ease((seconds - IMPACT * 0.62) / (IMPACT * 0.38), 2.0))
	return 1.0 - smoothstep(IMPACT + 0.12, STRIKE_SECONDS, seconds)


static func jolt(seconds: float) -> float:
	return smoothstep(0.0, 0.08, seconds) * (1.0 - smoothstep(0.14, HIT_SECONDS, seconds))


## Dáng ở giây [param t]. [param blow] từ -1 (lấy đà) tới 1 (chạm), [param pain] từ 0 tới 1.
func pose(t: float, blow: float, pain: float) -> void:
	var back: float = maxf(-blow, 0.0)
	var hit: float = maxf(blow, 0.0)
	# Ra đòn hay đau thì nhịp nghỉ lắng xuống.
	var calm: float = 1.0 - 0.8 * maxf(absf(blow), pain)
	var breath: float = sin(t * 2.2) * calm
	match kind:
		Kind.BEAST:
			_shift(&"trunk", Vector3(0, breath * 0.012 - back * 0.05, -back * 0.08 + hit * 0.1 - pain * 0.05))
			_turn(&"trunk", Vector3(-back * 0.1 + hit * 0.08, 0, pain * 0.08))
			_turn(&"neck", Vector3(breath * 0.05 - back * 0.4 + hit * 0.35 - pain * 0.3, sin(t * 0.7) * 0.14 * calm + pain * 0.3, 0))
			_turn(&"head", Vector3(sin(t * 2.2 - 0.7) * 0.05 * calm + back * 0.25 - hit * 0.2, sin(t * 0.7 - 0.5) * 0.12 * calm, pain * 0.2))
			_turn(&"tail", Vector3(sin(t * 1.1) * 0.05 + back * 0.12, sin(t * 1.9) * 0.2 * calm - hit * 0.25, 0))
			_turn(&"tip", Vector3(0, sin(t * 1.9 - 0.9) * 0.32 * calm + hit * 0.3, 0))
		Kind.GIANT:
			_shift(&"trunk", Vector3(0, breath * 0.012, 0))
			_turn(&"trunk", Vector3(breath * 0.02 - back * 0.18 + hit * 0.34 - pain * 0.2, sin(t * 0.8) * 0.05 * calm - back * 0.2 + hit * 0.15, sin(t * 1.1) * 0.02 * calm))
			_turn(&"head", Vector3(-breath * 0.03 + back * 0.12 - hit * 0.2 - pain * 0.15, sin(t * 0.6) * 0.2 * calm + pain * 0.25, 0))
			# Tay phải bổ từ trên xuống, tay trái vung ngược để giữ thăng bằng.
			_turn(&"arm_r", Vector3(sin(t * 1.1) * 0.07 * calm - back * 1.25 - hit * 0.7 - pain * 0.2, 0, -breath * 0.03 - pain * 0.15))
			_turn(&"arm_l", Vector3(-sin(t * 1.1) * 0.07 * calm + back * 0.25 - hit * 0.15 - pain * 0.2, 0, breath * 0.03 + pain * 0.15))
			_turn(&"hand_r", Vector3(-0.06 + sin(t * 1.1 - 0.6) * 0.06 * calm - back * 0.6, 0, 0))
			_turn(&"hand_l", Vector3(-0.06 - sin(t * 1.1 - 0.6) * 0.06 * calm - hit * 0.3, 0, 0))
		Kind.FLYER:
			var beat: float = t * (9.0 if _hover else 2.0)
			var wide: float = 0.5 if _hover else 0.1
			_shift(&"trunk", Vector3(0, -sin(beat - 0.5) * (0.035 if _hover else 0.008), hit * 0.08 - back * 0.06))
			_turn(&"trunk", Vector3(-back * 0.15 + hit * 0.25 - pain * 0.2, 0, sin(t * 1.3) * 0.04 * calm))
			_turn(&"head", Vector3(breath * 0.03 + back * 0.1 + hit * 0.1, sin(t * 0.6) * (0.12 if _hover else 0.3) * calm + pain * 0.3, pain * 0.15))
			var up: float = sin(beat) * wide * calm + back * 0.7 - hit * 0.45 + pain * 0.4
			var late: float = sin(beat - 0.9) * wide * 0.9 * calm + back * 0.3 - hit * 0.5
			_turn(&"wing_l", Vector3(0, -hit * 0.3, up))
			_turn(&"wing_r", Vector3(0, hit * 0.3, -up))
			_turn(&"tip_l", Vector3(0, 0, late))
			_turn(&"tip_r", Vector3(0, 0, -late))
		Kind.CRAWLER:
			_shift(&"trunk", Vector3(sin(t * 1.3) * 0.012 * calm, breath * 0.018 - back * 0.05 - pain * 0.05, -back * 0.1 + hit * 0.14 - pain * 0.06))
			_turn(&"trunk", Vector3(-back * 0.1 + hit * 0.1 - pain * 0.08, sin(t * 0.8) * 0.03 * calm, sin(t * 1.3) * 0.025 * calm))
			_turn(&"head", Vector3(sin(t * 2.2 - 0.6) * 0.07 * calm - back * 0.22 + hit * 0.25 - pain * 0.15, sin(t * 0.7) * 0.12 * calm, 0))
			_turn(&"claw_l", Vector3(sin(t * 1.6) * 0.1 * calm - back * 0.35 + hit * 0.15, -back * 0.3 + hit * 0.35, 0))
			_turn(&"claw_r", Vector3(sin(t * 1.6 - 1.4) * 0.1 * calm - back * 0.35 + hit * 0.15, back * 0.3 - hit * 0.35, 0))
			_turn(&"belly", Vector3(sin(t * 2.2 - 0.9) * 0.04 * calm + maxf(back, hit) * 0.18, 0, 0))
		Kind.GHOST:
			_turn(&"trunk", Vector3(sin(t * 1.2) * 0.05 * calm - back * 0.22 + hit * 0.2 - pain * 0.2, sin(t * 0.7) * 0.08 * calm, sin(t * 1.5) * 0.07 * calm))
			_turn(&"head", Vector3(sin(t * 1.2 - 0.8) * 0.06 * calm - back * 0.12 + hit * 0.1, sin(t * 0.7 - 0.5) * 0.12 * calm + pain * 0.3, sin(t * 1.5 - 0.9) * 0.09 * calm))
			_turn(&"hands", Vector3(sin(t * 1.6) * 0.1 * calm - back * 0.6 + hit * 0.25, 0, 0))
			_shift(&"trunk", Vector3(0, breath * 0.015, hit * 0.14 - back * 0.08))
		Kind.SERPENT:
			_turn(&"tail", Vector3(0, sin(t * 1.6) * 0.18 + hit * 0.2, 0))
			_turn(&"trunk", Vector3(breath * 0.03 - back * 0.28 + hit * 0.35 - pain * 0.2, sin(t * 0.9) * 0.08 * calm, sin(t * 0.9) * 0.08 * calm))
			_turn(&"neck", Vector3(-breath * 0.04 - back * 0.15 + hit * 0.25, sin(t * 0.9 - 0.7) * 0.12 * calm, sin(t * 0.9 - 0.7) * 0.07 * calm))
			_turn(&"head", Vector3(sin(t * 2.2 - 0.9) * 0.04 * calm + back * 0.4 - hit * 0.45 - pain * 0.2, sin(t * 0.9 - 1.3) * 0.1 * calm + pain * 0.3, 0))


func _turn(bone: StringName, angles: Vector3) -> void:
	if _bones.has(bone):
		set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(angles))


func _shift(bone: StringName, by: Vector3) -> void:
	if _bones.has(bone):
		set_bone_pose_position(_bones[bone], get_bone_rest(_bones[bone]).origin + by)
