shader_type canvas_item;
// Floor, walls and what stands in the rooms, as pieces cut from coloured card (Paper.card): a marker has been run over
// each piece, its own way on each, and the card has fibres. Lit by the room like before. All of it is fixed to the world.

uniform float strength = 1.0;

varying vec2 place;
// The marker's way over this piece. A piece is one flat colour, so its colour is what tells it from the next.
varying flat vec2 way;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float turn = 0.45 + 0.7 * hash(floor(COLOR.rg * 997.0) * 0.37 + COLOR.b * 31.0);
	way = vec2(cos(turn), sin(turn));
}

void fragment() {
	vec2 along = vec2(dot(place, way), dot(place, vec2(-way.y, way.x)));
	float stroke = noise(along * vec2(0.028, 0.42));
	float fibre = smoothstep(0.8, 0.95, noise(along.yx * vec2(0.09, 0.9) + 40.0));
	COLOR.rgb *= 1.0 + strength * (0.42 * (stroke - 0.5) + 0.16 * fibre);
}
