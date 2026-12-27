shader_type canvas_item;
// Mud on the boots of a body made of frames: the lowest pixels of its legs turn brown, and clods stick out
// beside them. `mud` goes from 0, clean, to 1.

uniform float mud = 0.0;
uniform vec4 wet : source_color = vec4(0.21, 0.12, 0.06, 1.0);
uniform vec4 dry : source_color = vec4(0.32, 0.2, 0.11, 1.0);
// Pixels down and across one frame, and the row the mud reaches up to.
uniform float side = 32.0;
uniform float top = 26.0;

// What the sprite is tinted with: in fragment() COLOR has the texture in it already.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
	float row = mod(at.y, side);
	float uneven = mod(at.x * 3.0 + floor(at.x * 0.5), 3.0) - 1.0;
	// It falls off from the top down.
	if (mud > 0.0 && row >= side - 1.0 - (side - 1.0 - top) * mud + uneven) {
		float beside = max(texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		if (max(own.a, beside) > 0.5) {
			own = mod(at.x + row, 3.0) < 1.0 ? dry : wet;
		}
	}
	COLOR = own * tint;
}
