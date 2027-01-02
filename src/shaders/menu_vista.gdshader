shader_type canvas_item;

// Shader nền động NHƯ THẬT cho Trang Menu Chính & Trang Chọn Nhân Vật:
// - Lấp lánh vệt nắng trên mặt biển vịnh lúc chiều vàng
// - Tia nắng xiên ấm trôi chậm qua bầu trời & tán rừng
// - Ánh lửa trại bờ biển bập bùng dịu ấm
// - Vignette ống kính điện ảnh giúp bảng chữ & thẻ nhân vật nổi bật rõ nét

uniform float low_spec_mode : hint_range(0.0, 1.0) = 0.0;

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
	vec2 uv = UV;
	vec3 col = texture(TEXTURE, uv).rgb;

	if (low_spec_mode < 0.5) {
		// 1) Mặt biển lấp lánh nhẹ ở vùng vịnh (y: 0.54..0.76)
		float water_band = smoothstep(0.52, 0.58, uv.y) * smoothstep(0.80, 0.72, uv.y);
		if (water_band > 0.01) {
			float sun_x = exp(-pow((uv.x - 0.50) * 4.5, 2.0));
			float wave = vnoise(vec2(uv.x * 42.0 + TIME * 0.55, uv.y * 95.0 - TIME * 0.35));
			float glint = smoothstep(0.68, 0.88, wave) * sun_x * water_band;
			col += vec3(1.0, 0.88, 0.62) * glint * 0.35;
		}

		// 2) Tia nắng chiều xiên ấm từ mặt trời trung tâm-trên (0.50, 0.36)
		vec2 to_sun = uv - vec2(0.50, 0.34);
		float ang = atan(to_sun.y, to_sun.x);
		float ray = sin(ang * 14.0 + TIME * 0.16) * 0.5 + 0.5;
		ray *= sin(ang * 23.0 - TIME * 0.11 + 1.2) * 0.5 + 0.5;
		float rad_fade = smoothstep(0.95, 0.06, length(to_sun)) * smoothstep(0.82, 0.18, uv.y);
		col += vec3(1.0, 0.82, 0.52) * pow(ray, 1.8) * rad_fade * 0.16;

		// 3) Ánh lửa trại bờ biển bập bùng ấm áp ở góc dưới phải (0.82, 0.83)
		float d_fire = length((uv - vec2(0.82, 0.83)) * vec2(1.6, 1.0));
		float flicker = 0.86 + 0.14 * sin(TIME * 7.5) * cos(TIME * 11.3);
		float fire_glow = exp(-d_fire * 6.5) * flicker;
		col += vec3(1.0, 0.56, 0.20) * fire_glow * 0.28;
	}

	// Vignette ống kính mềm + làm dịu nhẹ phần trung tâm để UI đọc cực rõ
	vec2 c = (uv - vec2(0.5)) * vec2(1.15, 1.0);
	float vig = smoothstep(0.26, 0.96, dot(c, c));
	col *= 1.0 - vig * 0.32;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(0.98)), 1.0);
}
