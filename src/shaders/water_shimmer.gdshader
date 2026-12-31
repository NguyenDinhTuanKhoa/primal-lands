shader_type canvas_item;

uniform float speed : hint_range(0.5, 5.0) = 1.6;
uniform float shimmer : hint_range(0.0, 0.25) = 0.075;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Snap to pixel grid để gợn sóng giữ đúng phong cách pixel-art
	vec2 wp = floor(world_pos / 3.0) * 3.0;

	// Hai lớp vân khúc xạ ánh sáng Caustics đan chéo
	float w1 = sin(wp.x * 0.085 + wp.y * 0.045 + TIME * speed * 1.15);
	float w2 = cos(wp.x * 0.055 - wp.y * 0.095 - TIME * speed * 0.92);
	float caustics = smoothstep(0.45, 0.92, (w1 * w2) * 0.5 + 0.5);

	// Đốm nắng lấp lánh mặt nước (specular glints)
	float glint = smoothstep(0.86, 0.97, sin(wp.x * 0.17 + TIME * speed * 1.5) * cos(wp.y * 0.19 - TIME * speed * 1.2));

	tex.rgb += vec3(0.045, 0.095, 0.135) * (w1 * w2) * shimmer * 12.0;
	tex.rgb += vec3(0.09, 0.15, 0.19) * caustics * shimmer * 4.5;
	tex.rgb += vec3(0.22, 0.28, 0.30) * glint * shimmer * 4.0;
	tex.rgb = clamp(tex.rgb, 0.0, 1.0);
	COLOR = tex;
}
