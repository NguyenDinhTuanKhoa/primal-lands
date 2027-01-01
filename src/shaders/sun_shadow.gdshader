shader_type canvas_item;

// Bóng đổ Silhouette theo hướng Mặt Trời / Ánh Lửa (NHƯ THẬT):
// - Đậm sắc nét sát điểm chạm đất (Contact Occlusion) để vật thể ghim chặt xuống nền
// - Mờ dịu dần về phía ngọn (Penumbra vật lý) và nhuộm xanh lam bầu trời

uniform float sun_skew_x = 0.42;
uniform float sun_scale_y = 0.40;
uniform vec4 shadow_color : source_color = vec4(0.05, 0.09, 0.20, 0.38);
uniform float base_y = 2.0;
uniform float sway_strength = 0.0;
uniform float sway_phase = 0.0;
uniform float sway_speed = 1.8;

varying float v_height_t;

void vertex() {
	// Khoảng cách từ điểm chạm đất hướng lên trên (h > 0 với phần thân/tán cây)
	float h = max(0.0, base_y - VERTEX.y);
	v_height_t = clamp(h / 72.0, 0.0, 1.0);
	float sway = 0.0;
	if (sway_strength > 0.001) {
		float w = clamp(h / 64.0, 0.0, 1.0);
		sway = sin(TIME * sway_speed + sway_phase + VERTEX.y * 0.05) * sway_strength * w * w;
	}
	VERTEX.x += h * sun_skew_x + sway;
	VERTEX.y = base_y - h * sun_scale_y;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	if (a < 0.25) {
		discard;
	}
	// Contact AO đậm hơn ở chân (v_height_t gần 0), mờ dịu penumbra về ngọn (v_height_t gần 1)
	float contact_boost = mix(1.24, 0.56, smoothstep(0.0, 1.0, v_height_t));
	float final_a = clamp(shadow_color.a * a * contact_boost, 0.0, 0.72);
	COLOR = vec4(shadow_color.rgb, final_a);
}
