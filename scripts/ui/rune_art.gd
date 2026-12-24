class_name RuneArt
extends RefCounted
## Small pixel pictures of runes and other items, which show what they do.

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
	# A bolt of lightning.
	&"storm": [
		"......wwww..", ".....wooo...", "....wooo....", "...wooo.....", "..wooooooo..", "..dddwooo...",
		".....wooo...", "....wooo....", "...wooo.....", "...woo......", "...wo.......", "...d........"],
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
	# Out and back again.
	&"recall": [
		"............", "...oooooo...", "..oooooooo..", ".........oo.", "..........oo", "...w......oo",
		"..ww......oo", ".wwwwwwwwoo.", "wwwwwwwwwo..", ".www........", "..ww........", "...w........"],
	# A spear through two rings.
	&"fang": [
		"............", "...oo...oo..", "..o..o.o..o.", "..o..o.o..o.", "..o..o.o..ow", "wwwwwwwwwwww",
		"wwwwwwwwwwww", "..o..o.o..ow", "..o..o.o..o.", "..o..o.o..o.", "...oo...oo..", "............"],
	# One blow, two rings on the ground.
	&"echo": [
		".....ww.....", ".....ww.....", "...wwwwww...", "....wwww....", ".....ww.....", "...oooooo...",
		"..o......o..", "...oooooo...", ".dd......dd.", "d..........d", ".dd......dd.", "...dddddd..."],
	# A weight with a ring on top.
	&"weight": [
		"....wwww....", "...ww..ww...", "...ww..ww...", "....wwww....", "..oooooooo..", "..oooooooo..",
		".oooooooooo.", ".oooooooooo.", ".oooooooooo.", "oooooooooooo", "dddddddddddd", "............"],
	# Icicles.
	&"rime": [
		"wwwwwwwwwwww", "oooooooooooo", "owoo.owo.owo", "owoo.owo.owo", "owoo.owo.owo", ".wo..owo..w.",
		".wo..owo..w.", ".wo...w...w.", "..o...w.....", "......w.....", "......w.....", "............"],
	# A drop of blood.
	&"oath": [
		".....oo.....", ".....oo.....", "....oooo....", "....oooo....", "...oooooo...", "..oowooooo..",
		"..owwooooo..", ".oowwoooooo.", ".oowooooooo.", ".ooooooooodo", "..ooooooddo.", "....oooo...."],
	# An eye.
	&"eye": [
		"............", "............", "...oooooo...", ".oowwwwwwoo.", "oowwwddwwwoo", "owwwddddwwwo",
		"owwwddddwwwo", "oowwwddwwwoo", ".oowwwwwwoo.", "...oooooo...", "............", "............"],
	# A dark hole that draws all in.
	&"maw": [
		"w..........w", ".w........w.", "..w.oooo.w..", "...oddddo...", "..oddddddo..", "..oddddddo..",
		"..oddddddo..", "..oddddddo..", "...oddddo...", "..w.oooo.w..", ".w........w.", "w..........w"],
	# Fire on the ground.
	&"pyre": [
		"............", ".....o......", "....oo......", "....ooo..o..", "..o.owo.oo..", "..ooowwooo..",
		".oowwwwwwoo.", ".owwwwwwwwo.", ".oowwwwwwoo.", "dddddddddddd", "dddddddddddd", "............"],
	# A spool of thread.
	&"thread": [
		"............", "..ssssssss..", "..ssssssss..", "...owoooo...", "...oowooo...", "...dddddd...",
		"...owoooo.o.", "...oowooo..o", "...dddddd..o", "..sssssssso.", "..ssssssss..", "............"],
	# An awl: a round handle and a spike, point down.
	&"awl": [
		"............", "....dddd....", "...dooood...", "...dowood...", "...dooood...", "....dddd....",
		".....ww.....", ".....ww.....", ".....wo.....", ".....wo.....", ".....w......", "............"],
	# A glowing coal.
	&"coal": [
		"............", "............", "....dddd....", "..ddooddd...", ".ddowwodddd.", ".dowwwoodod.",
		".doowoddood.", ".ddoodddwod.", ".dddoddoood.", "..ddddddod..", "...ddddd....", "............"],
	# An arm guard.
	&"cuff": [
		"............", "wwwwwwwwwwww", "wooooooooood", ".wddddddddd.", ".wooooooood.", ".wooowwoood.",
		".wooowwoood.", ".wooooooood.", "..wddddddd..", "..wooooood..", "..wwwwwwww..", "............"],
	# A horned helmet.
	&"helm": [
		"............", ".w........w.", "w..oooooo..w", "ww.wooooo.ww", ".wwwooooowd.", "..owoooood..",
		"..oooooood..", "..ddddddd...", "..o.dd.od...", "..o.dd.od...", "....dd......", "............"],
	# A mail shirt.
	&"mail": [
		"............", "..oo....oo..", ".wooo..oood.", "woooooooooo.", "wo.owowoo.od", "...wowowo...",
		"...owowoo...", "...wowowo...", "...owowoo...", "...wowowd...", "...oddddd...", "............"],
	# A pair of boots.
	&"boots": [
		"............", ".www..www...", ".ood..ood...", ".ood..ood...", ".ood..ood...", ".ood..ood...",
		".oood.oood..", ".oooodooood.", ".oooodooood.", ".dddddddddd.", "............", "............"],
	# A bolt.
	&"flash": [
		"......oowo..", ".....oowo...", "....oowo....", "...oowo.....", "..ooowwooo..", "..ddowwood..",
		".....owoo...", "....owoo....", "...owoo.....", "..owod......", "..ood.......", "..d........."],
}

static var _textures: Dictionary[StringName, ImageTexture] = {}


static func texture(rune: Rune) -> ImageTexture:
	return picture(rune.id, rune.color)


static func picture(id: StringName, color: Color) -> ImageTexture:
	var key := StringName(String(id) + color.to_html())
	if not _textures.has(key):
		_textures[key] = _paint(PICTURES[id], color)
	return _textures[key]


static func _paint(rows: Array, color: Color) -> ImageTexture:
	var colors := {"o": color, "w": color.lerp(Color.WHITE, 0.75), "d": color.darkened(0.5), "s": Color(0.62, 0.42, 0.26)}
	var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in SIDE:
		for x: int in SIDE:
			if colors.has(rows[y][x]):
				image.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(image)
