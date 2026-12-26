shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
#include "fx_common.gdshaderinc"
#include "fx_matte.gdshaderinc"
// Cú nổ, tâm ở (36%, 62%) của tấm: bung hết trong chớp mắt rồi tan từ tâm ra, để thấy lại mục tiêu sớm.
// Mỗi nguyên tố một dáng: đất, băng, mộc văng mảnh rời; sét, ánh sáng là chùm tia; nước, bóng tối là vương miện; gió là lưỡi cong; lửa là giọt nhọn.
uniform sampler2D grain : filter_linear, repeat_enable;
uniform int form = 0;

// Sét nổ thành chùm tia nhọn, không thành tảng: nhìn xuyên giữa các tia thấy được mục tiêu.
// Ánh sáng cũng là tia, nhưng thẳng, dày và xen kẽ dài ngắn đều đặn như mặt trời.
float sparks(vec2 p, float out_) {
	bool sun = form == 7;
	float RAYS = sun ? 14.0 : 11.0;
	float turn = (atan(p.y, p.x) / 6.28318 + 0.5) * RAYS;
	float own = floor(turn);
	float luck = hash(vec2(own, floor(seed * 40.0)));
	float far = length(p);
	// Mỗi tia gãy khúc một kiểu.
	float side = fract(turn) - 0.5 + (sun ? 0.0 : zigzag(far * 5.0 + luck * 7.0) * 0.1);
	float long = (sun ? mix(0.42, 0.76, mod(own, 2.0)) * mix(0.85, 1.0, luck) : mix(0.3, 0.78, luck)) * out_;
	float from = smoothstep(0.1, 0.75, t) * long;
	float wide = mix(0.075, 0.0, clamp(far / max(long, 0.01), 0.0, 1.0)) * smoothstep(0.85, 0.3, t);
	float ray = min(wide - abs(side) * far * 6.28318 / RAYS, (far - from) * 0.6);
	float heart = 0.15 * out_ * smoothstep(0.4, 0.1, t) - far;
	return max(ray * 9.0, heart * 5.0);
}

// Nước và mực tối bắn thành vương miện: các tia thuôn, đầu tia là giọt tròn rồi rời ra, rơi cong xuống.
float splash(vec2 p, float out_) {
	const float JETS = 11.0;
	float deep = -1.0;
	for (float own = 0.0; own < JETS; own++) {
		float luck = hash(vec2(own, floor(seed * 40.0)));
		// Quạt từ sát đất bên này sang sát đất bên kia.
		float turn = mix(-0.2, 3.3, (own + 0.25 + luck * 0.5) / JETS);
		float long = mix(0.38, 0.74, fract(luck * 7.3)) * out_;
		vec2 way = vec2(cos(turn), sin(turn));
		vec2 fall = vec2(0.0, -0.45 * t * t);
		vec2 tip = way * long + fall;
		vec2 root = way * long * smoothstep(0.08, 0.6, t) * 0.9 + fall * 0.8;
		vec2 stem = tip - root;
		float along = clamp(dot(p - root, stem) / max(dot(stem, stem), 0.0001), 0.0, 1.0);
		float size = mix(0.04, 0.07, luck) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.45, t);
		float jet = mix(2.0, 0.55, sqrt(along)) * size * smoothstep(0.7, 0.2, t) - length(p - root - stem * along);
		float drop = size - length(p - tip);
		// Các tia dính chân vào nhau thành một màng nước.
		float here = max(jet, drop);
		float over = clamp(0.5 + (here - deep) / 0.1, 0.0, 1.0);
		deep = mix(deep, here, over) + 0.05 * over * (1.0 - over);
	}
	return max(deep, 0.2 * out_ * smoothstep(0.35, 0.08, t) - length(p)) * 9.0;
}

// Gió bung thành các lưỡi cong xoáy ra ngoài.
float gusts(vec2 p, float out_) {
	const float BLADES = 5.0;
	float far = length(p);
	float outer = 0.82 * out_;
	float inner = outer * mix(0.15, 0.8, smoothstep(0.05, 0.8, t));
	float along = clamp((far - inner) / max(outer - inner, 0.01), 0.0, 1.0);
	float arm = fract(atan(p.y, p.x) / 6.28318 * BLADES + far * 2.1 - t * 1.6 + seed) - 0.5;
	float wide = 0.105 * pow(along * (1.0 - along) * 4.0, 0.7) * smoothstep(0.95, 0.35, t);
	return (wide - abs(arm) / BLADES * 6.28318 * far * 0.6) * 9.0;
}

