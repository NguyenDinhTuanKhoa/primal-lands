shader_type canvas_item;

uniform float speed : hint_range(0.5, 5.0) = 1.8;
uniform float strength : hint_range(0.0, 12.0) = 2.6;
uniform float phase = 0.0;

void vertex() {
	// Chỉ đung đưa phần ngọn (UV.y gần 0), giữ gốc cây đứng yên (UV.y gần 1)
	float sway_weight = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.6);
	VERTEX.x += sin(TIME * speed + phase + VERTEX.y * 0.05) * strength * sway_weight;
}
