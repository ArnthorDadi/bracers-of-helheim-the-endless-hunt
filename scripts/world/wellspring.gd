class_name Wellspring
extends Node2D
## What a side room can hold, and seldom does: a spring that gives back a part of his health, once.

const REACH := 74.0
const COLOR := Color(0.4, 1.0, 0.55)
const NAME := "Spring of Eir"
const FADE := 0.7

var ground: Vector2
var spent := false
var _level: Level
var _age := 0.0
var _left := 1.0
var _light := Node2D.new()
var _halo: Sprite2D


static func create(level: Level, at: Vector2) -> Wellspring:
	var spring := Wellspring.new()
	spring._level = level
	spring.ground = at
	spring.position = Iso.to_screen(at)
	spring.scale = Vector2.ONE * 1.5
	spring.material = Paper.card()
	Paper.copies(spring, spring._paint)
	spring._halo = Glow.halo(COLOR, 90.0, 0.5)
	spring._halo.position = Vector2(0, -14)
	spring.add_child(spring._halo)
	spring._light.material = Iso.glow()
	spring._light.draw.connect(spring._draw_light)
	spring.add_child(spring._light)
	return spring


## Whether it would give him anything now. The spring waits for one who is hurt.
func is_wanted() -> bool:
	return not spent and not _level.player.is_dead() and _level.player.health < _level.player.max_health() - 1.0


func _process(delta: float) -> void:
	_age += delta
	if spent:
		_left = maxf(0.0, _left - delta / FADE)
	elif is_wanted() and ground.distance_to(_level.player.ground) < REACH:
		_give()
	_halo.modulate.a = 0.5 * _left * (0.85 + 0.15 * sin(_age * 2.6))
	_light.queue_redraw()


## The health it holds for him: a share of all of his, as a rest gives.
static func gives(player: Player) -> float:
	return player.max_health() * StageNumbers.spring_share / 100.0 * player.inventory.stat(&"spring", 1.0)


func _give() -> void:
	spent = true
	var player := _level.player
	var before := player.health
	player.heal(gives(player))
	_level.message.emit("%s: +%d health" % [NAME, roundi(player.health - before)], COLOR)
	Sound.play(&"heal")
	_level.add_effect(Burst.create(ground, 150.0, COLOR))


func _draw() -> void:
	_paint(self)


func _paint(on: CanvasItem) -> void:
	var stone := _level.biome.wall_left.lightened(0.12)
	var dark := _level.biome.wall_right.lightened(0.04)
	if on == self:
		on.draw_set_transform(Vector2(0, 2), 0.0, Iso.SQUASH)
		on.draw_circle(Vector2.ZERO, 38.0, Color(0, 0, 0, 0.32))
		on.draw_set_transform(Vector2.ZERO)
	on.draw_colored_polygon([Vector2(-30, -10), Vector2(-26, 5), Vector2(-10, 12), Vector2(10, 12), Vector2(26, 5), Vector2(30, -10)], stone.darkened(0.1))
	on.draw_colored_polygon([Vector2(4, 12), Vector2(4, -2), Vector2(30, -10), Vector2(26, 5), Vector2(10, 12)], dark)
	on.draw_set_transform(Vector2(0, -10), 0.0, Iso.SQUASH)
	on.draw_circle(Vector2.ZERO, 31.0, stone.lightened(0.12))
	on.draw_circle(Vector2.ZERO, 24.0, Color(0.06, 0.12, 0.12))
	on.draw_set_transform(Vector2.ZERO)


func _draw_light() -> void:
	if _left <= 0.0:
		return
	var shine := Color(COLOR, _left)
	_light.draw_set_transform(Vector2(0, -10), 0.0, Iso.SQUASH)
	_light.draw_circle(Vector2.ZERO, 23.0, Color(COLOR.darkened(0.35), _left))
	for ring: int in 2:
		var share := fposmod(_age * 0.4 + ring * 0.5, 1.0)
		_light.draw_arc(Vector2.ZERO, 4.0 + 18.0 * share, 0.0, TAU, 20, Color(COLOR.lerp(Color.WHITE, 0.4), _left * (1.0 - share)), 2.0)
	_light.draw_set_transform(Vector2.ZERO)
	# A cross of light over the water: health, at a glance.
	var up := -36.0 + 2.5 * sin(_age * 2.2)
	_light.draw_rect(Rect2(-4, up - 12, 8, 24), shine)
	_light.draw_rect(Rect2(-12, up - 4, 24, 8), shine)
