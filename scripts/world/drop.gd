class_name Drop
extends Node2D
## Loot on the ground. It pops out, bounces, and flies to a nearby player.

const POP_TIME := 0.45
const BOUNCE_TIME := 0.2
## It starts slowly and speeds up, as if pulled in.
const PULL_START := 160.0
const PULL_GAIN := 2600.0
const PULL_MAX := 950.0
## Prizes shown one after another climb this scale, in semitones (HoardView, DealtCard).
const SCALE: Array[int] = [0, 2, 4, 7, 9, 12]


var loot: Loot
var ground: Vector2
var _level: Level
var _from: Vector2
var _landing: Vector2
var _age := 0.0
## Whether he was told why it stays on the ground.
var _told := false
var _pull := PULL_START


## `wait` holds it back, so a pile comes out one by one.
static func create(level: Level, p_loot: Loot, from: Vector2, landing: Vector2, wait: float = 0.0) -> Drop:
	var drop := Drop.new()
	drop._level = level
	drop.loot = p_loot
	drop._from = from
	drop._landing = landing
	drop.ground = from
	drop.position = Iso.to_screen(from)
	drop.material = Iso.glow()
	drop._age = -wait
	drop.visible = wait <= 0.0
	return drop


func _process(delta: float) -> void:
	if _age < POP_TIME and _age + delta >= POP_TIME:
		_level.sound(&"drop_rare", _landing)
	_age += delta
	if _age < 0.0:
		return
	visible = true
	if _age < POP_TIME:
		ground = _from.lerp(_landing, _age / POP_TIME)
	elif _wanted():
		var player := _level.player
		var distance := ground.distance_to(player.ground)
		if distance < player.pickup_range:
			_pull = minf(PULL_MAX, _pull + PULL_GAIN * delta)
			ground = ground.move_toward(player.ground, _pull * delta)
			if distance < 22.0:
				_take()
		else:
			_pull = PULL_START
	elif not _told and ground.distance_to(_level.player.ground) < 22.0 and _level.player.inventory.why_left(loot) != "":
		# He stands on it and it stays: said once why.
		_told = true
		_level.message.emit(_level.player.inventory.why_left(loot), Color(1.0, 0.5, 0.4))
	position = Iso.to_screen(ground)
	queue_redraw()


func _draw() -> void:
	var color := loot.color()
	var progress := minf(1.0, _age / POP_TIME)
	var bounce := clampf((_age - POP_TIME) / BOUNCE_TIME, 0.0, 1.0)
	var lift := Vector2(0, -10.0 - sin(progress * PI) * 70.0 - sin(bounce * PI) * 14.0)
	if progress >= 1.0:
		var pulse := 0.75 + sin(_age * 4.0) * 0.25
		draw_rect(Rect2(-9, -230, 18, 230), Color(color, 0.12 * pulse))
		draw_rect(Rect2(-3, -230, 6, 230), Color(color, 0.45 * pulse))
		draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
		draw_arc(Vector2.ZERO, 24.0 * pulse, 0.0, TAU, 32, color, 3.0)
		draw_set_transform(Vector2.ZERO)
	if loot.kind == Loot.Kind.RUNE:
		ItemArt.draw_rune(self, Rect2(lift - Vector2(13, 13), Vector2(26, 26)), loot.rune)
	else:
		ItemArt.draw_artifact(self, Rect2(lift - Vector2(16, 18), Vector2(30, 30)), loot.artifact)
	if progress >= 1.0:
		_draw_label(lift + Vector2(0, -20), color)


## What would not serve him is not drawn to him: it lies there until it would.
func _wanted() -> bool:
	return not _level.player.is_dead() and _level.player.inventory.why_left(loot) == ""


func _take() -> void:
	_level.message.emit(_level.player.inventory.take_found(loot), loot.color())
	_level.player.bump()
	_level.add_effect(Sparks.create(_level.player.position, Vector2(0, -40), Vector2.ZERO, loot.color(), 0.6))
	Sound.play(&"pickup_rare")
	_level.add_effect(Burst.create(_level.player.ground, 60.0, loot.color()))
	queue_free()


func _draw_label(at: Vector2, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(loot.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var box := Rect2(at - Vector2(width / 2.0 + 6, 14), Vector2(width + 12, 19))
	draw_rect(box, Color(0.02, 0.02, 0.04, 0.8))
	draw_rect(box, Color(color, 0.6), false, 1.0)
	draw_string(font, box.position + Vector2(6, 14), loot.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)
