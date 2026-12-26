shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Tiếng gầm: ba lớp sóng âm lan từ miệng (UV.x = 0). Mỗi lớp là một vành cong tâm ở miệng, nhọn hai đầu, có vành vọng mảnh hơn theo sau.
varying float reach;

void vertex() {
	// Bề dài tấm tính theo nửa bề cao, để vành là cung tròn thật dù tấm dài hay ngắn.
	reach = 2.0 * length(MODEL_MATRIX[0].xyz) / length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	vec2 p = vec2(UV.x * reach, 1.0 - UV.y * 2.0);
	float far = length(p);
	float angle = atan(p.y, max(p.x, 0.0001));
	// Mép rung theo giọng gầm: sóng mượt với nước và gió, gãy khúc với sét và băng.
	float shake = mix(sin(angle * 13.0 + t * 26.0), zigzag(angle * 3.2 + t * 4.0), rough) * 0.018 * smoothstep(0.2, 1.2, far);
	float deep = -1.0;
	float tone = 0.0;
	for (int i = 0; i < 6; i++) {
		bool echo = i % 2 == 1;
		float at = clamp((t - float(i / 2) * 0.16) * 1.5, 0.0, 1.0);
		float out_ = mix(at, ease_out(at), 0.35);
		float ring = mix(0.12, reach * 0.93, out_) - (echo ? 0.07 + 0.13 * at : 0.0);
		float spread = asin(min(0.92 / max(ring, 0.01), 0.68)) * (echo ? 0.7 : 1.0);
		float side = angle / spread;
		float wide = (echo ? 0.024 : 0.062) * (1.0 - side * side) * smoothstep(0.0, 0.1, at) * smoothstep(0.94, 0.55, at);
		float off = far - ring + shake;
		float here = (wide - abs(off)) * 8.0;
		if (wide > 0.008 && here > deep) {
			deep = here;
			// Mép trước sáng, lưng sẫm.
			tone = off / max(wide, 0.01) * 0.35 + 0.45;
		}
	}
	float body = cut(deep, 0.0) * 0.95 * color.a;
	ALBEDO = matte(tone, deep) * body;
	ALPHA = body;
}
