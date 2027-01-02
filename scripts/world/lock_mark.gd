class_name LockMark
extends Node2D
## A mark on the floor under the enemy his next ranged attack will fly at: four hooks that close around it and turn.

const HOOKS := 4
const GLIDE := 22.0
const FADE := 9.0

var player: Player
var _on: Draugr = null
var _at := Vector2.ZERO
var _wide := 30.0
var _age := 0.0
var _close := 0.0
var _color := Color.WHITE


func _init() -> void:
	z_index = -1
	material = Iso.glow()
	modulate.a = 0.0


func _process(delta: float) -> void:
	_age += delta
	var next := player.casting.locked()
	if next != null:
		_color = player.casting.skills[0].rune.color.lightened(0.35)
		if next != _on or modulate.a <= 0.0:
			_close = 0.0
			if modulate.a <= 0.0:
				_at = next.ground
		_at = _at.lerp(next.ground, 1.0 - exp(-GLIDE * delta))
		_wide = next.radius * 1.5 + 8.0
	_on = next
	_close = minf(1.0, _close + delta * 7.0)
	modulate.a = move_toward(modulate.a, 0.0 if next == null else 1.0, delta * FADE)
	visible = modulate.a > 0.0
	position = Iso.to_screen(_at - player.ground)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	var wide := _wide * lerpf(1.7, 1.0, _close)
	for i: int in HOOKS:
		var from := _age * 0.9 + TAU * i / HOOKS
		draw_arc(Vector2.ZERO, wide, from, from + 0.8, 8, Color(0.03, 0.05, 0.1, 0.55), 7.0)
		draw_arc(Vector2.ZERO, wide, from, from + 0.8, 8, Color(_color, 0.85), 3.5)
