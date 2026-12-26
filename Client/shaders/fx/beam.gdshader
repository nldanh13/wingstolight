shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Luồng năng lượng trao cho đồng đội, dọc theo UV.x: một đốm sáng bay từ miệng tới đích, đuôi thuôn uốn nhẹ, giọt nhỏ rơi rớt theo sau.
varying float reach;

void vertex() {
	reach = 2.0 * length(MODEL_MATRIX[0].xyz) / length(MODEL_MATRIX[1].xyz);
}

float sway(float x) {
	return sin(x * 1.5 - t * 7.0 + seed * 6.0) * 0.26 * smoothstep(0.0, 1.2, x) * smoothstep(0.0, 1.2, reach - x);
}

void fragment() {
	vec2 p = vec2(UV.x * reach, 1.0 - UV.y * 2.0);
	float go = smoothstep(0.0, 0.42, t);
	float head = go * (reach - 0.4);
	float back = smoothstep(0.16, 0.6, t) * (reach - 0.4);
	float part = clamp((p.x - back) / max(head - back, 0.01), 0.0, 1.0);
	float grown = smoothstep(0.0, 0.08, t) * smoothstep(0.66, 0.46, t);
	float bend = edge(p.x * 2.0 + floor(t * 8.0)) * 0.12 * rough;
	float tail = p.x > back && p.x < head ? 0.34 * part * grown - abs(p.y - sway(p.x) - bend) : -1.0;
	float deep = max(tail, 0.44 * grown - length(p - vec2(head, sway(head))));
	for (float own = 0.0; own < 9.0; own++) {
		float luck = hash(vec2(own, floor(seed * 40.0)));
		// Giọt hiện khi đốm sáng vừa bay qua rồi toả ra, nhỏ dần.
		float at = (own + 0.3 + luck * 0.6) / 9.0;
		float age = (go - at) * 1.6 + smoothstep(0.42, 0.9, t);
		vec2 spot = vec2(at * (reach - 0.4), sway(at * reach) + (luck - 0.5) * (0.5 + 1.1 * age));
		deep = max(deep, age > 0.0 ? 0.17 * mix(0.6, 1.0, luck) * smoothstep(1.0, 0.1, age) - length(p - spot) : -1.0);
	}
	deep *= 3.2;
	float body = cut(deep, 0.0) * color.a;
	ALBEDO = matte(deep * 0.75 + 0.15, deep) * body;
	ALPHA = body;
}
