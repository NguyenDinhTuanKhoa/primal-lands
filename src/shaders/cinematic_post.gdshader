shader_type canvas_item;

// Lớp Ống Kính & Hậu Kỳ Điện Ảnh NHƯ THẬT (đặt ở CanvasLayer layer=5, DƯỚI HUD layer=10):
// 1. Bloom ngưỡng cao mềm (chỉ bắt sáng lửa trại, đuốc, đèn lồng, tia lửa súng & lấp lánh nước)
// 2. Tia nắng xiên lọc qua tán rừng (Slanted Canopy God-Rays) theo giờ mặt trời
// 3. Đường cong phim điện ảnh AgX/ACES mềm chống cháy trắng (<1% pixel 255) & split-toning ấm-lạnh
// 4. Vignette ống kính dịu (~11%) & hạt phim vi mô trong vùng tối (~1.2%)

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform vec2 sun_dir = vec2(-0.68, -0.46);
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform float godray_intensity : hint_range(0.0, 1.0) = 0.35;
uniform float night_strength : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float bloom_strength : hint_range(0.0, 1.0) = 0.36;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.14;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Đường cong nén vùng sáng mềm (AgX/ACES-inspired filmic shoulder) giữ màu giàu và không cháy trắng 255
vec3 filmic_soft(vec3 x) {
	// Giữ vùng trung tính gần tuyến tính để pixel-art trung thực, chỉ nén mượt phần > 0.78
	vec3 a = max(x, vec3(0.0));
	vec3 shoulder = a / (a + vec3(0.18)) * 1.15;
	return mix(a, shoulder, smoothstep(0.62, 1.15, a));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 col = texture(screen_tex, uv).rgb;

	// 1) High-threshold soft wide Bloom (8 hướng hoa thị mượt, chỉ bắt điểm thật sự sáng > 0.80)
	float thresh = mix(0.84, 0.68, night_strength);
	vec3 bloom = vec3(0.0);
	float r1 = 3.5;
	float r2 = 8.0;
	vec2 dirs[8] = vec2[8](
		vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
		vec2(0.707, 0.707), vec2(-0.707, 0.707), vec2(0.707, -0.707), vec2(-0.707, -0.707)
	);
	for (int i = 0; i < 8; i++) {
		vec3 s1 = texture(screen_tex, uv + dirs[i] * px * r1).rgb;
		vec3 s2 = texture(screen_tex, uv + dirs[i] * px * r2).rgb;
		float l1 = dot(s1, vec3(0.2126, 0.7152, 0.0722));
		float l2 = dot(s2, vec3(0.2126, 0.7152, 0.0722));
		bloom += s1 * smoothstep(thresh, thresh + 0.25, l1) * 0.65;
		bloom += s2 * smoothstep(thresh, thresh + 0.28, l2) * 0.35;
	}
	bloom /= 8.0;
	// Đêm cho quầng lửa/đèn ấm lan rộng hơn một chút
	float b_mul = bloom_strength * mix(0.85, 1.35, night_strength);
	col += bloom * b_mul;

	// 2) Tia nắng xiên lọc qua tán rừng (Slanted Canopy God-Rays)
	if (godray_intensity > 0.01) {
		vec2 ray_axis = normalize(vec2(-sun_dir.y, sun_dir.x) + vec2(0.0001));
		float proj = dot(uv - vec2(0.5), ray_axis);
		float along = dot(uv - vec2(0.5), normalize(sun_dir + vec2(0.0001)));
		float shafts = sin(proj * 15.0 + TIME * 0.14) * 0.5 + 0.5;
		shafts *= sin(proj * 27.0 - TIME * 0.09 + 1.4) * 0.5 + 0.5;
		shafts = pow(shafts, 1.65);
		float corner_falloff = smoothstep(-0.55, 0.55, along) * smoothstep(1.18, 0.12, length(uv - vec2(0.5)));
		vec3 ray_col = mix(vec3(1.0, 0.94, 0.80), vec3(1.0, 0.84, 0.56), sun_warmth);
		col += ray_col * shafts * corner_falloff * godray_intensity * 0.24 * (1.0 - wetness * 0.85);
	}

	// 3) Split-toning điện ảnh (vùng sáng ửng nắng mật ong nhẹ, vùng tối nâng nhẹ xanh lam thoáng)
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	vec3 shadow_grade = mix(vec3(0.97, 1.00, 1.04), vec3(0.95, 1.00, 1.08), night_strength);
	vec3 high_grade = mix(vec3(1.04, 1.01, 0.95), vec3(1.07, 1.01, 0.91), sun_warmth);
	col *= mix(shadow_grade, high_grade, smoothstep(0.16, 0.76, luma));

	// Nâng nhẹ sàn tối ban đêm để giữ chi tiết hình khối (không bệt đen chết) & nén mượt vùng sáng
	col += vec3(0.010, 0.014, 0.022) * night_strength;
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.07);
	col = filmic_soft(col);

	// 4) Vignette ống kính dịu ở 4 góc
	vec2 centered = (uv - vec2(0.5)) * vec2(1.18, 1.0);
	float dist2 = dot(centered, centered);
	float vig = smoothstep(0.32, 0.94, dist2);
	float vig_amt = vignette_strength * mix(0.85, 1.15, night_strength);
	col *= 1.0 - vig * vig_amt;

	// 5) Hạt phim vi mô trong vùng tối (khử cảm giác đồ họa phẳng, không làm nhiễu vùng sáng)
	float grain = (hash12(FRAGCOORD.xy + vec2(fract(TIME * 23.0) * 100.0)) - 0.5) * 0.016;
	col += vec3(grain) * (1.0 - smoothstep(0.10, 0.55, luma));

	COLOR = vec4(clamp(col, vec3(0.0), vec3(0.985)), 1.0);
}
