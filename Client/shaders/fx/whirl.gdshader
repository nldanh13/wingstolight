shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Cột gió xoáy: các dải cong thuôn chạy vòng quanh một cái phễu trên rộng dưới hẹp, dải phía trước đậm, dải phía sau mờ.
// Dải nghiêng đúng nửa khoảng cách hai dải, nên nối nhau thành một đường xoắn.
const float SLANT = 0.031;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float h = 1.0 - UV.y;
	float grown = live(0.18, 0.55);
	float front = -1.0;
	float back = -1.0;
	for (float own = 0.0; own < 7.0; own++) {
		float at = 0.1 + own * 0.125;
		float wide = mix(0.16, 0.74, at * at + at * 0.2) * mix(0.6, 1.0, grown);
		float x = (p.x - sin(at * 5.0 - t * 9.0 + seed * 6.0) * 0.12 * at) / wide;
		float round_ = sqrt(max(0.0, 1.0 - x * x));
		// Nửa vòng trước chạy sang phải, nửa sau chạy về.
		float run = fract(t * 2.6 + own * 0.37 + seed) * 3.0 - 1.5;
		float thick = 0.036 * grown * mix(0.7, 1.4, at);
		float ahead = thick * pow(max(0.0, 1.0 - abs(x - run) / 1.7), 0.7) * step(abs(x), 0.995);
		float behind = thick * 0.7 * pow(max(0.0, 1.0 - abs(x + run) / 1.7), 0.7) * step(abs(x), 0.995);
		front = max(front, (ahead - abs(h - at + round_ * wide * 0.2 - x * SLANT)) * 14.0);
		back = max(back, (behind - abs(h - at - round_ * wide * 0.2 + x * SLANT)) * 14.0);
	}
	float near = cut(front, 0.0);
	float far = cut(back, 0.0) * 0.5 * (1.0 - near);
	float body = (near + far) * color.a;
	ALBEDO = (matte(front * 1.1 + 0.25, front) * near + color.rgb * far) * color.a;
	ALPHA = body;
}
