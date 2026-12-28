shader_type canvas_item;
// The experience bar along the top of the screen: blue as it fills, and while he chooses what a level gives him all of
// it is a rainbow stirred round and round, in layers like the background of the maps.

uniform vec2 size = vec2(1280.0, 18.0);
// How much of it is full, and how much the blue has caught up with.
uniform float full = 0.0;
uniform float caught = 0.0;
// 0 is the blue bar, 1 the rainbow.
uniform float wild = 0.0;
// From 1 to 0 after a level.
uniform float flash = 0.0;

const float BLOCK = 2.0;
const vec3 EMPTY = vec3(0.015, 0.025, 0.07);
const vec3 DEEP = vec3(0.04, 0.16, 0.62);
const vec3 BRIGHT = vec3(0.2, 0.55, 1.0);
const vec3 FRESH = vec3(0.86, 0.95, 1.0);

vec3 rainbow(float turn) {
	return clamp(abs(fract(turn + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 at = (floor(UV * size / BLOCK) + 0.5) * BLOCK;
	float across = at.x / size.x;
	float down = at.y / size.y;

	// Lit from above, with a slow gleam that runs along it.
	vec3 blue = mix(BRIGHT, DEEP, smoothstep(0.1, 0.95, down));
	blue += BRIGHT * 0.35 * smoothstep(0.93, 1.0, sin(at.x * 0.006 - TIME * 1.3 + down * 0.5));
	vec3 color = across < caught ? blue : across < full ? FRESH : EMPTY;
	// Its front edge is bright.
	color = mix(color, FRESH, step(abs(at.x - full * size.x), 2.0) * step(0.001, full));

	// The rainbow: folded in on itself a few times, then cut into layers with a pale edge each.
	vec2 p = vec2(at.x, at.y - size.y * 0.5) / 42.0;
	p.x -= TIME * 0.55;
	for (float i = 1.0; i < 5.0; i++) {
		p += vec2(sin(p.y * 1.7 + TIME * 0.8 + i * 1.9), cos(p.x * 1.1 - TIME * 0.6 + i * 2.7)) * 0.8 / i;
	}
	float turn = sin(p.x * 0.9) * cos(p.y * 1.3);
	float layer = fract(turn * 3.0 - TIME * 0.35);
	vec3 paint = rainbow(across * 1.6 + turn * 0.45 - TIME * 0.16);
	paint = mix(paint * (0.45 + 0.55 * layer), mix(paint, vec3(1.0), 0.65), step(0.86, layer));
	// It opens from the middle to both ends.
	color = mix(color, paint, step(abs(across - 0.5) * 2.0, wild * 1.05 - 0.02));

	color = mix(color, vec3(1.0), flash * 0.7);
	// A dark line under it cuts it off from the game.
	color *= step(at.y, size.y - 2.0);
	COLOR = vec4(color, 1.0);
}
