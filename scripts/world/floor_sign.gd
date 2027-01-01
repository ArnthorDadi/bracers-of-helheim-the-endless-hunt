class_name FloorSign
extends Node2D
## The keys for something, laid on the floor as paper cut-outs where he first needs them, as in The Binding of Isaac:
## nothing stops, and nothing is in the way.

const CAP := 46.0
const GAP := 8.0
const FADE := 0.7
## How much flatter than it is wide: it lies on the floor.
const FLAT := 0.62
const PAPER := Color(0.93, 0.89, 0.78)
const SHADOW := Color(0, 0, 0, 0.45)

var which: StringName
var _fading := false


static func create(p_which: StringName, ground: Vector2) -> FloorSign:
	var laid := FloorSign.new()
	laid.which = p_which
	laid.position = Iso.to_screen(ground)
	# On the floor, under everyone who stands on it.
	laid.z_index = -4
	laid.material = CutOut.unlit()
	return laid


## The keys it shows, and the word under them.
func keys() -> Array[String]:
	if which == &"move":
		return [Keys.name_of(&"move_up", true), Keys.name_of(&"move_left", true), Keys.name_of(&"move_down", true), Keys.name_of(&"move_right", true)]
	return [Keys.name_of(&"dodge", true)]


func word() -> String:
	return "Move" if which == &"move" else "Dodge"


## He has done it.
func fade() -> void:
	if _fading:
		return
	_fading = true
	var going := create_tween()
	going.tween_property(self, "modulate:a", 0.0, FADE)
	going.tween_callback(queue_free)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLAT))
	var named := keys()
	if named.size() == 4:
		# As they lie on a keyboard: one above three.
		_cap(named[0], Vector2(0, -(CAP + GAP)))
		for i: int in 3:
			_cap(named[i + 1], Vector2((i - 1) * (CAP + GAP), 0))
	else:
		_cap(named[0], Vector2(0, -(CAP + GAP) / 2.0))
	var font := ThemeDB.fallback_font
	var said := word().to_upper()
	var wide := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LEAD).x
	draw_string(font, Vector2(-wide / 2.0, CAP / 2.0 + GAP + TypeScale.LEAD + 4.0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LEAD, Color(PAPER, 0.85))


## One key: a sheet of paper with the letter in ink, as wide as its name needs.
func _cap(named: String, middle: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(named, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LEAD).x
	var sheet := Rect2(middle - Vector2(maxf(CAP, wide + 22.0), CAP) / 2.0, Vector2(maxf(CAP, wide + 22.0), CAP))
	draw_rect(Rect2(sheet.position + Vector2(3, 5), sheet.size), SHADOW)
	draw_rect(sheet, PAPER)
	draw_rect(sheet.grow(-3.0), Palette.INK, false, 2.0)
	draw_string(font, Vector2(middle.x - wide / 2.0, middle.y + TypeScale.LEAD * 0.36), named, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LEAD, Palette.INK)
