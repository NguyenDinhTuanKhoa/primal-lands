shader_type canvas_item;

// Shader thềm nước nông ngọc lam & bọt sóng vỗ bờ nhịp nhàng
// Texture đầu vào: kênh R = độ gần bờ (1.0 sát bờ -> 0.0 ra sâu), kênh G = mặt nạ bóng bờ đất

uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform vec3 shallow_color = vec3(0.24, 0.68, 0.74);
uniform vec3 foam_color = vec3(0.95, 0.97, 0.96);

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
	vec4 mask = texture(TEXTURE, UV);
	float shore_prox = mask.r;
	if (shore_prox < 0.01) {
		discard;
	}

	float n = vnoise(world_pos * 0.075 + vec2(TIME * 0.18, -TIME * 0.12));
	float n2 = vnoise(world_pos * 0.16 - vec2(TIME * 0.14, TIME * 0.10));

	// Thềm nước nông trong ngọc lam (rõ dần khi tiến gần bờ, nối mượt từ bờ cát ra hồ sâu)
	float shallow_a = smoothstep(0.05, 0.65, shore_prox + (n - 0.5) * 0.24) * 0.80;
	vec3 col = mix(shallow_color, vec3(0.56, 0.80, 0.72), smoothstep(0.42, 0.88, shore_prox) * 0.52);

	// 2 dải bọt sóng vỗ vào bờ rồi rút ra nhịp nhàng, hiển thị rõ cả trên mép nước nhìn thấy sau viền cát
	float wave_phase = TIME * 1.65 + (world_pos.x + world_pos.y) * 0.024 + n * 2.4;
	float lap1 = sin(wave_phase) * 0.5 + 0.5;
	float foam_band1 = smoothstep(0.10, 0.0, abs((shore_prox - 0.26) - lap1 * 0.28 + (n - 0.5) * 0.14));
	float foam_edge = smoothstep(0.52, 0.84, shore_prox + (n2 - 0.5) * 0.18);
	float foam = clamp(foam_band1 * 0.82 * (0.45 + 0.55 * n2) + foam_edge * 0.86, 0.0, 1.0);

	// Bọt sóng ửng kem ấm dưới nắng chiều
	vec3 fcol = mix(foam_color, vec3(1.0, 0.96, 0.88), sun_warmth * 0.55);
	col = mix(col, fcol, foam);
	float final_a = clamp(max(shallow_a, foam * 0.92), 0.0, 0.94);

	// Bóng râm nhẹ của bờ đất đổ xuống sát mép nước (kênh G)
	col *= mix(1.0, 0.72, mask.g * 0.65);

	COLOR = vec4(col, final_a * COLOR.a);
}
