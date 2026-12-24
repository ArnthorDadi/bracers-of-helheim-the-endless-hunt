shader_type canvas_item;
// PROTOTYPE (Paper.on): what a CanvasGroup holds becomes one piece of cut paper: a pale edge all around it
// and a soft shadow thrown down and to the right, as if it lay a little above the page.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 edge : source_color = vec4(0.93, 0.89, 0.78, 1.0);
// In pixels of the screen.
uniform float width = 2.0;
uniform vec2 drop = vec2(5.0, 6.0);
uniform float shade = 0.5;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 own = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (own.a > 0.0001) {
		own.rgb /= own.a;
	}
	float around = 0.0;
	float thrown = 0.0;
	for (int i = 0; i < 12; i++) {
		vec2 way = vec2(cos(float(i) * 0.5236), sin(float(i) * 0.5236));
		around = max(around, textureLod(screen_texture, SCREEN_UV + way * width * px, 0.0).a);
		thrown += textureLod(screen_texture, SCREEN_UV + (way * 2.5 - drop) * px, 0.0).a;
	}
	thrown = (thrown + textureLod(screen_texture, SCREEN_UV - drop * px, 0.0).a) / 13.0;
	vec4 made = vec4(0.0, 0.0, 0.0, thrown * shade);
	made = mix(made, vec4(edge.rgb, 1.0), step(0.5, around));
	made = mix(made, vec4(own.rgb, 1.0), own.a);
	COLOR *= made;
}
