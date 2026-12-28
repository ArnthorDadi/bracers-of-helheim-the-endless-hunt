shader_type canvas_item;
// As bright as the body it lies behind, which the room's light does not touch either (Draugr.unlit).
render_mode unshaded;
// The paper look's cheap edge (PaperEdge): drawn on a copy of a sprite's frame that lies behind it and is a
// margin wider all around. It paints the pale cut edge around the frame's shape and the shadow the shape
// throws, and nothing where the sprite itself will be. No copy of the screen is needed for it.

uniform vec4 edge : source_color = vec4(0.93, 0.89, 0.78, 1.0);
// All in pixels of the sheet.
uniform vec2 frame = vec2(32.0);
uniform float margin = 4.0;
uniform float width = 0.7;
uniform vec2 drop = vec2(2.2, 2.7);
uniform float shade = 0.5;
// The light comes from where the shadow does not fall: the edge that faces it takes this colour, the edge
// that faces away is the paper's own colour made this much darker.
uniform vec4 rim : source_color = vec4(0.93, 0.89, 0.78, 1.0);
uniform float dim = 0.6;

// Where on the sheet the frame begins: the same at all four corners.
varying flat vec2 begins;
varying vec2 sheet;
// The body's own fading, without the frame's paint that COLOR carries by the time fragment() runs.
varying float seen;

void vertex() {
	sheet = UV / TEXTURE_PIXEL_SIZE;
	seen = COLOR.a;
	begins = floor((sheet - sign(VERTEX) * (margin + 1.0)) / frame + 0.001) * frame;
}

void fragment() {
	vec2 here = sheet - begins;
	float around = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 at = here + vec2(float(i / 2) * 2.0 - 1.0, float(i % 2) * 2.0 - 1.0) * width;
		float inside = step(0.0, at.x) * step(0.0, at.y) * step(at.x, frame.x) * step(at.y, frame.y);
		around = max(around, inside * textureLod(TEXTURE, (begins + at) * TEXTURE_PIXEL_SIZE, 0.0).a);
	}
	vec2 back = here - drop;
	float lit = step(0.0, back.x) * step(0.0, back.y) * step(back.x, frame.x) * step(back.y, frame.y);
	float thrown = lit * textureLod(TEXTURE, (begins + back) * TEXTURE_PIXEL_SIZE, 0.0).a;
	vec4 made = vec4(0.0, 0.0, 0.0, thrown * shade);
	// An edge with the body on its shadow side faces the light.
	vec2 toward = here + normalize(drop) * width * 2.0;
	float held = step(0.0, toward.x) * step(0.0, toward.y) * step(toward.x, frame.x) * step(toward.y, frame.y);
	float facing = step(0.5, held * textureLod(TEXTURE, (begins + toward) * TEXTURE_PIXEL_SIZE, 0.0).a);
	made = mix(made, vec4(mix(edge.rgb * dim, rim.rgb, facing), 1.0), smoothstep(0.25, 0.6, around));
	COLOR = vec4(made.rgb, made.a * seen);
}
