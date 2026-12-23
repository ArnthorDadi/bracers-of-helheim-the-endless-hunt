shader_type canvas_item;
// Title backdrop: northern lights, a colossal horned shade, mountains, mist and snow.
// p is measured in screen heights: x from the centre, y from the top.

uniform vec2 size = vec2(427.0, 240.0);
// Mouse parallax. Near layers move more.
uniform vec2 drift = vec2(0.0);
// Lightning behind the shade, 0 to 1.
uniform float flash = 0.0;
// How keenly the shade watches, 0 to 1. Its eyes burn hotter.
uniform float wake = 0.0;

const vec2 SHADE = vec2(0.42, 0.33);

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

float fbm(vec2 p) {
	float sum = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += noise(p) * weight;
		p = p * 2.03 + 17.1;
		weight *= 0.5;
	}
	return sum;
}

vec3 aurora(vec2 p) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float wave = fbm(vec2(p.x * 1.6 + n * 7.0 + TIME * 0.03, TIME * 0.05 + n)) - 0.5;
		float base = 0.34 - n * 0.075 + wave * 0.42;
		float up = base - p.y;
		float curtain = smoothstep(-0.015, 0.02, up) * exp(-max(up, 0.0) * 7.0);
		float rays = 0.45 + 0.55 * noise(vec2(p.x * 26.0 + wave * 18.0 + n * 9.0, TIME * 0.35));
		vec3 color = mix(vec3(0.1, 0.95, 0.62), vec3(0.45, 0.25, 0.95), clamp(up * 4.5 + n * 0.12, 0.0, 1.0));
		sum += color * curtain * rays * (0.62 - n * 0.13);
	}
	return sum;
}

// Distance to a line whose thickness goes from r1 to r2.
float limb(vec2 p, vec2 a, vec2 b, float r1, float r2) {
	float t = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
	return length(p - mix(a, b, t)) - mix(r1, r2, t);
}

vec2 horn_point(float t) {
	vec2 a = mix(vec2(0.065, -0.06), vec2(0.27, -0.03), t);
	return mix(a, mix(vec2(0.27, -0.03), vec2(0.2, -0.29), t), t);
}

// Below zero inside the shade.
float shade_distance(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float skull = length(q * vec2(1.0, 0.8)) - 0.098;
	float jaw = max(q.x * 0.9 + (p.y - 0.06) * 0.45 - 0.062, abs(p.y - 0.09) - 0.09);
	float neck = limb(q, vec2(0.0, 0.12), vec2(0.0, 0.22), 0.04, 0.085);
	// A sloping back, a round shoulder on each side, and a spike standing on it.
	float back = length((q - vec2(0.0, 0.43)) * vec2(0.62, 1.0)) - 0.29;
	float shoulder = length((q - vec2(0.3, 0.25)) * vec2(0.85, 1.0)) - 0.085;
	float spike = limb(q, vec2(0.31, 0.2), vec2(0.375, 0.06), 0.032, 0.002);
	float shoulders = min(min(neck, back), min(shoulder, spike));
	float horn = 1.0;
	for (int i = 0; i < 8; i++) {
		float t = float(i) / 8.0;
		float u = t + 0.125;
		horn = min(horn, limb(q, horn_point(t), horn_point(u), mix(0.036, 0.004, t), mix(0.036, 0.004, u)));
	}
	return min(min(skull, jaw), min(shoulders, horn));
}

float ridge(float x, float scale, float seed) {
	float n = noise(vec2(x * scale, seed));
	n = 1.0 - abs(n * 2.0 - 1.0);
	return n * 0.7 + noise(vec2(x * scale * 3.1, seed + 4.0)) * 0.22 + noise(vec2(x * scale * 9.0, seed + 9.0)) * 0.08;
}

