shader_type canvas_item;
// One flat color in the shape of the sprite, that crumbles away pixel by pixel.

uniform vec4 tint : source_color = vec4(1.0);
// How much of it is gone, 0 to 1.
uniform float gone = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float shape = step(0.5, texture(TEXTURE, UV).a);
	float left = step(gone, hash(floor(UV / TEXTURE_PIXEL_SIZE)) * 0.98 + 0.01);
	COLOR = vec4(tint.rgb, tint.a * shape * left);
}
