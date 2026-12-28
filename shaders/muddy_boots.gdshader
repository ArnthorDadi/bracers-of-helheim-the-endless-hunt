shader_type canvas_item;
render_mode unshaded;
// Mud on the boots of a cut-out: from the sole up a piece of his leg turns brown, with an uneven edge.
// `mud` goes from 0, clean, to 1.

uniform float mud = 0.0;
uniform vec4 wet : source_color = vec4(0.21, 0.12, 0.06, 1.0);
uniform vec4 dry : source_color = vec4(0.32, 0.2, 0.11, 1.0);
// The sole and how high the mud reaches, in pixels of the picture under its pin.
uniform float sole = 70.0;
uniform float reach = 40.0;

// What the sprite is tinted with: in fragment() COLOR has the texture in it already.
varying vec4 tint;
varying vec2 at;

void vertex() {
	tint = COLOR;
	at = VERTEX;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float uneven = 5.0 * sin(at.x * 0.55) + 3.0 * sin(at.x * 1.3 + 1.0);
	if (mud > 0.0 && at.y > sole - reach * mud + uneven) {
		own.rgb = mix(wet.rgb, dry.rgb, step(0.4, sin(at.x * 0.7 + at.y * 0.45)));
	}
	COLOR = own * tint;
}
