shader_type canvas_item;

uniform float sun_skew_x = 0.35;
uniform float sun_scale_y = 0.42;
uniform float base_y = 2.0;
uniform float sway_strength = 0.0;
uniform float sway_speed = 1.8;
uniform float sway_phase = 0.0;
uniform vec4 shadow_color : source_color = vec4(0.05, 0.07, 0.13, 0.34);

void vertex() {
	// Dùng VERTEX.y (không dùng UV.y) để chạy chuẩn cho cả sprite đơn lẫn sprite-sheet nhiều frame (Player)
	float h = max(0.0, base_y - VERTEX.y);
	float sway = 0.0;
	if (sway_strength > 0.001) {
		sway = sin(TIME * sway_speed + sway_phase + VERTEX.y * 0.05) * sway_strength * clamp(h / 48.0, 0.0, 1.25);
	}
	VERTEX.x += h * sun_skew_x + sway;
	VERTEX.y = base_y - h * sun_scale_y + h * 0.06;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	COLOR = vec4(shadow_color.rgb, a * shadow_color.a);
}
