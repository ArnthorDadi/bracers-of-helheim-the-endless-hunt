shader_type canvas_item;
// What it holds is lit already. Lit once more as a whole, his colours burned out in his own light.
render_mode unshaded;
// The paper look (Paper.on): what a CanvasGroup holds becomes one piece of cut paper: a pale edge all around it
// and a soft shadow thrown down and to the right, as if it lay a little above the page.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 edge : source_color = vec4(0.93, 0.89, 0.78, 1.0);
// In pixels of the screen.
uniform float width = 2.0;
uniform vec2 drop = vec2(5.0, 6.0);
uniform float shade = 0.5;
// The edge that faces the light keeps its colour; the edge that faces away is this much darker.
uniform float dim = 0.6;
// A hole in the floor he goes down through: its middle, then half its width and height, in the world. He is not
// seen below its near side. No hole while its width is 0.
uniform vec4 hole = vec4(0.0);
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 own = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (own.a > 0.0001) {
		own.rgb /= own.a;
	}
	// Eight looks around for the edge and four for the shadow: with a swarm on screen every look counts.
	float around = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 way = vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854));
		around = max(around, textureLod(screen_texture, SCREEN_UV + way * width * px, 0.0).a);
	}
	float thrown = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 way = vec2(cos(float(i) * 1.5708 + 0.7854), sin(float(i) * 1.5708 + 0.7854));
		thrown += textureLod(screen_texture, SCREEN_UV + (way * 2.0 - drop) * px, 0.0).a;
	}
	thrown /= 4.0;
	vec4 made = vec4(0.0, 0.0, 0.0, thrown * shade);
	float facing = step(0.5, textureLod(screen_texture, SCREEN_UV + normalize(drop) * width * 2.0 * px, 0.0).a);
	made = mix(made, vec4(edge.rgb * mix(dim, 1.0, facing), 1.0), step(0.5, around));
	made = mix(made, vec4(own.rgb, 1.0), own.a);
	COLOR *= made;
	if (hole.z > 0.0) {
		float across = (place.x - hole.x) / hole.z;
		COLOR.a *= step(place.y, hole.y + hole.w * sqrt(max(0.0, 1.0 - across * across)));
	}
}
