shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Tia sét giáng từ trên xuống: thân gãy khúc cạnh gọn, một nhánh, vành sáng dẹt ở chân.
const float FOOT = 0.11;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float h = 1.0 - UV.y;
	float beat = floor(t * 9.0) + seed * 30.0;
	float path = (noise(vec2(h * 5.0, beat)) - 0.5) * 0.9 * h + zigzag(h * 3.5 + beat) * 0.09;
	float fall = smoothstep(1.0, 0.4, t);
	float deep = ((0.05 + 0.07 * h) * fall - abs(p.x - path)) * 5.0;
	float split = 0.62;
	float side = path + (split - h) * 0.9 * sign(hash(vec2(beat, 3.0)) - 0.5) + zigzag(h * 6.0 + beat) * 0.06;
	deep = max(deep, h < split && h > 0.2 ? (0.13 * (h - 0.2) * fall - abs(p.x - side)) * 5.0 : -1.0);
	// Chân tia chạm đất ở tâm vành, vành là hình bầu dục trọn vẹn nằm trên đất.
	float r = length(vec2(p.x, (h - FOOT) / FOOT));
	deep = h < FOOT ? -1.0 : deep;
	deep = max(deep, (0.09 * fall - abs(r - 0.62 * ease_out(t))) * 4.0);
	float halo = max(0.0, 1.0 - r) * fall * 0.5;
	float body = cut(deep, 0.0) * smoothstep(1.0, 0.9, h) * color.a;
	ALBEDO = matte(deep * 3.0 + 0.2, deep) * body + color.rgb * halo * (1.0 - body);
	ALPHA = body;
}
