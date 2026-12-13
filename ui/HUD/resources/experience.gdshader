shader_type canvas_item;

uniform vec3 fill_palette : source_color = vec3(0.32, 0.84, 0.43);

void fragment() {
	vec4 pixel = COLOR;
	if (pixel.r > pixel.g + 0.12 && abs(pixel.g - pixel.b) < 0.003) {
		pixel.rgb = pixel.r * fill_palette;
	}
	COLOR = pixel;
}
