shader_type canvas_item;

// Shader mặt nước NHƯ THẬT:
// - 3 tầng sóng đồng bộ luồng gió (sóng lớn, sóng vừa, gợn nhỏ) không lộ lưới 64x64
// - Phản chiếu bầu trời & mây biến thiên theo giờ (Fresnel giả lập)
// - Vân nắng khúc xạ dưới đáy (Underwater Caustics)
// - Ánh nắng lấp lánh (Sun Specular Glints) theo hướng mặt trời

uniform vec2 wind_vec = vec2(0.86, 0.34);
uniform vec2 sun_dir = vec2(-0.68, -0.46);
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform vec3 sky_reflect_color = vec3(0.54, 0.78, 0.94);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

void fragment() {
	// 3 tầng sóng di chuyển theo hướng gió
	vec2 flow1 = wind_vec * (TIME * 0.42);
	vec2 flow2 = vec2(-wind_vec.y, wind_vec.x) * (TIME * 0.26) + wind_vec * (TIME * 0.18);

	float w_large = vnoise(world_pos * 0.014 + flow1 * 0.35);
	float w_med = vnoise(world_pos * 0.042 - flow2 * 0.65);
	float w_fine = vnoise(world_pos * 0.115 + flow1 * 1.15);

	// Pháp tuyến sóng 2D để tính phản chiếu bầu trời & lấp lánh mặt trời
	float w_dx = vnoise((world_pos + vec2(4.0, 0.0)) * 0.042 - flow2 * 0.65) - w_med;
	float w_dy = vnoise((world_pos + vec2(0.0, 4.0)) * 0.042 - flow2 * 0.65) - w_med;
	vec2 wave_n = normalize(vec2(w_dx, w_dy) + vec2(0.0001));

	// Biến dạng nhẹ UV trên nền water.png đã liền mạch
	vec2 uv_off = vec2(w_med - 0.5, w_fine - 0.5) * 0.014;
	vec4 base = texture(TEXTURE, UV + uv_off) * COLOR;

	// Độ sâu sắc độ hữu cơ (xanh biển trong -> xanh ngọc bích tự nhiên, không bạc xám)
	vec3 deep_tint = vec3(0.09, 0.34, 0.52);
	vec3 shallow_tint = vec3(0.16, 0.54, 0.68);
	vec3 col = mix(base.rgb * 0.58 + deep_tint * 0.54, shallow_tint, smoothstep(0.28, 0.78, w_large) * 0.55);

	// Vân nắng khúc xạ dưới đáy (caustics) mảnh, tinh tế
	float caust_a = abs(vnoise(world_pos * 0.065 + flow1 * 0.55) - 0.5);
	float caust_b = abs(vnoise(world_pos * 0.082 - flow2 * 0.48) - 0.5);
	float caustics = smoothstep(0.11, 0.0, caust_a + caust_b * 0.7) * (0.35 + 0.65 * sun_warmth);
	col += vec3(0.10, 0.28, 0.32) * caustics * 0.48;

	// Phản chiếu bầu trời & mây (Fresnel dịu giữ sắc nước xanh trong)
	float cloud_refl = vnoise(world_pos * 0.0048 + wind_vec * (TIME * 0.025));
	float fresnel = clamp(0.10 + 0.16 * (w_med * 0.6 + w_fine * 0.4) + 0.08 * cloud_refl, 0.0, 0.30);
	col = mix(col, sky_reflect_color * (0.78 + 0.22 * cloud_refl), fresnel);

	// Ánh nắng lấp lánh mịn sắc nét (fine crisp glints, không bị loang đốm trắng to)
	float w_micro = vnoise(world_pos * 0.26 + flow1 * 1.6);
	float sun_align = clamp(dot(wave_n, normalize(sun_dir + vec2(0.0001))), 0.0, 1.0);
	float glint = pow(w_micro * 0.65 + w_fine * 0.35, 5.2) * (0.35 + 0.85 * sun_align);
	float sparkle = smoothstep(0.28, 0.48, glint) * (0.35 + 0.75 * sun_warmth);
	vec3 glint_col = mix(vec3(0.80, 0.94, 1.0), vec3(1.0, 0.95, 0.78), sun_warmth);
	col += glint_col * sparkle * 0.52;

	// Đường gợn sóng mảnh trên đỉnh sóng
	float crest = smoothstep(0.76, 0.90, w_med * 0.50 + w_fine * 0.50);
	col += vec3(0.10, 0.18, 0.22) * crest * 0.36;

	COLOR = vec4(col, base.a);
}
