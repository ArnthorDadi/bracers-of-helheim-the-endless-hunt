extends SceneTree
## Cuts the hunter out of paper: one picture for each of his pieces, in assets/sprites/hunter/. VikingBody pins them
## together and moves them. Each is drawn here as corners, a colour and strokes of a marker, in the numbers of the whole
## figure standing with his feet at 0, 0 and his hood near -296. A picture is a square with the piece's pin in its middle,
## so a piece needs no numbers of its own: where the pins are stands in VikingBody.PINS.
## The bracer is two pieces: the glow is white, to take the colour of his skill, and the rims lie over it.
## Run, in a window, for a headless run draws nothing: godot --script tools/make_hunter_pieces.gd

const FOLDER := "res://assets/sprites/hunter/"
const INK := "17141c"
const PAGE := "f3ead6"
const RED := "d22f33"
const RED_DARK := "8f1722"
const CLOAK := "39435a"
const CLOAK_DARK := "242b3c"
const CLOAK_LIT := "5b6885"
const TUNIC := "8f7356"
const TUNIC_DARK := "5d4633"
const SKIN := "e0aa86"
const WRAP := "cbbb9b"
## How far a cut strays from the line, and how often it does: scissors in a hand, not a machine.
const STRAY := 1.2
const SNIP := 22.0

