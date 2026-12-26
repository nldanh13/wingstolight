shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Lửa bén trên đất: bốn lưỡi lửa liếm lên, ngọn lượn theo gió, chân tròn. Lúc tàn thì chân nhấc lên rồi teo mất.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float h = 1.0 - UV.y;
	float deep = -1.0;
	float hot = 0.0;
	for (float own = 0.0; own < 4.0; own++) {
		float luck = hash(vec2(own, floor(seed * 40.0)));
		float side = (own - 1.5) * 0.34 + (luck - 0.5) * 0.16;
		float grow = ease_out(clamp((t - luck * 0.08) * 6.0, 0.0, 1.0)) * smoothstep(1.0, 0.45, t);
		float flick = 1.0 + 0.13 * sin(t * 34.0 + own * 2.3 + seed * 9.0);
		float tall = mix(0.85, 0.42, clamp(abs(side) * 1.4, 0.0, 1.0)) * mix(0.8, 1.15, luck) * grow * flick;
		float foot = 0.28 * smoothstep(0.55, 1.0, t);
		float up = clamp((h - foot) / max(tall, 0.01), 0.0, 1.0);
		float sway = side + sin(up * 5.0 - t * 22.0 + own * 1.7) * 0.11 * up;
		// Bụng phình ở một phần tư dưới, ngọn nhọn.
		float wide = 0.3 * grow * sqrt(up * 5.0 + 0.02) * pow(1.0 - up, 1.3);
		float here = (wide - abs(p.x - sway)) * 4.0 * step(foot, h);
		hot = here > deep ? 1.0 - up : hot;
		deep = max(deep, here);
	}
	float body = cut(deep, 0.0) * color.a;
	ALBEDO = matte(deep * 0.75 + hot * 0.3 - 0.05, deep) * body;
	ALPHA = body;
}
