class_name Draugr
extends Node2D

signal died(enemy: Draugr)

enum State { CHASE, WINDUP, RECOVER }

const RADIUS := 16.0
const REACH := 44.0
const DAMAGE := 8.0
const WINDUP := 0.35
const RECOVER := 0.7

var arena: Arena
var ground := Vector2.ZERO
var health := 1.0
var max_health := 1.0
var ailments := Ailments.new()

var _state := State.CHASE
var _timer := 0.0
var _speed := 0.0
var _knockback := Vector2.ZERO
var _walk := 0.0
var _flash := 0.0
var _burn_shown := 0.0
var _burn_timer := 0.0

@onready var _body: Node2D = $Body


func setup(p_arena: Arena, at: Vector2, p_health: float) -> void:
	arena = p_arena
	ground = at
	position = Iso.to_screen(at)
	health = p_health
	max_health = p_health
	_speed = randf_range(135.0, 185.0)
	_walk = randf() * TAU


func _process(delta: float) -> void:
	_tick_burn(delta)
	if health <= 0.0:
		return
	_think(delta * ailments.speed_factor())
	ground += _knockback * delta
	_knockback *= exp(-9.0 * delta)
	_separate()
	ground = arena.constrain(ground, RADIUS)
	position = Iso.to_screen(ground)
	_flash = maxf(0.0, _flash - delta * 7.0)
	_animate()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.4))
	if _state == State.WINDUP:
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(1.0, 0.25, 0.2, 0.9), 3.0)
	draw_set_transform(Vector2.ZERO)
	if health < max_health:
		draw_rect(Rect2(-20, -80, 40, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-19, -79, 38.0 * health / max_health, 3), Color(0.85, 0.2, 0.2))
	for i: int in ailments.burn_stacks():
		draw_circle(Vector2(-14 + i * 7, -86), 2.5, Color(1.0, 0.5, 0.15))
	if ailments.shock > 0.0:
		draw_circle(Vector2(10, -86), 2.5, Color(0.5, 0.75, 1.0))


func take_hit(parts: Dictionary, knockback: Vector2) -> void:
	if health <= 0.0:
		return
	var damage := 0.0
	for amount: float in parts.values():
		damage += amount
	damage *= ailments.damage_taken()
	ailments.apply_hit(parts, max_health)
	_knockback += knockback
	_flash = 1.0
	arena.add_effect(DamageNumber.create(position + Vector2(0, -70), damage, _strongest_color(parts)))
	_lose_health(damage)


func _think(delta: float) -> void:
	var target := arena.player
	var gap := target.ground - ground
	match _state:
		State.CHASE:
			if target.is_dead():
				return
			if gap.length() <= REACH:
				_state = State.WINDUP
				_timer = WINDUP
			else:
				ground += gap.normalized() * _speed * delta
				_walk += delta * 13.0
		State.WINDUP:
			_timer -= delta
			if _timer <= 0.0:
				# A little extra reach, but stepping back in time still dodges it.
				if gap.length() <= REACH + 14.0:
					target.take_damage(DAMAGE)
				_state = State.RECOVER
				_timer = RECOVER
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE


func _separate() -> void:
	for other: Draugr in arena.enemies:
		if other == self:
			continue
		var gap := ground - other.ground
		var distance := gap.length()
		if distance > 0.0 and distance < RADIUS * 2.0:
			ground += gap / distance * (RADIUS * 2.0 - distance) * 0.25


func _tick_burn(delta: float) -> void:
	var burn := ailments.tick(delta)
	if health <= 0.0:
		return
	_burn_shown += burn
	_burn_timer += delta
	# Show burn as one number twice a second, not one per frame.
	if _burn_timer >= 0.5:
		_burn_timer = 0.0
		if _burn_shown >= 1.0:
			arena.add_effect(DamageNumber.create(position + Vector2(18, -55), _burn_shown, Color(1.0, 0.55, 0.2), 0.8))
			_burn_shown = 0.0
	if burn > 0.0:
		_lose_health(burn)


func _lose_health(amount: float) -> void:
	health -= amount
	if health > 0.0:
		return
	died.emit(self)
	arena.add_effect(Burst.create(ground, 34.0, Color(0.35, 0.7, 0.45)))
	var tween := create_tween().set_parallel()
	tween.tween_property(_body, "modulate:a", 0.0, 0.25)
	tween.tween_property(_body, "scale:y", 0.2, 0.25)
	tween.chain().tween_callback(queue_free)
	_state = State.RECOVER
	queue_redraw()


func _animate() -> void:
	var lean := sin(_walk) * 0.12
	if _state == State.WINDUP:
		lean = -0.3 * signf(arena.player.ground.x - ground.x)
	_body.rotation = lean
	_body.scale.x = absf(_body.scale.x) * (1.0 if arena.player.ground.x >= ground.x else -1.0)
	var tint := Color(0.55, 0.85, 1.25) if ailments.is_chilled() else Color.WHITE
	_body.modulate = tint.lerp(Color(4, 4, 4), _flash)


func _strongest_color(parts: Dictionary) -> Color:
	var colors := {&"lightning": Color(0.6, 0.8, 1.0), &"ice": Color(0.65, 1.0, 1.0),
		&"fire": Color(1.0, 0.55, 0.2), &"physical": Color(1.0, 0.95, 0.85)}
	var best: StringName = &"physical"
	for element: StringName in parts:
		if float(parts[element]) > float(parts.get(best, 0.0)):
			best = element
	return colors[best]
