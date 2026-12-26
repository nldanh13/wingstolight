class_name DragonMouths
## Chót hàm dưới của từng loài ở dáng nghỉ, đo từ khớp hàm: x là quãng về phía trước, y là quãng xuống dưới.
## Nặn lại đầu rồng thì bài kiểm test_the_breath_starts_between_the_jaws báo số cần ghi lại.

const LIPS: Dictionary[String, Vector2] = {
	"DRG_001": Vector2(0.29, 0.08), "DRG_002": Vector2(0.34, 0.04), "DRG_003": Vector2(0.26, 0.08), "DRG_004": Vector2(0.27, 0.08), "DRG_005": Vector2(0.35, 0.05),
	"DRG_006": Vector2(0.24, 0.10), "DRG_007": Vector2(0.28, 0.04), "DRG_008": Vector2(0.28, 0.07), "DRG_009": Vector2(0.30, 0.07), "DRG_010": Vector2(0.28, 0.07),
	"DRG_011": Vector2(0.31, 0.04), "DRG_012": Vector2(0.33, 0.08), "DRG_013": Vector2(0.31, 0.00), "DRG_014": Vector2(0.34, 0.03), "DRG_015": Vector2(0.33, 0.04),
	"DRG_016": Vector2(0.29, 0.08), "DRG_017": Vector2(0.33, 0.07), "DRG_018": Vector2(0.27, 0.13), "DRG_019": Vector2(0.32, 0.06), "DRG_020": Vector2(0.35, 0.15),
	"DRG_021": Vector2(0.25, 0.03), "DRG_022": Vector2(0.22, 0.04), "DRG_023": Vector2(0.18, 0.04), "DRG_024": Vector2(0.23, 0.04), "DRG_025": Vector2(0.20, 0.03),
	"DRG_026": Vector2(0.25, 0.04), "DRG_027": Vector2(0.23, 0.03), "DRG_028": Vector2(0.23, 0.03), "DRG_029": Vector2(0.27, 0.02), "DRG_030": Vector2(0.29, 0.02),
}


## Đo lại từ lưới: trong các đỉnh hàm dưới giữ chắc, lấy mép trên ở một phần năm phía trước.
static func measure(skeleton: Skeleton3D, body: MeshInstance3D) -> Vector2:
	var jaw: int = skeleton.find_bone("jaw")
	var hinge: Vector3 = skeleton.get_bone_global_rest(jaw).origin
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each: int = bones.size() / points.size()
	var held: PackedVector3Array = []
	var front: float = -INF
	for i: int in points.size():
		for k: int in each:
			if weights[i * each + k] > 0.9 and body.skin.get_bind_bone(bones[i * each + k]) == jaw:
				held.append(points[i])
				front = maxf(front, points[i].z)
	var long: float = front - hinge.z
	var top: float = -INF
	for point: Vector3 in held:
		if point.z > front - long * 0.2 and absf(point.x) < long * 0.4:
			top = maxf(top, point.y)
	return Vector2(long, hinge.y - top)
