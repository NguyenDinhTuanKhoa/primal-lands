shader_type canvas_item;

uniform float pixel_size : hint_range(1.0, 8.0) = 4.0;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.055;
uniform float cloud_strength : hint_range(0.0, 0.25) = 0.085;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Hạt vi mô pixel-art theo tọa độ thế giới
	vec2 snapped_pos = floor(world_pos / pixel_size) * pixel_size;
	vec2 grid = floor(world_pos / pixel_size);
	float n = hash21(grid);
	// Biến thiên mảng địa hình lớn
	vec2 macro = floor(world_pos / 96.0);
	float m = hash21(macro);
	float delta = (n - 0.5) * grain_strength + (m - 0.5) * (grain_strength * 0.6);
	tex.rgb = clamp(tex.rgb + vec3(delta * 0.85, delta, delta * 0.75), 0.0, 1.0);

	// Bóng mây lớn trôi lững lờ qua đảo (snap nhẹ theo pixel_size giữ chất pixel-art)
	vec2 cloud_uv = (snapped_pos + vec2(TIME * 13.0, TIME * 5.5)) / 320.0;
	float c1 = value_noise(cloud_uv);
	float c2 = value_noise(cloud_uv * 2.1 + vec2(7.3, -4.1));
	float cloud = c1 * 0.68 + c2 * 0.32;
	// Vùng bóng mây dịu mát sắc lam, vùng nắng hở ấm sáng nhẹ
	float shade = smoothstep(0.46, 0.72, cloud);
	float sun_patch = smoothstep(0.42, 0.22, cloud);
	tex.rgb -= vec3(1.05, 0.98, 0.82) * shade * cloud_strength;
	tex.rgb += vec3(0.032, 0.028, 0.012) * sun_patch;
	tex.rgb = clamp(tex.rgb, 0.0, 1.0);
	COLOR = tex;
}
