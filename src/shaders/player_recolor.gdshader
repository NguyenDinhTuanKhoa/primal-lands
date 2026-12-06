shader_type canvas_item;

uniform vec4 hair_color : source_color = vec4(0.0, 0.2784, 0.6667, 1.0);
uniform vec4 shirt_color : source_color = vec4(0.1098, 0.4588, 0.9922, 1.0);
uniform vec4 pants_color : source_color = vec4(0.3020, 0.1490, 0.5373, 1.0);

const vec3 REF_HAIR  = vec3(0.0, 0.27843, 0.66667);      // #0047aa
const vec3 REF_SHIRT = vec3(0.10980, 0.45882, 0.99216);  // #1c75fd
const vec3 REF_PANTS = vec3(0.30196, 0.14902, 0.53725);  // #4d2689

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		// Giữ nguyên modulate (khi nhân vật chết chuyển đỏ, v.v.)
		vec3 tint = COLOR.rgb / max(tex.rgb, vec3(0.001));
		vec3 col = tex.rgb;
		if (distance(tex.rgb, REF_HAIR) < 0.12) {
			col = hair_color.rgb;
		} else if (distance(tex.rgb, REF_SHIRT) < 0.12) {
			col = shirt_color.rgb;
		} else if (distance(tex.rgb, REF_PANTS) < 0.12) {
			col = pants_color.rgb;
		}
		COLOR = vec4(col * tint, COLOR.a);
	}
}