void mountain(inout vec3 color, vec2 p, float top, float height, float scale, float seed, vec3 rock, vec3 snow) {
	float line = top + height * (1.0 - ridge(p.x, scale, seed));
	float depth = p.y - line;
	if (depth > 0.0) {
		float cap = step(depth, 0.035 + 0.05 * noise(p * vec2(34.0, 12.0)));
		float lit = step(0.5, noise(vec2(p.x * scale * 7.0 + depth * 9.0, seed + 2.0)));
		color = mix(rock, snow, cap * (0.35 + 0.5 * lit));
	}
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x / size.y, UV.y);
	vec3 mist = vec3(0.16, 0.42, 0.5);

	vec2 far = p + drift * 0.012;
	vec3 color = mix(vec3(0.012, 0.018, 0.055), vec3(0.05, 0.17, 0.24), smoothstep(0.0, 0.75, p.y));
	vec2 grid = floor(far * 95.0);
	float star = step(0.986, hash(grid)) * step(length(fract(far * 95.0) - 0.5), 0.42);
	color += star * (0.35 + 0.65 * sin(TIME * (0.8 + hash(grid + 3.0) * 2.0) + hash(grid) * 60.0) * 0.5 + 0.2) * (1.0 - p.y);
	color += aurora(far);

	// Cold light behind the shade, so its outline reads.
	vec2 s = p - SHADE + drift * 0.02;
	s.y += sin(TIME * 0.45) * 0.006;
	float halo = exp(-length(s * vec2(0.8, 1.0)) * 3.6);
	color += vec3(0.12, 0.5, 0.58) * halo * (0.95 + flash * 2.2);
	color += vec3(0.6, 0.8, 1.0) * flash * 0.22;

	// A hard edge, cut in the same pixels as the mountains. Only the fur below the neck stirs.
	vec2 stir = vec2(fbm(s * 9.0 + vec2(0.0, TIME * 0.12)) - 0.5, 0.0) * 0.02 * smoothstep(0.1, 0.3, s.y);
	float d = shade_distance(s + stir);
	// How far the shade reaches above this point: little of it means an edge the sky lights.
	float above = shade_distance(s + stir - vec2(0.0, 0.011));
	float higher = shade_distance(s + stir - vec2(0.0, 0.026));
	vec3 dark = mix(vec3(0.008, 0.02, 0.04), mist * 0.55, smoothstep(0.2, 0.5, s.y));
	vec3 rim = vec3(0.1, 0.5, 0.52) * (0.8 + flash * 1.6);
	dark += rim * step(0.0, above) + rim * 0.35 * step(0.0, higher);
	color = mix(color, dark, step(d, 0.0));

	// Eyes open slowly, burn, and now and then blink.
	float blink = smoothstep(0.0, 0.06, abs(fract(TIME / 7.3) - 0.5));
	vec2 e = vec2(abs(s.x) - 0.041, s.y - 0.012);
	e.y += e.x * 0.42;
	float eye = length(e * vec2(1.0, 2.6 / max(blink, 0.08)));
	float burn = 0.85 + 0.15 * sin(TIME * 5.0) * noise(vec2(TIME * 3.0, 1.0));
	color += vec3(0.35, 1.0, 0.95) * exp(-eye * mix(42.0, 24.0, wake)) * (0.8 + wake * 0.5) * burn * blink;
	color = mix(color, vec3(0.88, 1.0, 1.0), step(eye, 0.019) * blink);

	mountain(color, p + drift * vec2(0.03, 0.01), 0.5, 0.26, 2.3, 3.7, vec3(0.045, 0.13, 0.19), vec3(0.3, 0.55, 0.62));
	color = mix(color, mist, smoothstep(0.52, 0.8, p.y) * (0.35 + 0.65 * fbm(vec2(p.x * 2.4 - TIME * 0.045, p.y * 7.0))) * 0.95);
	mountain(color, p + drift * vec2(0.05, 0.015), 0.68, 0.2, 3.4, 11.3, vec3(0.022, 0.07, 0.11), vec3(0.16, 0.34, 0.42));
	color = mix(color, mist * 1.15, smoothstep(0.66, 0.95, p.y) * fbm(vec2(p.x * 3.0 + TIME * 0.07, p.y * 8.0 + 5.0)) * 0.95);

	// Ledge for the viking. Flat from x 0.26 to 0.7 at y 0.86, matching title.gd.
	float ledge = 0.86 + smoothstep(0.26, 0.05, p.x) * 0.5 + (noise(vec2(p.x * 40.0, 2.0)) - 0.5) * 0.012 * step(p.x, 0.36);
	float left = 0.965 + noise(vec2(p.x * 7.0, 8.0)) * 0.045;
	float ground = p.y - min(ledge, left);
	if (ground > 0.0) {
		vec3 stone = mix(vec3(0.012, 0.022, 0.04), vec3(0.03, 0.055, 0.08), noise(p * vec2(16.0, 34.0)));
		color = mix(stone, vec3(0.55, 0.75, 0.82), step(ground, 0.007 + 0.008 * noise(vec2(p.x * 50.0, 1.0))));
	}

	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float scale = 26.0 - n * 5.5;
		vec2 fall = (p + drift * (0.02 + n * 0.02)) * scale;
		fall += vec2(TIME * (0.9 + n * 0.45) + sin(TIME * 0.5 + p.y * 5.0 + n) * 0.6, -TIME * (1.6 + n * 0.7));
		vec2 cell = floor(fall);
		vec2 spot = vec2(hash(cell + n * 31.0), hash(cell + n * 17.0 + 5.0)) * 0.7 + 0.15;
		float flake = step(length(fract(fall) - spot), 0.045 + n * 0.012) * step(0.55, hash(cell + 9.0 + n));
		color = mix(color, vec3(0.85, 0.95, 1.0), flake * (0.35 + n * 0.13));
	}

	// Darken the left side for the menu, and the corners.
	color *= mix(0.42, 1.0, smoothstep(-0.75, 0.02, p.x));
	color *= 1.0 - 0.35 * dot(UV - 0.5, UV - 0.5) * 2.0;
	COLOR = vec4(color, 1.0);
}
