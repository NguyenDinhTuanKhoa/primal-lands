shader_type canvas_item;

uniform float speed : hint_range(0.5, 5.0) = 1.6;
uniform float shimmer : hint_range(0.0, 0.25) = 0.06;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float wave = sin(UV.x * 18.0 + TIME * speed) * cos(UV.y * 14.0 - TIME * speed * 0.8);
	tex.rgb += vec3(0.04, 0.08, 0.12) * wave * shimmer * 16.0;
	COLOR = tex;
}
