shader_type canvas_item;

// Shader mặt đất NHƯ THẬT:
// - 3 tầng chi tiết không gian thế giới (Macro / Meso / Micro) phá hoàn toàn vết lặp gạch
// - Giả lập pháp tuyến nổi (2D bump relief) bắt nắng ấm một phía & dịu mát phía khuất
// - Bóng mây trôi mềm theo hướng gió có viền nắng ấm
// - Đất ướt sẫm màu & vũng nước đọng phản chiếu bầu trời + vòng gợn mưa khi trời mưa

uniform vec2 sun_dir = vec2(-0.68, -0.46);
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform vec2 wind_vec = vec2(0.86, 0.34);
uniform vec3 sky_reflect_color = vec3(0.55, 0.74, 0.90);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.62 * vnoise(p);
	v += 0.38 * vnoise(p * 2.07 + vec2(11.3, 7.1));
	return v;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	if (base.a < 0.01) {
		discard;
	}

	// 1) Tầng Macro (~460px): biến thiên sắc độ sinh thái & độ ẩm vùng đất
	float macro = fbm2(world_pos * 0.0022);
	// 2) Tầng Meso (~76px): vệt rêu ẩm, mảng lá khô, đất gợn nhẹ
	float meso = fbm2(world_pos * 0.013 + vec2(4.2, -3.1));
	// 3) Tầng Micro (~5px): pháp tuyến nổi vi mô (pixel-art friendly, không làm vỡ hạt)
	vec2 mp = world_pos * 0.14;
	float h0 = vnoise(mp);
	float hx = vnoise(mp + vec2(0.45, 0.0));
	float hy = vnoise(mp + vec2(0.0, 0.45));
	vec2 grad = vec2(hx - h0, hy - h0);
	float bump = clamp(dot(normalize(sun_dir + vec2(0.0001)), -grad) * 2.6, -0.10, 0.11);

	vec3 col = base.rgb;
	bool is_grass = (base.g > base.r * 1.06);

	if (is_grass) {
		// Khử nhẹ độ bão hoà xanh gắt -> sắc đồng cỏ nắng chiều tự nhiên (sage/olive-emerald ấm)
		float gluma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(gluma), col, 0.74);
		col *= vec3(1.30, 1.24, 1.12);
		vec3 warm_grass = vec3(1.10, 1.04, 0.86);
		vec3 cool_grass = vec3(0.88, 0.97, 0.93);
		col *= mix(cool_grass, warm_grass, smoothstep(0.24, 0.78, macro));
		col *= 0.94 + meso * 0.12;
		// Nổi khối micro-blade theo hướng mặt trời
		col += vec3(0.095, 0.082, 0.025) * max(bump, 0.0) * (0.45 + 0.55 * sun_warmth);
		col -= vec3(0.025, 0.012, 0.0) * max(-bump, 0.0);
	} else {
		// Nền đất/cát ấm thoáng sáng tự nhiên
		col *= vec3(1.12, 1.10, 1.06);
		vec3 dry_sand = vec3(1.06, 1.02, 0.94);
		vec3 damp_soil = vec3(0.90, 0.88, 0.85);
		col *= mix(damp_soil, dry_sand, smoothstep(0.28, 0.74, macro));
		col *= 0.94 + meso * 0.12;
		col += vec3(0.10, 0.08, 0.04) * max(bump, 0.0) * (0.5 + 0.5 * sun_warmth);
		col -= vec3(0.035, 0.03, 0.022) * max(-bump, 0.0);
	}

	// 4) Bóng mây trôi mềm theo luồng gió thống nhất + viền nắng ấm ở rìa bóng mây
	vec2 cloud_uv = world_pos * 0.00145 + wind_vec * (TIME * 0.012);
	float cloud = fbm2(cloud_uv);
	float cloud_shade = smoothstep(0.58, 0.82, cloud);
	float sun_edge = smoothstep(0.46, 0.58, cloud) * (1.0 - cloud_shade);
	col *= mix(vec3(1.0), vec3(0.87, 0.91, 0.97), cloud_shade * 0.34 * (1.0 - wetness * 0.6));
	col += vec3(0.055, 0.040, 0.012) * sun_edge * sun_warmth * (1.0 - wetness);

	// 5) Phản ứng đất ướt & vũng nước đọng phản chiếu bầu trời khi mưa
	if (wetness > 0.01) {
		float dark_mul = mix(1.0, is_grass ? 0.80 : 0.72, wetness);
		col *= dark_mul;
		// Vũng nước đọng rải rác tự nhiên ở hố trũng (~15% diện tích), không phủ lưới đều
		float basin = (1.0 - macro) * 0.65 + (1.0 - meso) * 0.35;
		float puddle = smoothstep(0.73, 0.85, basin) * wetness;
		if (puddle > 0.01) {
			vec2 rc = floor(world_pos * 0.025);
			vec2 rf = fract(world_pos * 0.025) - 0.5;
			vec2 jitter = vec2(hash21(rc), hash21(rc + vec2(17.3, 9.1))) * 0.5 - 0.25;
			float t_cycle = TIME * 1.15 + hash21(rc) * 6.2831;
			float r_phase = fract(t_cycle);
			float active = step(0.65, hash21(rc + vec2(floor(t_cycle), 3.7)));
			float r_dist = length(rf - jitter);
			float ring = smoothstep(0.045, 0.0, abs(r_dist - r_phase * 0.36)) * (1.0 - r_phase) * active;
			vec3 refl = sky_reflect_color * (0.72 + 0.28 * vnoise(world_pos * 0.02 + TIME * 0.2));
			col = mix(col * 0.82, refl + vec3(0.18, 0.22, 0.26) * ring, puddle * 0.36);
		}
	}

	COLOR = vec4(col, base.a);
}
