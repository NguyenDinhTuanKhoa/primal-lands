shader_type canvas_item;

uniform float pixel_size : hint_range(1.0, 8.0) = 4.0;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.055;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Snap to pixel-art grid in world space for crisp retro grain
	vec2 grid = floor(world_pos / pixel_size);
	float n = hash21(grid);
	// Subtle macro biome patch variation
	vec2 macro = floor(world_pos / 96.0);
	float m = hash21(macro);
	float delta = (n - 0.5) * grain_strength + (m - 0.5) * (grain_strength * 0.6);
	tex.rgb = clamp(tex.rgb + vec3(delta * 0.85, delta, delta * 0.75), 0.0, 1.0);
	COLOR = tex;
}