// Đất, băng, mộc vỡ thành mảnh rời văng khỏi chỗ trúng. Đất là cục nhiều cạnh vừa xoay vừa rơi, băng là dằm dài chĩa ra ngoài, mộc là lá chao.
// Trả về độ sâu và độ cao trong mảnh.
vec2 debris(vec2 p, float out_) {
	bool ice = form == 5;
	vec2 best = vec2(-1.0, 0.0);
	for (float own = 0.0; own < 14.0; own++) {
		float luck = hash(vec2(own, floor(seed * 40.0)));
		float other = fract(luck * 7.3);
		float turn = mix(-0.15, 3.3, (own + luck) / 14.0);
		vec2 way = vec2(cos(turn), sin(turn));
		vec2 at = way * mix(0.24, 0.76, other) * out_;
		at.y = max(at.y - (ice ? 0.2 : form == 1 ? 0.3 : 0.75) * t * t, -0.2);
		float size = mix(0.15, 0.06, other) * mix(0.8, 1.25, luck) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.35 + 0.3 * luck, t);
		vec2 q = p - at;
		float here;
		float lit = (p.y - at.y - (p.x - at.x) * 0.5) / max(size, 0.03);
		if (form == 1) {
			// Lá chao: hình thoi cong hai mép, gân giữa sẫm.
			float spin = turn + (luck - 0.5) * 7.0 * t;
			q = vec2(dot(q, vec2(cos(spin), sin(spin))), dot(q, vec2(-sin(spin), cos(spin))));
			float half_ = size * 1.5;
			here = size * 0.62 * (1.0 - q.x * q.x / max(half_ * half_, 0.0001)) - abs(q.y);
			lit = abs(q.y) < 0.012 ? -2.0 : q.y > 0.0 ? 1.4 : 0.2;
		} else if (ice) {
			q = vec2(dot(q, way), dot(q, vec2(-way.y, way.x)));
			here = size * 0.75 - abs(q.x) * (q.x > 0.0 ? 0.3 : 0.55) - abs(q.y) * 1.25;
			lit = sign(q.y) * 1.2;
		} else {
			float sides = 5.0 + floor(other * 2.0);
			float a = (atan(q.y, q.x) + (luck - 0.5) * 9.0 * t) * sides / 6.28318 + luck * 4.0;
			here = size - length(q * vec2(0.85, 1.1)) * cos((fract(a) - 0.5) * 6.28318 / sides);
		}
		best = here * 7.0 > best.x ? vec2(here * 7.0, lit) : best;
	}
	return best;
}

// Lửa: các giọt nhọn dính nhau, rồi bị khoét rỗng từ tâm. Trả về độ sâu và độ cao trong giọt.
vec2 flames(vec2 p, float out_) {
	float fine = texture(grain, p * 0.5 + seed - vec2(t * 0.25, t * 0.3)).r;
	float deep = -1.0;
	float height = 0.0;
	for (int i = 0; i < 13; i++) {
		float own = float(i);
		float luck = hash(vec2(own, floor(seed * 40.0)));
		float turn = own * 2.399 + seed * 6.0;
		float far = i == 0 ? 0.0 : mix(0.2, 0.62, luck);
		vec2 at = vec2(cos(turn) + 0.45, sin(turn) + 0.2) * far * out_ + vec2(0.1, 0.12) * t;
		// Không văng xuống dưới mặt đất.
		at.y = max(at.y, -0.16);
		float size = mix(0.3, 0.13, far / 0.62) * mix(0.85, 1.2, fract(luck * 7.3)) * smoothstep(0.0, 0.12, t);
		// Cục xa tâm teo trước.
		size *= smoothstep(0.95, 0.2 + 0.3 * luck, t);
		vec2 q = p - at;
		// Kéo ngọn ra phía ngoài: cục tròn thành giọt lửa.
		vec2 away = vec2(cos(turn), sin(turn));
		q = vec2(dot(q, away), dot(q, vec2(-away.y, away.x)));
		q = q.x > 0.0 ? vec2(q.x * 0.62, q.y * (1.0 + 1.1 * q.x / max(size, 0.03))) : q;
		float here = (size - length(q)) * 3.2;
		height = here > deep ? (p.y - at.y - (p.x - at.x) * 0.5) / max(size, 0.03) : height;
		deep = max(deep, here);
	}
	deep += (fine - 0.5) * 0.55;
	// Khoét rỗng từ tâm: thấy lại mục tiêu trước khi mảnh cuối tan.
	float hole = smoothstep(0.22, 0.8, t) * 0.75;
	deep = min(deep, (length(p - vec2(0.08, 0.02)) - hole + (fine - 0.5) * 0.25) * 3.0 + step(hole, 0.001));
	return vec2(deep, height);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.36, 0.62 - UV.y) * 2.0;
	float out_ = ease_out(min(t * 2.2, 1.0));
	// x: ở trong mép bao nhiêu; y: mặt sáng hay mặt tối.
	vec2 piece;
	if (form == 0) {
		// Lửa còn nóng thì còn vàng, không sẫm lại thành cục than.
		piece = flames(p, out_) + vec2(0.0, 1.5);
	} else if (form == 3 || form == 7) {
		piece = vec2(sparks(p, out_), form == 7 ? 1.2 : 0.0);
	} else if (form == 6) {
		piece = vec2(gusts(p, out_), 0.8);
	} else if (form == 4 || form == 8) {
		// Nước trong: sáng hơn mực một bậc.
		piece = vec2(splash(p, out_), form == 4 ? 1.6 : 0.0);
	} else {
		piece = debris(p, out_);
	}
	float deep = piece.x;
	float body = cut(deep, 0.0) * color.a;
	// Sáng trắng lúc đầu rồi nguội thành màu nguyên tố, mặt trên sáng hơn mặt dưới.
	float tone = deep * 0.8 + piece.y * 0.16 + mix(0.36, 0.0, smoothstep(0.02, 0.35, t));
	ALBEDO = matte(tone, deep) * body;
	ALPHA = body;
}
