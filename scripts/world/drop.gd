class_name Drop
extends Node2D
## Loot on the ground. It pops out, bounces, and flies to a nearby player.

const POP_TIME := 0.45
const BOUNCE_TIME := 0.2
## It starts slowly and speeds up, as if pulled in.
const PULL_START := 160.0
const PULL_GAIN := 2600.0
const PULL_MAX := 950.0
## Pickups in quick succession climb this scale, in semitones.
const SCALE: Array[int] = [0, 2, 4, 7, 9, 12]
const STREAK_TIME := 0.7
## A mythic lands with light and a shudder of the ground, and its beam stands wider than a rare one's.
const MYTHIC_LIGHT := 110.0
const MYTHIC_SHAKE := 5.0
const MYTHIC_BEAM := 1.8

static var _streak := 0
static var _streak_ends := 0

var loot: Loot
var ground: Vector2
var _level: Level
var _from: Vector2
var _landing: Vector2
var _age := 0.0
var _retry_left := 0.0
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
	if loot.is_special() and _age < POP_TIME and _age + delta >= POP_TIME:
		_level.sound(&"drop_mythic" if is_mythic() else &"drop_rare", _landing)
		if is_mythic():
			_level.add_effect(Burst.create(_landing, MYTHIC_LIGHT * 0.5, Color.WHITE))
			_level.add_effect(Burst.create(_landing, MYTHIC_LIGHT, loot.color()))
			_level.player.camera.shake(MYTHIC_SHAKE)
	_age += delta
	_retry_left -= delta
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
	elif not _told and not _is_junk() and ground.distance_to(_level.player.ground) < 22.0 and _level.player.inventory.why_left(loot) != "":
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
	if loot.is_special() and progress >= 1.0:
		var pulse := 0.75 + sin(_age * 4.0) * 0.25
		var beam := MYTHIC_BEAM if is_mythic() else 1.0
		draw_rect(Rect2(-9 * beam, -230, 18 * beam, 230), Color(color, 0.12 * pulse))
		draw_rect(Rect2(-3 * beam, -230, 6 * beam, 230), Color(color, 0.45 * pulse))
		draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
		draw_arc(Vector2.ZERO, 24.0 * pulse, 0.0, TAU, 32, color, 3.0)
		draw_set_transform(Vector2.ZERO)
	# What he chose not to pick up stays dim and nameless.
	if _is_junk() and not Settings.break_junk:
		color.a = 0.35
		draw_circle(lift, 6.0, color)
		return
	match loot.kind:
		Loot.Kind.GOLD:
			for i: int in clampi(2 + loot.amount / 6, 2, 6):
				var at := lift + Vector2((i % 3 - 1) * 8.0 + (i / 3) * 4.0, 5.0 - (i / 3) * 6.0)
				draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
				draw_circle(Vector2(0, 3), 6.0, color.darkened(0.55))
				draw_circle(Vector2.ZERO, 6.0, color)
				draw_circle(Vector2(-1.5, -1.5), 2.5, color.lightened(0.6))
			draw_set_transform(Vector2.ZERO)
		Loot.Kind.RUNE:
			ItemArt.draw_rune(self, Rect2(lift - Vector2(13, 13), Vector2(26, 26)), loot.rune)
		Loot.Kind.BRACER:
			ItemArt.draw_bracer(self, Rect2(lift - Vector2(18, 22), Vector2(36, 36)), loot.bracer)
		Loot.Kind.ARMOR:
			ItemArt.draw_armor(self, Rect2(lift - Vector2(16, 18), Vector2(30, 30)), loot.armor)
		Loot.Kind.THREAD, Loot.Kind.EMBER, Loot.Kind.AWL:
			ItemArt.draw_orb(self, Rect2(lift - Vector2(12, 14), Vector2(24, 24)), Orb.create(Loot.ORBS[loot.kind]))
		_:
			draw_circle(lift, 7.0, color.darkened(0.4))
			draw_circle(lift, 5.0, color)
	if progress >= 1.0 and loot.kind != Loot.Kind.BLOOD and loot.kind != Loot.Kind.GOLD:
		_draw_label(lift + Vector2(0, -20), color)


func is_mythic() -> bool:
	return loot.gear() != null and loot.gear().rarity == Gear.Rarity.MYTHIC


## Blood stays on the ground until it's needed.
func _wanted() -> bool:
	var player := _level.player
	if player.is_dead() or _retry_left > 0.0 or (_is_junk() and not Settings.break_junk):
		return false
	# What would not serve him is not drawn to him: it lies there until it would.
	if not _is_junk() and player.inventory.why_left(loot) != "":
		return false
	return loot.kind != Loot.Kind.BLOOD or player.health < player.max_health()


func _is_junk() -> bool:
	return loot.gear() != null and loot.gear().rarity < Settings.pickup


func _take() -> void:
	if loot.kind == Loot.Kind.GOLD:
		_level.player.inventory.add_gold(loot.amount)
		Sound.play(&"pickup", 0.0, _streak_pitch())
		_show_taken()
		queue_free()
		return
	if _is_junk() and _level.player.inventory.break_found(loot.gear()):
		Sound.play(&"salvage", -8.0)
		_show_taken()
		queue_free()
		return
	if loot.kind == Loot.Kind.BLOOD:
		_level.player.heal(_level.player.inventory.stat(&"blood", Loot.HEAL))
		Sound.play(&"heal")
		_show_taken()
		queue_free()
		return
	var text := _level.player.inventory.take_found(loot)
	if text == "":
		if not _told:
			_level.message.emit("No room for it.", Color(1.0, 0.5, 0.4))
		_told = true
		_retry_left = 4.0
		_pull = PULL_START
		return
	_level.message.emit(text, loot.color())
	_show_taken()
	if loot.is_special():
		Sound.play(&"pickup_rare")
		_level.add_effect(Burst.create(_level.player.ground, 60.0, loot.color()))
	else:
		Sound.play(&"pickup", 0.0, _streak_pitch())
	queue_free()


func _show_taken() -> void:
	_level.player.bump()
	_level.add_effect(Sparks.create(_level.player.position, Vector2(0, -40), Vector2.ZERO, loot.color(), 0.6))


static func _streak_pitch() -> float:
	var now := Time.get_ticks_msec()
	_streak = _streak + 1 if now < _streak_ends else 0
	_streak_ends = now + int(STREAK_TIME * 1000.0)
	return pow(2.0, SCALE[mini(_streak, SCALE.size() - 1)] / 12.0)


func _draw_label(at: Vector2, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(loot.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var box := Rect2(at - Vector2(width / 2.0 + 6, 14), Vector2(width + 12, 19))
	draw_rect(box, Color(0.02, 0.02, 0.04, 0.8))
	draw_rect(box, Color(color, 0.6), false, 1.0)
	draw_string(font, box.position + Vector2(6, 14), loot.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)
