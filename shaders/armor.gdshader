shader_type canvas_item;
// Paints a worn piece of armor over the pixels of the viking it covers.

// 0 helmet, 1 chest, 2 boots. The same as Armor.Slot.
uniform int slot = 0;
// Seen from behind.
uniform bool back = false;
// See-through when nothing is worn.
uniform vec4 metal : source_color = vec4(0.0);

const int FRAME = 32;

// The tint of the whole body, such as the red flash of a hit.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 skin = texture(TEXTURE, UV);
	ivec2 at = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	int x = at.x % FRAME;
	int y = at.y % FRAME;
	float shade = 0.0;
	if (slot == 0 && x >= 14 && x <= 19 && y >= 5 && y <= 11) {
		if (back) {
			// The whole cap, with a ridge down the middle.
			shade = y == 11 ? 0.65 : (x == 16 ? 1.15 : 0.85);
		} else if (y <= 7) {
			// A cap with a guard for the nose and one for the cheek. The horns and eyes stay.
			shade = y == 5 ? 1.15 : (y == 7 ? 0.65 : 0.9);
		} else if (x == 17 || x == 14) {
			shade = y <= 10 ? 0.8 : 0.0;
		}
	} else if (slot == 1 && skin.r > 0.6 && skin.b < 0.5) {
		// Rings of mail where the tunic was.
		shade = (at.x + at.y) % 2 == 0 ? 1.0 : 0.72;
	} else if (slot == 2 && y >= 25) {
		// The lowest four pixels of each foot, also when it is lifted.
		bool foot = y + 4 >= FRAME || texture(TEXTURE, UV + vec2(0.0, 4.0 * TEXTURE_PIXEL_SIZE.y)).a < 0.2;
		bool rim = foot && y + 3 < FRAME && texture(TEXTURE, UV + vec2(0.0, 3.0 * TEXTURE_PIXEL_SIZE.y)).a >= 0.2;
		shade = foot ? (rim ? 1.15 : 0.75) : 0.0;
	}
	if (metal.a > 0.0 && shade > 0.0 && skin.a > 0.2) {
		COLOR.rgb = metal.rgb * shade * tint.rgb;
	}
}
