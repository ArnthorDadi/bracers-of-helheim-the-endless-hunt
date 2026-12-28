class_name HealthBar
extends Node2D
## A bar over someone's head. Drawn over everyone and at full strength in the dark.
## A hit does to it what it does to the bar in the corner (LifeBar): it flashes, shakes and swells, slides down, and what
## was lost stays for a moment as a pale chunk.

const HEIGHT := 7.0
const ENEMY := Color(0.9, 0.2, 0.17)
## Pixels it shakes, and how much taller it gets, as a share of its height: more than the large bar, or none would see it.
const SHAKE := 2.0
const PUNCH := 0.9
## A smaller share than this lost at once is no hit: a burn takes a little every frame, and he would shake without end.
const HIT := 0.008
## Of one who has fallen: seconds until what he lost drains, until it is gone, and how long it fades.
const LAST_WAIT := 0.15
const LAST_TIME := 0.5
const LAST_FADE := 0.18
## An unhurt enemy is dimmed, so a swarm is not a wall of bars.
const UNHURT := 0.3

var width := 40.0
## Green to red, like the bar in the corner. Else always red.
var is_player := false
var unhurt_alpha := UNHURT
var _health := 0.0
var _maximum := 0.0
var _share := 1.0
## What the bar and the pale chunk show now.
var _shown := 1.0
var _lost := 1.0
var _lost_wait := 0.0
var _shake_left := 0.0
var _flash := 0.0
var _swell := 0.0
var _swell_speed := 0.0
## Seconds since he fell whose bar this was. Below 0 he stands.
var _over := -1.0


## The bar of one who has just fallen, left where it was: what he had left drains out of it, and it fades.
static func last_of(bar: HealthBar, at: Vector2) -> HealthBar:
	var last := HealthBar.new()
	last.position = at + bar.position
	last.width = bar.width
	last._maximum = 1.0
	last._health = bar._share
	last._share = bar._share
	last._shown = bar._shown
	last._lost = bar._lost
	last._over = 0.0
	last.visible = true
	last.update(0.0, 1.0, 0.0)
	return last


func _init() -> void:
	z_index = 8
	material = Iso.glow()
	visible = false


func _ready() -> void:
	# Not in _init: Godot turns it on again when the bar comes into the scene. One who stands updates his own.
	set_process(_over >= 0.0)


func update(health: float, max_health: float, delta: float) -> void:
	health = maxf(0.0, health)
	var share := minf(1.0, health / max_health)
	if _maximum == 0.0:
		# The blow that wakes one comes before his bar has seen him whole.
		_health = max_health
	elif max_health != _maximum:
		# Other gear, not a hit.
		_health = health
		_shown = share
		_lost = share
	_maximum = max_health
	if health < _health:
		_lost_wait = LifeBar.CHUNK_WAIT
		if (_health - health) / max_health >= HIT:
			_shake_left = LifeBar.SHAKE_TIME
			_flash = 1.0
			_swell = PUNCH * Settings.screen_effects
			_swell_speed = 0.0
	_health = health
	if share == _share and _is_still():
		return
	_share = share
	_shown = lerpf(_shown, share, 1.0 - exp(-LifeBar.DRAIN * delta))
	_lost_wait -= delta
	if _lost_wait <= 0.0:
		_lost = lerpf(_lost, _shown, 1.0 - exp(-LifeBar.CHUNK_DRAIN * delta))
	_lost = maxf(_lost, _shown)
	_shake_left = maxf(0.0, _shake_left - delta)
	_flash = maxf(0.0, _flash - LifeBar.FLASH_FADE * delta)
	var spring := LifeBar.spring(_swell, _swell_speed, delta)
	_swell = spring.x
	_swell_speed = spring.y
	if absf(_shown - share) < 0.002 and absf(_lost - share) < 0.004 and _shake_left <= 0.0 and _flash <= 0.0 and absf(_swell) < 0.01:
		_shown = share
		_lost = share
		_swell = 0.0
		_swell_speed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_over += delta
	# There may be many at once: it does not stay as long as that of one who stands.
	_lost_wait = minf(_lost_wait, LAST_WAIT - _over)
	update(0.0, 1.0, delta)
	modulate.a = clampf((LAST_TIME - _over) / LAST_FADE, 0.0, 1.0)
	if _over >= LAST_TIME:
		queue_free()


## Nothing of it moves, so it need not be drawn again: there are many of them.
func _is_still() -> bool:
	return _shown == _share and _lost == _share and _shake_left <= 0.0 and _flash <= 0.0 and _swell == 0.0


func _draw() -> void:
	var alpha := unhurt_alpha if _share >= 1.0 and _is_still() else 1.0
	var bar := Rect2(-width / 2.0, 0.0, width, HEIGHT)
	if _shake_left > 0.0:
		bar.position += LifeBar.jolt() * SHAKE * Settings.screen_effects
	bar = bar.grow_individual(0.0, HEIGHT * _swell / 2.0, 0.0, HEIGHT * _swell / 2.0)
	var inner := bar.grow(-1.0)
	draw_rect(bar, Color(0, 0, 0, 0.8 * alpha))
	if _lost > _shown:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * _lost, inner.size.y)), LifeBar.CHUNK)
	var fill := LifeBar.color_at(_share) if is_player else ENEMY
	var filled := Rect2(inner.position, Vector2(inner.size.x * _shown, inner.size.y))
	draw_rect(filled, Color(fill, alpha))
	# A lighter edge on top.
	draw_rect(Rect2(inner.position, Vector2(filled.size.x, 1.5)), Color(fill.lightened(0.35), alpha))
	if _flash > 0.0:
		draw_rect(filled, Color(1, 1, 1, _flash))
