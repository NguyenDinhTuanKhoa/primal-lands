shader_type canvas_item;

// Shader chiếu sáng nổi khối 3D NHƯ THẬT dùng chung cho toàn bộ Thú, Quái & Sinh vật nước (0 draw call phát sinh):
// - Viền nắng vàng mật ong mảnh (Directional Golden Sun Rim) ôm phía đón nắng
// - Phân khối sáng đỉnh lưng / tối gầm bụng & chân tiếp đất (3D Form & Contact AO)
// - Ánh ẩm ướt nhẹ trên bộ lông/da khi trời mưa
// - Tôn trọng 100% COLOR modulate (nháy đỏ khi trúng đòn, mờ dần khi chết)

uniform vec2 sun_dir = vec2(-0.68, -0.46);
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float night_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}

	vec3 col = tex.rgb;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	// Không làm bệt viền mực đen ngoài cùng hay mắt đen
	float not_outline = smoothstep(0.15, 0.28, luma);

	// 1) Phân khối 3D dọc từ đỉnh lưng xuống chân (chân bám đất sẫm AO nhẹ, lưng bắt nắng ấm)
	float top_t = clamp(1.0 - UV.y, 0.0, 1.0);
	float foot_ao = mix(0.86, 1.05, smoothstep(0.04, 0.72, top_t));
	col *= mix(1.0, foot_ao, not_outline);

	// 2) Viền nắng vàng mật ong mảnh ở cạnh silhouette phía mặt trời chiếu vào
	vec2 s_step = normalize(-sun_dir + vec2(0.0001)) * TEXTURE_PIXEL_SIZE * 1.45;
	float n_alpha_sun = texture(TEXTURE, UV + s_step).a;
	float n_alpha_up = texture(TEXTURE, UV + vec2(0.0, -TEXTURE_PIXEL_SIZE.y * 1.35)).a;
	float rim_edge = clamp((1.0 - n_alpha_sun) * 0.75 + (1.0 - n_alpha_up) * 0.45, 0.0, 1.0);
	float rim_mask = rim_edge * smoothstep(0.76, 0.16, UV.y) * not_outline;
	float day_amt = (1.0 - night_strength * 0.85) * (1.0 - wetness * 0.55);
	vec3 rim_col = mix(vec3(0.95, 0.96, 0.90), vec3(1.0, 0.86, 0.56), sun_warmth);
	col += rim_col * rim_mask * 0.24 * day_amt;

	// Sắc xanh bầu trời dịu phía khuất nắng
	float n_alpha_opp = texture(TEXTURE, UV - s_step).a;
	float opp_edge = (1.0 - n_alpha_opp) * not_outline;
	col *= mix(vec3(1.0), vec3(0.88, 0.93, 1.02), opp_edge * 0.28);

	// 3) Phản ứng ướt mưa: lông/da sẫm ẩm hơn nhẹ và ánh bóng trên sống lưng
	if (wetness > 0.01) {
		col *= mix(1.0, 0.89, wetness * not_outline);
		col += vec3(0.08, 0.10, 0.13) * rim_mask * wetness;
	}

	COLOR = vec4(col * COLOR.rgb, tex.a * COLOR.a);
}
