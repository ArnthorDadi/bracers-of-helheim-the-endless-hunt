class_name Wellspring
extends Node2D
## What a side room holds, so that none is ever empty: a spring that gives back health, or a stone that lends the
## strength of a god for a while. Nothing of either is left when the stage ends, so a bare run stays bare. Once each.

enum Kind { MEND, MIGHT }

const REACH := 74.0
const COLORS: Array[Color] = [Color(0.4, 1.0, 0.55), Color(1.0, 0.8, 0.3)]
const NAMES: Array[String] = ["Spring of Eir", "Stone of Thor"]
const FADE := 0.7

var kind: Kind
var ground: Vector2
var spent := false
var _level: Level
var _age := 0.0
var _left := 1.0
var _light := Node2D.new()
var _halo: Sprite2D


static func create(level: Level, p_kind: Kind, at: Vector2) -> Wellspring:
	var spring := Wellspring.new()
	spring._level = level
	spring.kind = p_kind
	spring.ground = at
	spring.position = Iso.to_screen(at)
	spring.scale = Vector2.ONE * 1.5
	Paper.copies(spring, spring._paint)
	spring._halo = Glow.halo(spring.color(), 90.0, 0.5)
	spring._halo.position = Vector2(0, -14)
	spring.add_child(spring._halo)
	spring._light.material = Iso.glow()
	spring._light.draw.connect(spring._draw_light)
	spring.add_child(spring._light)
	return spring


func color() -> Color:
	return COLORS[kind]


## Whether it would give him anything now. The spring waits for one who is hurt.
func is_wanted() -> bool:
	return not spent and not _level.player.is_dead() and (kind == Kind.MIGHT or _level.player.health < _level.player.max_health() - 1.0)


func _process(delta: float) -> void:
	_age += delta
	if spent:
		_left = maxf(0.0, _left - delta / FADE)
	elif is_wanted() and ground.distance_to(_level.player.ground) < REACH:
		_give()
	_halo.modulate.a = 0.5 * _left * (0.85 + 0.15 * sin(_age * 2.6))
	_light.queue_redraw()


func _give() -> void:
	spent = true
	var player := _level.player
	if kind == Kind.MEND:
		player.heal(player.max_health() * Bare.spring_heal)
		_level.message.emit("%s: your wounds close." % NAMES[kind], color())
		Sound.play(&"heal")
	else:
		player.lend_might(Bare.spring_time)
		_level.message.emit("%s: you strike %s times as hard for %d seconds." % [NAMES[kind], String.num(Bare.spring_might, 2), roundi(Bare.spring_time)], color())
		Sound.play(&"power_up")
	_level.add_effect(Burst.create(ground, 150.0, color()))


func _draw() -> void:
	_paint(self)


func _paint(on: CanvasItem) -> void:
	var stone := _level.biome.wall_left.lightened(0.12)
	var dark := _level.biome.wall_right.lightened(0.04)
	if on == self:
		on.draw_set_transform(Vector2(0, 2), 0.0, Iso.SQUASH)
		on.draw_circle(Vector2.ZERO, 38.0, Color(0, 0, 0, 0.32))
		on.draw_set_transform(Vector2.ZERO)
	if kind == Kind.MEND:
		on.draw_colored_polygon([Vector2(-30, -10), Vector2(-26, 5), Vector2(-10, 12), Vector2(10, 12), Vector2(26, 5), Vector2(30, -10)], stone.darkened(0.1))
		on.draw_colored_polygon([Vector2(4, 12), Vector2(4, -2), Vector2(30, -10), Vector2(26, 5), Vector2(10, 12)], dark)
		on.draw_set_transform(Vector2(0, -10), 0.0, Iso.SQUASH)
		on.draw_circle(Vector2.ZERO, 31.0, stone.lightened(0.12))
		on.draw_circle(Vector2.ZERO, 24.0, Color(0.06, 0.12, 0.12))
		on.draw_set_transform(Vector2.ZERO)
	else:
		on.draw_colored_polygon([Vector2(-24, 6), Vector2(-20, -4), Vector2(20, -4), Vector2(24, 6), Vector2(0, 13)], dark)
		on.draw_colored_polygon([Vector2(-13, 2), Vector2(-15, -44), Vector2(-3, -58), Vector2(12, -48), Vector2(14, 2), Vector2(0, 7)], stone)
		on.draw_colored_polygon([Vector2(4, 6), Vector2(3, -54), Vector2(12, -48), Vector2(14, 2)], dark)


func _draw_light() -> void:
	if _left <= 0.0:
		return
	var shine := Color(color(), _left)
	if kind == Kind.MEND:
		_light.draw_set_transform(Vector2(0, -10), 0.0, Iso.SQUASH)
		_light.draw_circle(Vector2.ZERO, 23.0, Color(color().darkened(0.35), _left))
		for ring: int in 2:
			var share := fposmod(_age * 0.4 + ring * 0.5, 1.0)
			_light.draw_arc(Vector2.ZERO, 4.0 + 18.0 * share, 0.0, TAU, 20, Color(color().lerp(Color.WHITE, 0.4), _left * (1.0 - share)), 2.0)
		_light.draw_set_transform(Vector2.ZERO)
		# A cross of light over the water: health, at a glance.
		var up := -36.0 + 2.5 * sin(_age * 2.2)
		_light.draw_rect(Rect2(-4, up - 12, 8, 24), shine)
		_light.draw_rect(Rect2(-12, up - 4, 24, 8), shine)
	else:
		# Thor's hammer, cut into the stone.
		_light.draw_rect(Rect2(-9, -42, 16, 8), shine)
		_light.draw_rect(Rect2(-3, -34, 4, 18), shine)
		for spark: int in 3:
			var share := fposmod(_age * 0.7 + spark / 3.0, 1.0)
			_light.draw_circle(Vector2(sin(spark * 2.4 + _age) * 16.0, -20.0 - 46.0 * share), 2.2 * (1.0 - share) + 0.6, Color(shine, _left * (1.0 - share)))
