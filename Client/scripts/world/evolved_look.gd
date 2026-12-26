class_name EvolvedLook
extends RefCounted
## Hình rồng đã tiến hóa, tới khi có model riêng được duyệt. Không gắn thêm vật nào: sừng, mào, tai, cánh và chót đuôi của chính con rồng
## lớn dần theo bậc, da đổi sắc từ chính màu của loài và viền sáng rõ hơn. Nhánh Chiến đấu vươn dài, màu sâu và lạnh hơn; nhánh Hộ vệ dày, tròn, màu sáng và ấm hơn.
## Kích thước thân không đổi (D08.13), không thêm lượt vẽ nào.

## Độ mạnh của viền sáng theo bậc, từ bậc một.
const RIMS: Array[float] = [0.45, 0.6, 0.8]
## Mỗi bậc sắc da xoay thêm chừng này vòng màu về phía tím chàm (Chiến đấu) hoặc vàng (Hộ vệ).
const COLD_TURN: float = 0.02
const WARM_TURN: float = 0.028
const COLD: float = 0.75
const WARM: float = 0.15
## Phần lớn thêm ở mỗi bậc, bậc ba được đủ ba phần. Sừng tính riêng ngang, cao, dày.
const SHARP: Dictionary[String, Vector3] = {
	"horns": Vector3(0.03, 0.13, 0.05), "crest": Vector3(0.03, 0.13, 0.05), "ears": Vector3(0.05, 0.08, 0.05), "wings": Vector3(0.055, 0.055, 0.055), "tip": Vector3(0.08, 0.08, 0.08),
}
const ROUND: Dictionary[String, Vector3] = {
	"horns": Vector3(0.04, 0.07, 0.1), "crest": Vector3(0.1, 0.08, 0.1), "ears": Vector3(0.11, 0.09, 0.08), "wings": Vector3(0.035, 0.035, 0.035), "tip": Vector3(0.12, 0.12, 0.12),
}


## Cho sừng, mào, tai, cánh và chót đuôi lớn thêm, nhân vào cỡ sẵn có.
static func shape(skeleton: Skeleton3D, node: Catalog.Evolution) -> void:
	if node == null:
		return
	var growth: Dictionary[String, Vector3] = SHARP if node.branch == "assault" else ROUND
	for part: String in growth:
		DragonBearing.grow(skeleton, part, Vector3.ONE + growth[part] * node.tier)


## Da của loài trong [param plain] đổi sắc theo nhánh và bậc; nét vẽ và hai mắt giữ nguyên.
static func tint(plain: ShaderMaterial, node: Catalog.Evolution) -> ShaderMaterial:
	var fierce: bool = node.branch == "assault"
	var paint: ShaderMaterial = plain.duplicate()
	paint.set_shader_parameter(&"evolved_pole", COLD if fierce else WARM)
	paint.set_shader_parameter(&"evolved_turn", (COLD_TURN if fierce else WARM_TURN) * node.tier)
	paint.set_shader_parameter(&"evolved_rich", 1.0 + (0.08 if fierce else 0.02) * node.tier)
	paint.set_shader_parameter(&"evolved_light", 1.0 + (-0.045 if fierce else 0.035) * node.tier)
	paint.set_shader_parameter(&"rim_strength", RIMS[node.tier - 1])
	return paint
