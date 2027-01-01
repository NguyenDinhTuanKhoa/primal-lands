shader_type canvas_item;

// Shader cỏ nổi MultiMeshInstance2D (1 Draw Call duy nhất):
// - Đung đưa đồng bộ theo luồng gió thống nhất của toàn bản đồ
// - Tự nghiêng rạp sang hai bên khi người chơi hoặc thú bước xuyên qua
// - Gốc sẫm AO bám đất, ngọn cỏ bắt nắng chiều vàng ấm

uniform vec2 wind_vec = vec2(0.86, 0.34);
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform vec2 player_pos = vec2(99999.0, 99999.0);
uniform vec2 trampler_1 = vec2(99999.0, 99999.0);
uniform vec2 trampler_2 = vec2(99999.0, 99999.0);
uniform vec2 trampler_3 = vec2(99999.0, 99999.0);

varying float v_tip;

vec2 compute_bend(vec2 root_pos, vec2 actor_pos) {
	vec2 diff = root_pos - actor_pos;
	float d = length(diff);
	float influence = smoothstep(32.0, 4.0, d);
	if (influence <= 0.001) {
		return vec2(0.0);
	}
	vec2 dir = diff / max(d, 0.001);
	return vec2(dir.x * 8.5, abs(dir.y) * 2.5 + 2.0) * influence;
}

void vertex() {
	vec2 root_world = (MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 1.0)).xy;
	float tip = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.45);
	v_tip = tip;

	// Sóng gió chạy qua đồng cỏ đồng bộ với cây cối và bóng mây
	float wave = sin(TIME * 2.05 + root_world.x * 0.016 + root_world.y * 0.011);
	float gust = 0.65 + 0.55 * sin(TIME * 1.15 + root_world.x * 0.0045 + root_world.y * 0.0025);
	vec2 sway = vec2(wave * 3.1 * gust + wind_vec.x * 1.1 * gust, 0.0);

	// Rạp xuống khi nhân vật hoặc thú đi qua
	vec2 bend = compute_bend(root_world, player_pos)
		+ compute_bend(root_world, trampler_1)
		+ compute_bend(root_world, trampler_2)
		+ compute_bend(root_world, trampler_3);

	VERTEX += (sway + bend) * tip;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (tex.a < 0.1) {
		discard;
	}
	vec3 col = tex.rgb;
	// Ngọn cỏ ửng nắng ấm, chân cỏ sẫm ôm sát nền đất
	col *= mix(0.76, 1.08, v_tip);
	col += vec3(0.08, 0.085, 0.02) * v_tip * sun_warmth * (1.0 - wetness * 0.6);
	col *= mix(1.0, 0.82, wetness);
	COLOR = vec4(col, tex.a);
}
