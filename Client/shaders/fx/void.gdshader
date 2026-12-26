shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Hố tối hút vào: ba lưỡi cong thuôn hai đầu cuộn quanh mục tiêu, đốm mực bị kéo dần vào tâm; ở giữa chỉ tối nhẹ.
void fragment() {
	const float ARMS = 3.0;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x) / 6.28318;
	float grown = live(0.18, 0.5);
	// Cả vòng xoáy co lại khi tan.
	float inner = 0.4 * mix(0.5, 1.0, grown);
	float outer = 0.95 * mix(0.55, 1.0, grown);
	float along = clamp((r - inner) / (outer - inner), 0.0, 1.0);
	float arm = fract(turn * ARMS - r * 1.5 - t * 3.0 + seed) - 0.5;
	float deep = 0.1 * grown * pow(along * (1.0 - along) * 4.0, 0.7) - abs(arm) / ARMS * 6.28318 * r * 0.62;
	for (float own = 0.0; own < 7.0; own++) {
		float luck = hash(vec2(own, floor(seed * 40.0)));
		float life = fract(t * 1.6 + luck);
		float at = (own + luck) * 0.9 + life * 2.6;
		vec2 spot = vec2(cos(at), sin(at)) * mix(0.92, 0.3, life);
		deep = max(deep, 0.055 * grown * sin(life * 3.14159) * mix(0.6, 1.0, luck) - length(p - spot));
	}
	deep *= 9.0;
	float ink = cut(deep, 0.0);
	float hole = cut(outer * 0.8 - r, 0.0) * 0.16 * grown;
	float body = max(ink, hole) * color.a;
	ALBEDO = mix(color.rgb * 0.5, matte(deep * 0.9 + 0.1, deep), ink) * body;
	ALPHA = body;
}
