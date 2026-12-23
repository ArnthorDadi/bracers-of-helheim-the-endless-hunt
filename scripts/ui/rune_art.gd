class_name RuneArt
extends RefCounted
## Small pixel pictures that show what a rune does.

const SIDE := 12
## o is the rune's color, w is light, d is dark, s is wood.
const PICTURES := {
	# A hammer.
	&"mjolnir": [
		"............", "..wwwwwwww..", ".wooooooood.", ".wooooooood.", ".wooooooood.", "..dddddddd..",
		".....ss.....", ".....ss.....", ".....ss.....", ".....ss.....", ".....ss.....", "............"],
	# A blow that splits the ground.
	&"jotunn": [
		"....oooo....", "....oooo....", "....oooo....", "..oooooooo..", "...oooooo...", "....oooo....",
		".....oo.....", "............", "wwww....wwww", "dddww..wwddd", "ddddd..ddddd", "............"],
	# A snowflake.
	&"nifl": [
		".....ww.....", ".o...ww...o.", "..o..ww..o..", "...o.ww.o...", "....oooo....", "wwwwowwowwww",
		"wwwwowwowwww", "....oooo....", "...o.ww.o...", "..o..ww..o..", ".o...ww...o.", ".....ww....."],
	# One way becomes three.
	&"splinter": [
		"oooo.ww.oooo", "oo..wwww..oo", "o.o.wwww.o.o", "o..o.ww.o..o", "....owwo....", ".....ww.....",
		".....ww.....", ".....ww.....", ".....dd.....", ".....dd.....", ".....dd.....", "............"],
	# Something that bounces on.
	&"leap": [
		"............", ".......ooooo", "..........oo", "..ooo....o.o", ".o...o..o..o", "o.....oo...o",
		"o.....oo....", "............", "ww...wwww...", "dd...dddd...", "............", "............"],
	# Arrows out to all sides.
	&"reach": [
		".....oo.....", "....oooo....", "...oooooo...", "............", "..o..ww..o..", ".oo.wwww.oo.",
		".oo.wwww.oo.", "..o..ww..o..", "............", "...oooooo...", "....oooo....", ".....oo....."],
	# Fast forward.
	&"haste": [
		"............", ".ww...oo....", "..ww...oo...", "...ww...oo..", "....ww...oo.", ".....ww...oo",
		".....ww...oo", "....ww...oo.", "...ww...oo..", "..ww...oo...", ".ww...oo....", "............"],
	# A flame.
	&"ember": [
		".....o......", ".....oo.....", "....ooo..o..", "...oooo.oo..", "..ooooooooo.", "..ooowooooo.",
		".oooowwoooo.", ".ooowwwwooo.", ".ooowwwwooo.", "..oowwwwoo..", "...oowwoo...", "............"],
}

static var _textures: Dictionary[StringName, ImageTexture] = {}


static func texture(rune: Rune) -> ImageTexture:
	if not _textures.has(rune.id):
		_textures[rune.id] = _paint(PICTURES[rune.id], rune.color)
	return _textures[rune.id]


static func _paint(rows: Array, color: Color) -> ImageTexture:
	var colors := {"o": color, "w": color.lerp(Color.WHITE, 0.75), "d": color.darkened(0.5), "s": Color(0.62, 0.42, 0.26)}
	var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in SIDE:
		for x: int in SIDE:
			if colors.has(rows[y][x]):
				image.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(image)
