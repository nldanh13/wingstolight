shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Vùng cảnh báo: vành ngoài là các mũi chĩa vào trong, xoay chậm; mảng giữa lấp đầy dần, đầy là ra chiêu.
void fragment() {
	const float TEETH = 12.0;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float shown = ease_out(min(t * 8.0, 1.0));
	float a = abs(fract(atan(p.y, p.x) / 6.28318 * TEETH + t * 0.8) - 0.5) * 2.0;
	// Vành liền ở ngoài, răng cưa ở mép trong; càng gần lúc ra chiêu răng càng dài.
	float tooth = mix(0.05, 0.17, t) * (1.0 - a);
	float rim = min(0.95 * shown - r, r - (0.88 * shown - tooth)) * 9.0;
	float fill = (0.8 * t - r) * 9.0;
	float near = cut(rim, 0.0);
	float in_ = cut(fill, 0.0) * mix(0.28, 0.5, t) * (1.0 - near);
	// Mép mảng đang lan sáng lên để mắt đọc được còn bao lâu.
	float lip = cut(fill, 0.0) * (1.0 - cut(fill, 0.35)) * (1.0 - near);
	vec3 paint = matte(rim * 0.5 + 0.12, rim) * near + color.rgb * in_;
	paint = mix(paint, core.rgb, lip * 0.8);
	ALBEDO = paint * color.a;
	ALPHA = max(near + in_, lip * 0.8) * color.a;
}