## Every piece: a list of [corners, colour, width of the ink around it, strokes], a stroke being [points, colour, width].
const PIECES: Dictionary[StringName, Array] = {
	&"cloak": [[[-26,-222, 26,-222, 36,-150, 50,-66, 36,-82, 26,-46, 10,-84, -10,-56, -22,-34, -34,-78, -58,-52, -46,-140], CLOAK, 3.4,
		[[[-34,-170,-40,-84], CLOAK_DARK, 4], [[-20,-120,-24,-60], CLOAK_DARK, 4], [[34,-120,38,-92], CLOAK_DARK, 4], [[-42,-130,-50,-76], CLOAK_LIT, 3]]]],
	&"cloak_back": [[[-26,-220, 24,-220, 34,-170, 38,-120, 50,-54, 34,-72, 22,-36, 6,-66, -8,-28, -22,-64, -44,-40, -38,-110, -34,-170], CLOAK, 3.4,
		[[[-18,-200,-26,-84], CLOAK_DARK, 4], [[2,-206,-2,-80], CLOAK_DARK, 4], [[18,-196,26,-88], CLOAK_DARK, 4], [[-28,-180,-34,-90], CLOAK_LIT, 3], [[10,-150,12,-90], CLOAK_LIT, 3]]]],
	&"scarf_a": [[[0,-238, -44,-245, -82,-236, -82,-207, -46,-216, 0,-212], RED, 3.4, [[[-14,-230,-50,-229,-78,-232], RED_DARK, 4], [[-20,-219,-66,-216], RED_DARK, 3]]]],
	&"scarf_b": [[[-70,-236, -104,-250, -140,-236, -122,-228, -146,-210, -108,-216, -72,-206], RED, 3.4, [[[-78,-229,-104,-236,-124,-235], RED_DARK, 4]]]],
	&"arm_upper": [[[-26,-212, -12,-208, -22,-174, -30,-162, -42,-168, -38,-186], TUNIC, 3.4, [[[-32,-186,-24,-184], TUNIC_DARK, 3]]]],
	&"arm_fore": [[[-46,-134, -35,-130, -34,-116, -41,-106, -51,-113], SKIN, 3.4, [[[-42,-118,-41,-110], "a56a4a", 2.4]]]],
	&"bracer": [[[-43,-183, -20,-176, -30,-125, -53,-131], "ffffff", 3.4, []]],
	&"bracer_rims": [[[-43,-183, -20,-176, -21,-170, -44,-177], "d7e2ea", 2.4, []], [[-51,-138, -28,-132, -30,-125, -53,-131], "d7e2ea", 2.4, []],
		[[-34,-169, -30,-168, -37,-139, -41,-140], "ffffff", 0.0, []]],
	&"far_upper": [[[14,-212, 28,-210, 40,-166, 36,-156, 26,-158, 14,-188], "7a614a", 3.4, []]],
	&"far_fore": [[[31,-122, 42,-124, 44,-106, 38,-97, 31,-104], SKIN, 3.4, []],
		[[27,-164, 40,-166, 43,-121, 30,-117], "8a6f55", 3.4, [[[29,-150,40,-154], "4f3b2b", 3], [[30,-138,41,-142], "4f3b2b", 3], [[31,-128,41,-131], "4f3b2b", 3]]]],
	&"thigh": [[[-20,-130, 5,-130, -4,-70, -11,-62, -22,-64], "5c5561", 3.4, [[[-13,-118,-16,-84], "3b3540", 3]]]],
	&"shin": [[[-25,-74, -6,-74, -10,-12, 6,-4, 6,3, -27,3, -24,-40], "5c5561", 3.4,
		[[[-23,-56,-8,-60], WRAP, 6], [[-22,-44,-9,-48], WRAP, 6], [[-23,-32,-10,-36], WRAP, 6], [[-24,-20,-11,-24], WRAP, 6]]]],
	&"far_thigh": [[[1,-130, 21,-130, 26,-70, 22,-62, 12,-62], "4c4650", 3.4, []]],
	&"far_shin": [[[11,-74, 27,-74, 26,-12, 44,-4, 44,3, 12,3, 13,-40], "4c4650", 3.4,
		[[[14,-56,25,-60], "b5a486", 6], [[14,-44,25,-48], "b5a486", 6], [[14,-32,25,-36], "b5a486", 6], [[14,-20,25,-24], "b5a486", 6]]]],
	&"torso": [[[-22,-216, 20,-216, 22,-186, 13,-150, 22,-108, 10,-116, 2,-100, -8,-114, -24,-104, -14,-150], TUNIC, 3.4,
		[[[-6,-208,4,-160], TUNIC_DARK, 3], [[14,-196,8,-166], TUNIC_DARK, 3], [[-10,-136,-14,-116], TUNIC_DARK, 3], [[6,-136,8,-120], TUNIC_DARK, 3]]],
		[[-16,-158, 15,-158, 16,-145, -16,-145], "4a2f20", 3.4, [[[-3,-154,4,-154,4,-149,-3,-149,-3,-154], "e8b84a", 3]]],
		[[-13,-144, -6,-144, -9,-128], PAGE, 2.6, []], [[-4,-144, 3,-144, 0,-130], PAGE, 2.6, []]],
	&"knot": [[[-22,-230, 20,-232, 27,-220, 12,-206, -8,-205, -26,-214], RED, 3.4, [[[-16,-222,4,-216,20,-222], RED_DARK, 4]]]],
	&"head": [[[-13,-226, -18,-252, -13,-276, -2,-292, 7,-296, 16,-284, 21,-262, 19,-230], "4a5670", 3.4, [[[-11,-240,-12,-262,-6,-278], "6d7c9c", 3]]],
		[[-4,-228, -8,-250, -3,-268, 7,-279, 15,-266, 17,-246, 15,-228], INK, 1.0, []],
		[[-3,-244, 16,-244, 15,-228, -2,-228], "b98263", 1.6, [[[2,-236,8,-234,14,-239], INK, 2.6]]]],
	&"head_back": [[[-13,-226, -18,-252, -13,-276, -2,-292, 7,-296, 16,-284, 21,-262, 19,-230], "4a5670", 3.4,
		[[[4,-290,2,-262,4,-236], "2d3548", 3], [[-10,-240,-12,-262,-6,-278], "6d7c9c", 3], [[13,-274,14,-244], "2d3548", 3]]]],
	&"eyes": [[[-3,-255, 5,-250, 4,-246, -2,-248], "f4fbff", 0.0, []], [[16,-256, 9,-250, 10,-246, 15,-249], "f4fbff", 0.0, []]],
}
## The surface of the card: the marker's strokes, fibres, a mottled face, and each piece a little raised: lit along the
## edge that faces the light, up to the left, and shaded along the other. Never on the ink.
const MARKER := """shader_type canvas_item;
float hash(vec2 p) { p = fract(p * vec2(123.3, 456.2)); p += dot(p, p + 45.3); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float inked(vec4 c) { return 1.0 - smoothstep(0.08, 0.17, dot(c.rgb, vec3(0.3, 0.59, 0.11)) * c.a); }
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 own = COLOR;
	float dry = 1.0 - inked(own);
	float stroke = noise(vec2(p.x + p.y * 0.8, (p.y - p.x * 0.8) * 0.12) * vec2(0.35, 0.5));
	float mottle = noise(p / 9.0) * 0.6 + noise(p / 3.5 + 20.0) * 0.4;
	float fibre = smoothstep(0.76, 0.9, noise(vec2(p.x * 0.16 - p.y * 0.05, p.y * 0.62 + p.x * 0.12) + 7.0));
	float thread = smoothstep(0.78, 0.92, noise(vec2(p.x * 0.6 + p.y * 0.2, p.y * 0.13) + 31.0));
	vec3 card = own.rgb * (0.80 + 0.24 * stroke + 0.16 * mottle);
	card += (0.13 * fibre - 0.10 * thread) * (0.35 + own.rgb);
	card += (hash(floor(p / 1.5)) - 0.5) * 0.07;
	vec2 d = TEXTURE_PIXEL_SIZE * 2.2;
	float lit = inked(texture(TEXTURE, UV - d));
	float shaded = inked(texture(TEXTURE, UV + d));
	card = mix(card, card * 1.25 + 0.1, lit * 0.75);
	card = mix(card, card * 0.66, shaded * (1.0 - lit) * 0.8);
	COLOR.rgb = mix(own.rgb + (hash(floor(p / 1.5)) - 0.5) * 0.03, card, dry);
}"""

