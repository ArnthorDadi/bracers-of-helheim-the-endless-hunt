shader_type canvas_item;
render_mode unshaded;
// The world with the life gone out of it: what lies under this sheet loses its colour and most of its light.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float share = 0.0;
// On the screen, 0 to 1: around here it stays a little lighter.
uniform vec2 middle = vec2(0.5, 0.5);
uniform float wide = 1.78;
// What little colour is left in the grey.
uniform vec3 tone = vec3(0.94, 1.0, 1.06);

void fragment() {
	vec3 seen = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float grey = dot(seen, vec3(0.3, 0.59, 0.11));
	float away = length((SCREEN_UV - middle) * vec2(wide, 1.0));
	vec3 cold = vec3(grey) * tone * mix(0.95, 0.22, smoothstep(0.12, 0.75, away));
	COLOR = vec4(mix(seen, cold, share), 1.0);
}
