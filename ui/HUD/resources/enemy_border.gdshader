shader_type canvas_item;

uniform vec3 dark_crimson : source_color = vec3(0.20, 0.0627, 0.102);
uniform vec3 light_crimson : source_color = vec3(0.30, 0.09, 0.15);

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	ivec2 pixel = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	int x = pixel.x % 128;
	int y = pixel.y % 32;
	int lip = (y == 13 || y == 18) ? 34 : ((y == 14 || y == 17) ? 33 : 32);
	bool border = y == 12 || y == 19 || (y >= 13 && y <= 18 && (x <= lip || x >= 159 - lip));
	if (border && texel.a > 0.0) {
		ivec3 rgb = ivec3(round(texel.rgb * 255.0));
		if (all(equal(rgb, ivec3(57, 32, 27)))) {
			COLOR.rgb = dark_crimson;
		} else if (all(equal(rgb, ivec3(69, 39, 33)))) {
			COLOR.rgb = light_crimson;
		}
	}
}
