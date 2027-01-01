shader_type canvas_item;

// Shader cây cối & tán lá NHƯ THẬT:
// - Đung đưa đồng bộ theo sóng gió giật chạy xuyên bản đồ (Unified Wind Field)
// - Ánh nắng chiếu sườn (Directional Sun Rim) + tán lá thấu quang ấm (Subsurface Scattering)

uniform float speed : hint_range(0.5, 5.0) = 1.8;
uniform float strength : hint_range(0.0, 12.0) = 2.6;
uniform float phase = 0.0;
uniform vec2 sun_dir = vec2(-0.68, -0.46);
uniform float sun_warmth : hint_range(0.0, 1.0) = 0.65;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_world_pos;

void vertex() {
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_world_pos = wp;
	// Chỉ đung đưa phần ngọn (UV.y gần 0), giữ gốc cây đứng yên (UV.y gần 1)
	float sway_weight = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.6);
	// Đợt gió giật đồng bộ chạy qua cánh rừng theo không gian
	float gust = 0.75 + 0.45 * sin(TIME * 1.15 + wp.x * 0.0045 + wp.y * 0.0025);
	float micro = sin(TIME * speed + phase + VERTEX.y * 0.05) * strength * gust;
	VERTEX.x += micro * sway_weight;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (tex.a < 0.05) {
		discard;
	}

	vec3 col = tex.rgb;
	// Nhận diện phần vòm lá (UV.y phía trên & không phải viền đen outline)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float is_not_outline = smoothstep(0.16, 0.30, luma);
	float crown_mask = smoothstep(0.76, 0.18, UV.y) * is_not_outline;

	// Phía đón nắng (sun_dir.x < 0 -> nắng từ trái; sun_dir.x > 0 -> nắng từ phải)
	float side_t = clamp((UV.x - 0.5) * sign(-sun_dir.x) * 1.5 + 0.5, 0.0, 1.0);
	float top_t = clamp(1.0 - UV.y, 0.0, 1.0);

	// Subsurface Scattering (ánh nắng xuyên lá màu vàng-lục ấm ở đỉnh & mép nắng)
	float sss = crown_mask * side_t * top_t * sun_warmth * (1.0 - wetness * 0.65);
	col += vec3(0.11, 0.125, 0.025) * sss;

	// Bóng tự thân (Self-AO) ở đáy tán lá & phía khuất nắng ngả xanh mát
	float shade_mask = crown_mask * (1.0 - side_t) * (1.0 - top_t * 0.65);
	col *= mix(vec3(1.0), vec3(0.84, 0.90, 0.97), shade_mask * 0.38);

	// Đầm ẩm nhẹ khi trời mưa
	if (wetness > 0.01) {
		col *= mix(1.0, 0.88, wetness);
		col += vec3(0.05, 0.07, 0.09) * crown_mask * top_t * wetness;
	}

	COLOR = vec4(col, tex.a);
}