var _dice := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	_cut_all.call_deferred()


func _cut_all() -> void:
	var marker := Shader.new()
	marker.code = MARKER
	for piece: StringName in PIECES:
		# The same hand every time: a piece stays as it is when another is changed.
		_dice.seed = hash(String(piece))
		await _cut(piece, marker)
	print("cut %d pieces" % PIECES.size())
	quit()


func _cut(piece: StringName, marker: Shader) -> void:
	var pin: Vector2 = VikingBody.PINS[piece]
	var reach := 0.0
	for part: Array in PIECES[piece]:
		for at: Vector2 in _points(part[0]):
			reach = maxf(reach, maxf(absf(at.x - pin.x), absf(at.y - pin.y)))
	var side := int(ceilf(reach + 6.0)) * 2
	var drawn := await _photo(side, func(on: Node2D) -> void: _draw_piece(on, piece, pin), null)
	var made := drawn
	# The glow stays pure, or its colour would be off.
	if not String(piece).begins_with("bracer") and piece != &"eyes":
		# Held here: drawn from inside the call alone, it would be gone before it is seen.
		var picture := ImageTexture.create_from_image(drawn)
		made = await _photo(side, func(on: Node2D) -> void: on.draw_texture(picture, -Vector2(side, side) / 2.0), marker)
	made.save_png(FOLDER + piece + ".png")


## What `paint` draws around the middle of a square, on nothing.
func _photo(side: int, paint: Callable, shader: Shader) -> Image:
	var view := SubViewport.new()
	view.size = Vector2i(side, side)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var on := Node2D.new()
	on.position = Vector2(side, side) / 2.0
	on.draw.connect(paint.bind(on))
	if shader != null:
		on.material = ShaderMaterial.new()
		(on.material as ShaderMaterial).shader = shader
	view.add_child(on)
	root.add_child(view)
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var image := view.get_texture().get_image()
	view.queue_free()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _draw_piece(on: Node2D, piece: StringName, pin: Vector2) -> void:
	for part: Array in PIECES[piece]:
		var shape := _snipped(_points(part[0]), pin)
		on.draw_colored_polygon(shape, Color(part[1]))
		if part[2] > 0.0:
			var ring := shape.duplicate()
			ring.append(shape[0])
			ring.append(shape[1])
			on.draw_polyline(ring, Color(INK), part[2], true)
		for stroke: Array in part[3]:
			var line := PackedVector2Array()
			for at: Vector2 in _points(stroke[0]):
				line.append(at - pin)
			on.draw_polyline(line, Color(stroke[1]), stroke[2], true)


func _points(numbers: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in range(0, numbers.size(), 2):
		points.append(Vector2(numbers[i], numbers[i + 1]))
	return points


func _snipped(corners: PackedVector2Array, pin: Vector2) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in corners.size():
		var next := corners[(i + 1) % corners.size()]
		var snips := maxi(1, int(corners[i].distance_to(next) / SNIP))
		for snip: int in snips:
			made.append(corners[i].lerp(next, float(snip) / snips) + Vector2(_dice.randf_range(-STRAY, STRAY), _dice.randf_range(-STRAY, STRAY)) - pin)
	return made
