shader_type canvas_item;

uniform vec4 hair_color : source_color = vec4(0.0, 0.2784, 0.6667, 1.0);
uniform vec4 shirt_color : source_color = vec4(0.1098, 0.4588, 0.9922, 1.0);
uniform vec4 pants_color : source_color = vec4(0.3020, 0.1490, 0.5373, 1.0);

// 4 sắc độ tóc tách biệt an toàn (khoảng cách RGB giữa các khóa >= 0.11)
const vec3 HAIR_SHAD = vec3(0.0000, 0.1333, 0.3333);  // #002255
const vec3 HAIR_BASE = vec3(0.0000, 0.2784, 0.6667);  // #0047aa
const vec3 HAIR_LIT  = vec3(0.0000, 0.4196, 0.8784);  // #006be0
const vec3 HAIR_SPEC = vec3(0.2000, 0.6000, 1.0000);  // #3399ff

// 4 sắc độ áo tách biệt an toàn
const vec3 SHIRT_SHAD = vec3(0.0784, 0.3333, 0.6000); // #145599
const vec3 SHIRT_BASE = vec3(0.1098, 0.4588, 0.9922); // #1c75fd
const vec3 SHIRT_LIT  = vec3(0.3020, 0.6275, 1.0000); // #4da0ff
const vec3 SHIRT_SPEC = vec3(0.5216, 0.7608, 1.0000); // #85c2ff

// 3 sắc độ quần tách biệt an toàn
const vec3 PANTS_SHAD = vec3(0.1765, 0.0784, 0.3216); // #2d1452
const vec3 PANTS_BASE = vec3(0.3020, 0.1490, 0.5373); // #4d2689
const vec3 PANTS_LIT  = vec3(0.4510, 0.2588, 0.7490); // #7342bf

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec3 tint = COLOR.rgb / max(tex.rgb, vec3(0.001));
		vec3 col = tex.rgb;
		float th = 0.045;
		if (distance(tex.rgb, HAIR_SHAD) < th) {
			col = hair_color.rgb * 0.56;
		} else if (distance(tex.rgb, HAIR_BASE) < th) {
			col = hair_color.rgb;
		} else if (distance(tex.rgb, HAIR_LIT) < th) {
			col = mix(hair_color.rgb, vec3(1.0), 0.18);
		} else if (distance(tex.rgb, HAIR_SPEC) < th) {
			col = mix(hair_color.rgb, vec3(1.0), 0.36);
		} else if (distance(tex.rgb, SHIRT_SHAD) < th) {
			col = shirt_color.rgb * 0.60;
		} else if (distance(tex.rgb, SHIRT_BASE) < th) {
			col = shirt_color.rgb;
		} else if (distance(tex.rgb, SHIRT_LIT) < th) {
			col = mix(shirt_color.rgb, vec3(1.0), 0.18);
		} else if (distance(tex.rgb, SHIRT_SPEC) < th) {
			col = mix(shirt_color.rgb, vec3(1.0), 0.32);
		} else if (distance(tex.rgb, PANTS_SHAD) < th) {
			col = pants_color.rgb * 0.60;
		} else if (distance(tex.rgb, PANTS_BASE) < th) {
			col = pants_color.rgb;
		} else if (distance(tex.rgb, PANTS_LIT) < th) {
			col = mix(pants_color.rgb, vec3(1.0), 0.18);
		}
		COLOR = vec4(col * tint, COLOR.a);
	}
}
