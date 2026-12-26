shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Dây leo vươn lên quấn quanh, lá bung hai bên. Gốc to, ngọn nhọn, lá có gân.
float bow(float side, float h) {
	return side * 0.26 + sin(h * 7.0 + side * 2.0 + seed * 6.0) * 0.11 + side * h * 0.22;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float h = 1.0 - UV.y;
	float deep = -1.0;
	float tone = 0.0;
	for (float own = 0.0; own < 4.0; own++) {
		float side = own - 1.5;
		float grow = ease_out(clamp((t - abs(side) * 0.04) * 3.6, 0.0, 1.0)) * smoothstep(1.0, 0.75, t);
		float tall = mix(0.62, 0.85, hash(vec2(side, floor(seed * 40.0)))) * grow;
		float off = p.x - bow(side, h);
		float stem = h < tall ? (0.095 * (1.0 - h / max(tall, 0.01)) + 0.012 - abs(off)) * 7.0 : -1.0;
		tone = stem > deep ? (off < 0.0 ? 0.5 : 0.22) : tone;
		deep = max(deep, stem);
		for (float k = 1.0; k < 4.0; k++) {
			float at = k * 0.2 + 0.04 * side;
			float open = clamp((tall - at) * 5.0, 0.0, 1.0);
			float hand = mod(k + own, 2.0) * 2.0 - 1.0;
			vec2 q = vec2((p.x - bow(side, at)) * hand, (h - at) * 1.6);
			q = vec2(q.x * 0.85 + q.y * 0.5, q.y * 0.85 - q.x * 0.5) / max(open, 0.05);
			float along = (q.x - 0.15) / 0.15;
			float leaf = open > 0.02 ? (0.085 * (1.0 - along * along) - abs(q.y)) * 7.0 * open : -1.0;
			tone = leaf > deep ? (abs(q.y) < 0.012 ? 0.05 : q.y > 0.0 ? 0.55 : 0.24) : tone;
			deep = max(deep, leaf);
		}
	}
	float body = cut(deep, 0.0) * smoothstep(1.0, 0.85, t) * color.a;
	ALBEDO = matte(tone, deep) * body;
	ALPHA = body;
}
