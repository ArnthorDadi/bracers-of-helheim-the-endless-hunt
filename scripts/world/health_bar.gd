class_name HealthBar
extends Node2D
## A bar over someone's head. Drawn over everyone and at full strength in the dark.
## What a hit took stays for a moment as a pale strip.

const HEIGHT := 7.0
const ENEMY := Color(0.9, 0.2, 0.17)
const PLAYER := Color(0.3, 0.85, 0.35)
const PLAYER_LOW := Color(1.0, 0.55, 0.15)
const LOW := 0.35
const LOST := Color(1.0, 0.92, 0.75)
## Shares of the bar a second.
const CATCH_UP := 0.9
## An unhurt enemy is dimmed, so a swarm is not a wall of bars.
const UNHURT := 0.3

var width := 40.0
var color := ENEMY
## Below LOW, for whoever has one.
var low_color := ENEMY
var unhurt_alpha := UNHURT
var _share := 1.0
## Where the pale strip ends.
var _lost := 1.0


func _init() -> void:
	z_index = 8
	material = Iso.glow()
	visible = false


func update(health: float, max_health: float, delta: float) -> void:
	var share := clampf(health / max_health, 0.0, 1.0)
	var lost := maxf(share, _lost - CATCH_UP * delta)
	if share == _share and lost == _lost:
		return
	_share = share
	_lost = lost
	queue_redraw()


func _draw() -> void:
	var alpha := unhurt_alpha if _share >= 1.0 else 1.0
	var inner := Rect2(1.0 - width / 2.0, 1.0, width - 2.0, HEIGHT - 2.0)
	draw_rect(Rect2(-width / 2.0, 0, width, HEIGHT), Color(0, 0, 0, 0.8 * alpha))
	if _lost > _share:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * _lost, inner.size.y)), LOST)
	var fill := low_color if _share < LOW else color
	draw_rect(Rect2(inner.position, Vector2(inner.size.x * _share, inner.size.y)), Color(fill, alpha))
	# A lighter edge on top.
	draw_rect(Rect2(inner.position, Vector2(inner.size.x * _share, 1.5)), Color(fill.lightened(0.35), alpha))
