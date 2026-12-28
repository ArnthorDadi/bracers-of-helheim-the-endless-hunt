class_name Player
extends Node2D

signal died
signal skills_changed
## Share of full health lost in one hit.
signal hurt(share: float)

const SPEED := 235.0
## How much harder a critical hit lands.
const CRIT_DAMAGE := 2.0
## Share of the way to the middle of a pulling skill that an enemy is thrown each second, at first.
const PULL := 8.5
## Between the flames a burning skill leaves.
const FLAME_GAP := 52.0
## A run without attacking builds up to a sprint.
const SPRINT := 0.38
const SPRINT_AFTER := 0.45
const SPRINT_BUILD := 0.35
## How fast he slides to a stop. Higher is shorter.
const GRIP := 15.0
const DODGE_SPEED := 1250.0
## Seconds between two splashes while he wades through mud or water.
const SPLASH_EACH := 0.16
var _splash_left := 0.0
## Seconds the mud still holds on to his boots. More than 0 while he stands in it.
var _mud_left := 0.0
## Seconds until he is dry again.
var soaked_left := 0.0
## Seconds until lava burns him again.
var _lava_left := 0.0
var _drip_age := 0.0
## The way he slides over ice, on the ground a second. Zero when he does not.
var _slide := Vector2.ZERO
const DODGE_TIME := 0.17
const DODGES := 1
const DODGE_RECHARGE := 4.0
const DODGE_WIDTH := 46.0
const DODGE_SHOVE := 520.0
## Screen-wide ground between two images of him.
const GHOST_GAP := 44.0
## How much of a dodge's way is behind him at once: he bursts off and slides out of it. It is as long and as far as ever.
const DODGE_BURST := 0.75
## Longest step at once. Must be less than RADIUS, or he could land inside a wall and be thrown out anywhere.
const LONGEST_STEP := 12.0
## How far the camera looks ahead, in seconds of running.
const LOOK_AHEAD := 0.2
const RADIUS := 16.0
const PICKUP_RANGE := 120.0
## Share of a hit that always gets through, whatever shields him.
const LEAST_DAMAGE := 0.4
const BASE_HEALTH := 100.0
## No single blow takes more of his health than this share. Deep down, numbers outgrow him, and one hit from full
## to dead teaches nothing.
const HARDEST_BLOW := 0.5
## Seconds after a blow in which no other lands: what a swarm can do to him at its worst. A quarter second let
## a pack on the second map land four blows a second, full to dead in about four seconds; lone enemies strike slower than this.
const HIT_GRACE := 0.4
## How large he is drawn, against the size his pieces were cut for (VikingBody.FULL): a little lower than a draugr. Only looks:
## what hits him goes by his radius.
const TALL := 0.65
## Over his hood.
const BAR_HEIGHT := 94.0
## With this many draugr standing over him a mark is drawn above them all, at his feet and over his head:
## thin bodies still add up, and a hunter who cannot be found cannot be played.
const BEACON_FROM := 4
const BEACON_COLOR := Color(0.75, 0.95, 1.0)
## Once on each map a blow that would kill him does not. For a moment nothing can hurt him, and
## he gets this share of his health back.
const STAND_TIME := 2.0
const STAND_HEALTH := 0.35
const STAND_REACH := 240.0
const STAND_SHOVE := 1500.0
const STAND_COLOR := Color(1.0, 0.8, 0.35)
const HURT_COLOR := Color(1.0, 0.3, 0.25)
const STEP_TIME := 0.29
## The fall onto a new map.
const ARRIVE_TIME := 0.32
const ARRIVE_HEIGHT := 330.0
const AFTERSHOCK_DELAY := 0.4
const CAST_SOUNDS := {Rune.Shape.PROJECTILE: &"throw", Rune.Shape.SLAM: &"slam", Rune.Shape.NOVA: &"frost", Rune.Shape.BOLT: &"thunder"}
## How far a bolt of lightning reaches, and how near his aim its first enemy must stand.
const BOLT_RANGE := 430.0
const BOLT_AIM := 120.0
## With auto attack on: how far off he picks a mark, and how far ahead of him a slam lands.
const AUTO_RANGE := 420.0
const AUTO_SLAM := 75.0
## In a bare run a ranged attack he aims himself locks on to an enemy this near him: the one nearest his pointer.
const LOCK_RANGE := 560.0
## He has one skill, and this casts it.
const SKILL_ACTIONS: Array[StringName] = [&"skill_1"]

@export var level: Level

var ground := Vector2.ZERO
var health := BASE_HEALTH
var inventory := Inventory.new()
var skills: Array[SkillSpec] = []
## Seconds left per skill, matching `skills`.
var cooldowns: PackedFloat32Array = []
var aim := Vector2.DOWN * 100.0
## Turned off by scripted playtests, which set `aim` themselves.
var use_mouse := true
## Dodges ready, where the fraction is how far the next one has recharged.
var dodges := float(DODGES)
var pickup_range := PICKUP_RANGE
## Who landed the last hit, as in "slain by". Empty when unknown.
var last_hit_by := ""
## Who hurt him this hunt: attacker's name -> shares of his health taken. Cleared when a hunt begins.
var harm: Dictionary[String, float] = {}
## What the whole run comes to, for its last page. A new one with each bare run.
var tally := RunTally.new()
## The weapon whose blow is landing right now, for the tally. Empty for what no weapon does.
var hand := &""
## How a bare run ended him, or how he left it, while that is on the screen.
var last_scene: LastScene
## The last of a bare run lies dead: nothing hurts him any more.
var won := false
## Not used yet on this map.
var has_last_stand := true
## The lowest his health stood on this map, as a share of the whole. Main sets it back on each map.
var lowest := 1.0
## Clearing a map after standing at or under this share of his health is a deed of its own.
const THREAD := 0.15
const THREAD_COLOR := Color(1.0, 0.86, 0.5)

var _facing := Vector2.RIGHT
var _face_aim_left := 0.0
## On the ground, a second.
var _velocity := Vector2.ZERO
var _run_time := 0.0
var _dodge_left := 0.0
var _dodge_way := Vector2.RIGHT
var _dodge_speed := DODGE_SPEED
var _ghost_left := 0.0
## The whole time of this dodge, and what it leaves in the air.
var _dodge_time := DODGE_TIME
var _dash: DashTrail
## Each enemy is pushed aside once per dodge.
var _shoved: Array[Draugr] = []
var _unpaused_at := -1
## Only when something he holds leaves one.
var _trail: FireTrail
## Blows his own hand has aimed, with auto attack on.
var _auto_casts := 0
## His side weapons (see Growth.SIDE) and how long until each fires again. They fire by themselves.
var side_skills: Array[SkillSpec] = []
var side_cooldowns: Array[float] = []
var _grace_left := 0.0
var _stand_left := 0.0
var _step_left := 0.0
var _last_move := Vector2.ZERO
var _hurt_tint: Tween
## A portal has him. He can neither act nor be hurt.
var _taken := false
var _arrive_left := 0.0
var _bar := HealthBar.new()
var _beacon := Node2D.new()
## Hrimnir's Spear, which he wields by hand in a bare run.
var spear := Spear.new()

@onready var _body: VikingBody = $Body
@onready var camera: ShakeCamera = $Camera


func _ready() -> void:
	Paper.wrap($Body)
	Paper.grain(self)
	var mark := LockMark.new()
	mark.name = "LockMark"
	mark.player = self
	add_child(mark)
	var ring := RangeRing.new()
	ring.name = "RangeRing"
	ring.player = self
	add_child(ring)
	spear.player = self
	add_child(spear)
	_bar.position.y = -BAR_HEIGHT
	_bar.width = 58.0
	_bar.is_player = true
	_bar.unhurt_alpha = 0.8
	# Over the bars of the enemies around him.
	_bar.z_index += 1
	add_child(_bar)
	_beacon.z_index = 8
	_beacon.modulate.a = 0.0
	_beacon.draw.connect(_draw_beacon)
	add_child(_beacon)
	inventory.changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_unpaused_at = Engine.get_process_frames()


func _process(delta: float) -> void:
	if is_dead() or _taken or level.map == null:
		return
	_grace_left -= delta
	_feel_floor(delta)
	_face_aim_left -= delta
	_beacon.modulate.a = move_toward(_beacon.modulate.a, 1.0 if beacon_shows(Draugr.covering()) else 0.0, delta * 5.0)
	_beacon.visible = _beacon.modulate.a > 0.0
	if use_mouse:
		aim = Iso.to_ground(level.get_local_mouse_position())
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	dodges = minf(max_dodges(), dodges + delta / dodge_refill())
	heal(inventory.stat(&"regen", 0.0) * delta)
	if _stand_left > 0.0:
		heal(max_health() * STAND_HEALTH * minf(delta, _stand_left) / STAND_TIME)
		_stand_left -= delta
		queue_redraw()
	# The key press that closed a menu is not a dodge.
	if Input.is_action_just_pressed(&"dodge") and Engine.get_process_frames() != _unpaused_at:
		_start_dodge(move)
	if is_dodging():
		_dodge(delta)
	else:
		_run(move, delta)
		if is_instance_valid(_dash):
			_dash.hold_to(ground)
	var prey: Draugr = level.nearest_enemy(ground, AUTO_RANGE) if Settings.auto_fire and not level.is_home else null
	for i: int in skills.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
		if Spear.wields(skills[i].rune):
			spear.wield(i, delta, prey)
			continue
		if cooldowns[i] > 0.0 or is_dodging():
			continue
		if i < SKILL_ACTIONS.size() and Input.is_action_pressed(SKILL_ACTIONS[i]):
			_cast(i)
		else:
			# His own hand, not the pointer, picks the mark.
			var mark := auto_mark(prey, auto_reach(skills[i]))
			if mark != null:
				aim = mark.ground
				_auto_casts += 1
				_cast(i, mark)
	for i: int in side_skills.size():
		side_cooldowns[i] = maxf(0.0, side_cooldowns[i] - delta)
		if side_cooldowns[i] > 0.0 or level.is_home:
			continue
		var near := level.nearest_enemy(ground, auto_reach(side_skills[i]))
		if near != null:
			_cast_side(i, near)
	if is_sliding():
		# He stands and glides: his feet do nothing.
		move = Vector2.ZERO
	elif move != Vector2.ZERO and _face_aim_left <= 0.0:
		_facing = move
	_step_left -= delta
	var on_feet := _arrive_left <= 0.0 and not is_dodging()
	if on_feet and move != Vector2.ZERO and _step_left <= 0.0:
		_step_left = STEP_TIME / (1.0 + sprint() * SPRINT)
		Sound.play(&"step", -4.0 * sprint())
		level.add_effect(Dust.create(ground, 2 + roundi(3.0 * sprint()), move * -60.0 * (1.0 + sprint())))
	if on_feet:
		_kick_up_dust(move)
	position = Iso.to_screen(ground)
	camera.look_ahead(Iso.to_screen(_velocity.limit_length(SPEED * 2.0)) * LOOK_AHEAD, sprint())
	_body.animate(delta, _dodge_way * 2.5 if is_dodging() else move * (1.0 + sprint()), _facing)
	_body.dash(Iso.to_screen(_dodge_way).normalized(), _dodge_left / _dodge_time)
	spear.pose(delta)
	# Nothing can hurt him at home.
	_bar.visible = not level.is_home and _arrive_left <= 0.0
	_bar.update(health, max_health(), delta)
	queue_redraw()
	if _arrive_left > 0.0:
		_fall_in(delta)


static func beacon_shows(covering: int) -> bool:
	return covering >= BEACON_FROM


func _draw_beacon() -> void:
	_beacon.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	_beacon.draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, Color(0, 0, 0, 0.6), 5.0)
	_beacon.draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, BEACON_COLOR, 2.5)
	_beacon.draw_set_transform(Vector2.ZERO)
	var tip := Vector2(0.0, -BAR_HEIGHT - 8.0)
	var arrow := PackedVector2Array([tip, tip + Vector2(-9.0, -13.0), tip + Vector2(9.0, -13.0)])
	_beacon.draw_colored_polygon(arrow, BEACON_COLOR)
	_beacon.draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), Color(0, 0, 0, 0.7), 2.0)


func _draw() -> void:
	if _stand_left > 0.0:
		# Runs out like a clock.
		draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
		draw_circle(Vector2.ZERO, 52.0, Color(STAND_COLOR, 0.25))
		draw_arc(Vector2.ZERO, 52.0, -PI / 2.0, -PI / 2.0 + TAU * _stand_left / STAND_TIME, 40, STAND_COLOR, 6.0)
		draw_set_transform(Vector2.ZERO)
	_draw_wind()
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.35))
	# Burns in the color of a kill streak.
	var tier := KillStreak.tier_of(level.streak.count)
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(KillStreak.color_of(level.streak.count, Color(0.5, 0.85, 1.0)), 0.65 + 0.1 * tier), 3.0 + tier)
	draw_set_transform(Vector2.ZERO)
	if soaked_left > 0.0:
		Mire.drip(self, 86.0, 24.0, _drip_age)


func is_dead() -> bool:
	return health <= 0.0


func is_dodging() -> bool:
	return _dodge_left > 0.0


## From 0 when walking to 1 at a full sprint.
func sprint() -> float:
	return clampf((_run_time - SPRINT_AFTER) / SPRINT_BUILD, 0.0, 1.0)


func crit_chance() -> float:
	return clampf(inventory.stat(&"crit_chance", 0.0), 0.0, 1.0)


## Whether this hit of a skill is a critical one; `added` is what the skill's supports give. Draws no random number when it can't be.
func rolls_crit(added := 0.0) -> bool:
	var chance := clampf(crit_chance() + added, 0.0, 1.0)
	return chance > 0.0 and randf() < chance


static func crit_parts(parts: Dictionary) -> Dictionary:
	var harder := {}
	for element: StringName in parts:
		harder[element] = parts[element] * CRIT_DAMAGE
	return harder


func max_health() -> float:
	return maxf(1.0, inventory.stat(&"max_health", Bare.health if Bare.on else BASE_HEALTH))


func max_dodges() -> int:
	return int(inventory.stat(&"dodges", Bare.dodges if Bare.on else DODGES))


## Share of a hit that gets through what shields him.
func damage_taken() -> float:
	return maxf(LEAST_DAMAGE, inventory.stat(&"damage_taken", 1.0))


## On the ground, a second, before any sprint.
func run_speed() -> float:
	return inventory.stat(&"move_speed", Bare.run_speed if Bare.on else SPEED)


## Seconds until a used dodge is back.
func dodge_refill() -> float:
	return (Bare.dodge_wait if Bare.on else DODGE_RECHARGE) / inventory.stat(&"dodge_recharge", 1.0)


func dodge_time() -> float:
	return inventory.stat(&"dodge_length", DODGE_TIME)


## What the fire behind a dodge does to an enemy that stays in it. 0 when nothing he holds leaves one.
func fire_damage() -> float:
	var strongest := 0.0
	for spec: SkillSpec in skills:
		strongest = maxf(strongest, spec.hit_damage())
	return inventory.stat(&"fire_trail", 0.0) * strongest


## Moves to the start of a map with full health.
func place(at: Vector2) -> void:
	_bar.hide()
	ground = at
	position = Iso.to_screen(at)
	health = max_health()
	won = false
	has_last_stand = not Bare.on
	_stand_left = 0.0
	_taken = false
	_arrive_left = 0.0
	self_modulate.a = 1.0
	z_index = 0
	if _hurt_tint != null:
		_hurt_tint.kill()
	_body.reset()
	spear.reset()
	_last_move = Vector2.ZERO
	_velocity = Vector2.ZERO
	_slide = Vector2.ZERO
	_mud_left = 0.0
	soaked_left = 0.0
	_lava_left = 0.0
	_body.muddy(0.0)
	_run_time = 0.0
	_dodge_left = 0.0
	dodges = max_dodges()
	cooldowns.fill(0.0)
	camera.reset_smoothing()


## Drops in from above, for a new map. Looks only: he can move and fight at once.
func arrive() -> void:
	_arrive_left = ARRIVE_TIME
	_body.position.y -= ARRIVE_HEIGHT


## Called every frame while a portal takes him, with `share` going from 0 to 1.
func pull_in(at: Vector2, share: float) -> void:
	_taken = true
	_bar.hide()
	_dodge_left = 0.0
	camera.look_ahead(Vector2.ZERO, 0.0)
	if _hurt_tint != null:
		_hurt_tint.kill()
	ground = at
	position = Iso.to_screen(at)
	self_modulate.a = 1.0 - share
	# In front of the portal, from whichever side he came.
	z_index = 1
	_body.vanish(share, Vector2(0, -Portal.HEIGHT))


## A small swell when something is picked up.
func bump() -> void:
	_body.bump()


## What is said when a map is cleared after a close call, "" when it was not close.
static func thread_words(low: float) -> String:
	if low > THREAD:
		return ""
	return "By a thread: you stood at %d%% health and won.    + 1 soul" % maxi(1, ceili(low * 100.0)) if low > 0.0 else "By a thread: your last stand held, and you won.    + 1 soul"


func heal(amount: float) -> void:
	if not is_dead():
		if level.oaths.has(Oaths.BLOOD):
			amount *= Oaths.BLOOD_HEALING
		health = minf(max_health(), health + amount)


## Where he is going, in ground units a second. A dodge does not count.
func heading() -> Vector2:
	return Vector2.ZERO if is_dodging() else _velocity


func _make_last_stand() -> void:
	has_last_stand = false
	health = 1.0
	_stand_left = STAND_TIME
	for enemy: Draugr in level.enemies_within(ground, STAND_REACH):
		enemy.shove(ground.direction_to(enemy.ground) * STAND_SHOVE)
	level.add_effect(Burst.create(ground, STAND_REACH, STAND_COLOR))
	level.hit_stop.strike(0.12, 0.5)
	camera.shake(9.0)
	Sound.play(&"last_stand")
	level.announced.emit("Last Stand", "It comes back on the next map", STAND_COLOR, position)


## `element` counts when he is soaked. `heavy` hits freeze time for a moment. Only elites and the boss land them.
func take_damage(amount: float, heavy := false, attacker := "", element := &"") -> void:
	if is_dead() or _taken or won or _grace_left > 0.0 or _stand_left > 0.0 or is_dodging() or (Bare.on and Bare.deathless):
		return
	_grace_left = HIT_GRACE
	_lose(amount, heavy, attacker, element)


## Fire under him. It burns whether or not something has just hit him, and it spares him nothing that comes after:
## else he would be safe from the dead in it. Returns whether it did.
func burn(amount: float, whose: String) -> bool:
	if amount <= 0.0 or is_dead() or _taken or won or _stand_left > 0.0 or is_dodging() or _arrive_left > 0.0 or (Bare.on and Bare.deathless):
		return false
	var sparks := Dust.create(ground, 6, Vector2.ZERO)
	sparks.color = Mire.LAVA_HOT
	level.add_effect(sparks)
	_lose(amount, false, whose, &"fire")
	return true


func _lose(amount: float, heavy: bool, attacker: String, element: StringName) -> void:
	last_hit_by = attacker
	if is_soaked():
		amount *= Bare.soaked(element)
	amount = minf(amount * damage_taken() * level.offer.harm(), max_health() * HARDEST_BLOW)
	tally.suffer(attacker, minf(amount, health))
	health = maxf(0.0, health - amount)
	lowest = minf(lowest, health / max_health())
	if is_dead() and has_last_stand:
		_make_last_stand()
	var share := amount / max_health()
	if attacker != "":
		harm[attacker] = harm.get(attacker, 0.0) + share
	hurt.emit(share)
	# With a minus, so it is not mistaken for damage he deals.
	level.add_effect(DamageNumber.create(position + Vector2(0, -BAR_HEIGHT), -amount, HURT_COLOR, lerpf(1.1, 1.6, minf(1.0, share * 3.0))))
	camera.shake(5.0)
	_body.modulate = Color(3.0, 0.6, 0.6)
	_hurt_tint = create_tween()
	_hurt_tint.tween_property(_body, "modulate", Color.WHITE, 0.2)
	if not is_dead():
		Sound.play(&"hurt")
		if heavy:
			level.hit_stop.strike(0.06)
	else:
		_die()


func _die() -> void:
	spear.hide()
	_bar.hide()
	camera.look_ahead(Vector2.ZERO, 0.0)
	if Bare.on:
		level.hit_stop.strike(0.14, HelsHands.DONE)
		_play_last(HelsHands.take(self, _body), 0.55, 20.0)
	else:
		_body.fall()
		level.hit_stop.strike(0.12, 0.9)
	died.emit()


## The run is won, and a valkyrie comes for him. He can do nothing more.
func ascend() -> void:
	won = true
	_taken = true
	_dodge_left = 0.0
	spear.hide()
	_bar.hide()
	camera.look_ahead(Vector2.ZERO, 0.0)
	_play_last(Valkyrie.take(self, _body), 0.3, 105.0)


## The world all but stops, the view closes in on him, and what was only for the fight is gone.
func _play_last(scene: LastScene, closer: float, above: float) -> void:
	if _hurt_tint != null:
		_hurt_tint.kill()
	_beacon.modulate.a = 0.0
	for mark: NodePath in [^"RangeRing", ^"LockMark"]:
		(get_node(mark) as Node2D).modulate.a = 0.0
	level.hit_stop.hold(scene.lasts())
	camera.taken = true
	# The scene is as small as he is, so the view comes nearer by as much.
	camera.look(position + Vector2(0, -above) * TALL, LastScene.near(closer), 60.0)
	last_scene = scene
	level.add_effect(scene)


## The enemy whose blow it was stands out like he does, over the grey world, at this depth. The nearest of that name.
func last_killer_shown(depth: int) -> void:
	var killer: Draugr = null
	for enemy: Draugr in level.awake:
		if enemy.spoken_name() == last_hit_by and (killer == null or enemy.ground.distance_to(ground) < killer.ground.distance_to(ground)):
			killer = enemy
	if killer != null:
		killer.z_index = depth


## Nothing saves him from this: no grace, no dodge, no last stand.
func fall_now(cause: String) -> void:
	if is_dead() or won or (Bare.on and Bare.deathless):
		return
	last_hit_by = cause
	health = 0.0
	lowest = 0.0
	hurt.emit(1.0)
	camera.shake(8.0)
	_die()


## What he stands on, in a bare run. Mud sticks to his boots and is off them a while after he has left it. On ice he
## goes on the way he came, and nothing he does turns him until he is off it or a wall stops him.
func _feel_floor(delta: float) -> void:
	if not Bare.on:
		return
	var mire := level.mire_at(ground)
	if mire != null and mire.kind == Mire.Kind.MUD:
		_mud_left = maxf(Bare.mud_time, 0.001)
	else:
		_mud_left = maxf(0.0, _mud_left - delta)
	_body.muddy(minf(1.0, 0.35 + 0.65 * _mud_left / maxf(Bare.mud_time, 0.001)) if is_muddy() else 0.0)
	soaked_left = Bare.soak_time if level.soaks_at(ground) else maxf(0.0, soaked_left - delta)
	_drip_age += delta
	_lava_left -= delta
	if mire != null and mire.kind == Mire.Kind.LAVA and _lava_left <= 0.0 and burn(Bare.lava_damage, "Lava"):
		_lava_left = Bare.lava_wait
	if mire == null or mire.kind != Mire.Kind.ICE:
		_slide = Vector2.ZERO
	elif not is_sliding() and _velocity != Vector2.ZERO:
		# Never so slow that he would be stuck on it.
		_slide = _velocity.normalized() * maxf(_velocity.length(), run_speed())


## He stands in water, or has not dried since.
func is_soaked() -> bool:
	return soaked_left > 0.0 or level.soaks_at(ground)


func is_muddy() -> bool:
	return _mud_left > 0.0


func is_sliding() -> bool:
	return _slide != Vector2.ZERO


## Over the ice, in a straight line. A wall ends it, and then he may push off another way.
func _glide(delta: float) -> void:
	_velocity = _slide
	_splash_left -= delta
	if _splash_left <= 0.0:
		_splash_left = SPLASH_EACH
		var spray := Dust.create(ground, 3, _slide * -0.25)
		spray.color = Mire.ICE_LIGHT
		level.add_effect(spray)
	var from := ground
	_step(_slide * delta)
	if ground.distance_to(from) < _slide.length() * delta * 0.5:
		_slide = Vector2.ZERO
		_velocity = Vector2.ZERO
		_run_time = 0.0


## At full speed at once, but he slides a little before he stands still.
func _run(move: Vector2, delta: float) -> void:
	if is_sliding():
		_glide(delta)
		return
	if move != Vector2.ZERO:
		var mire := level.mire_at(ground)
		_velocity = move * run_speed() * (1.0 + SPRINT * sprint()) * spear.drag() * minf(Bare.mud_speed / 100.0 if is_muddy() else 1.0, mire.slow() if mire != null else 1.0)
		# What holds him shows at his feet: he kicks it up as he wades.
		_splash_left -= delta
		if (mire != null or is_muddy()) and _splash_left <= 0.0:
			_splash_left = SPLASH_EACH
			var splash := Dust.create(ground, 4, move * -40.0)
			splash.color = mire.splash() if mire != null else Color(Mire.WET, 0.9)
			level.add_effect(splash)
	else:
		if sprint() > 0.5:
			# Skids out of a sprint.
			level.add_effect(Dust.create(ground, 8, _velocity * 0.6))
		_run_time = 0.0
		_velocity *= exp(-GRIP * delta)
		if _velocity.length() < 8.0:
			_velocity = Vector2.ZERO
	var from := ground
	_step(_velocity * delta)
	if move == Vector2.ZERO:
		return
	# Nobody sprints against a wall.
	if ground.distance_to(from) > _velocity.length() * delta * 0.5:
		_run_time += delta
	else:
		_run_time = 0.0


func _step(way: Vector2) -> void:
	var steps := ceili(way.length() / LONGEST_STEP)
	for i: int in steps:
		ground = level.held(ground, level.map.constrain(ground + way / steps, RADIUS))


## Towards where he walks, or where he looks when he stands still.
func _start_dodge(move: Vector2) -> void:
	if dodges < 1.0 or is_dodging() or _arrive_left > 0.0:
		return
	dodges -= 1.0
	_dodge_left = dodge_time()
	_dodge_time = _dodge_left
	_dodge_way = (move if move != Vector2.ZERO else ground.direction_to(aim)).normalized()
	if _dodge_way == Vector2.ZERO:
		_dodge_way = Vector2.RIGHT
	# On ice he can only go faster the way he already goes.
	if is_sliding():
		_dodge_way = _slide.normalized()
	# As long as ever, so that nothing hurts him for as long: in mud he only gets less far.
	_dodge_speed = DODGE_SPEED * (Bare.mud_dodge / 100.0 if is_muddy() else 1.0)
	_facing = _dodge_way
	_face_aim_left = 0.0
	_ghost_left = 0.0
	_shoved.clear()
	_trail = null
	var fire := fire_damage()
	if fire > 0.0:
		_trail = FireTrail.create(level, fire)
		level.add_effect(_trail)
		_trail.light(ground)
	Sound.play(&"dodge")
	level.add_effect(Dust.create(ground, 7, _dodge_way * -190.0))
	_dash = DashTrail.create(ground, _dodge_way)
	level.add_effect(_dash)


## Nothing hurts him, and enemies in the way are thrown aside. He comes out of it sprinting.
func _dodge(delta: float) -> void:
	var time := minf(delta, _dodge_left)
	var gone := _dodged(1.0 - _dodge_left / _dodge_time)
	_dodge_left -= time
	var far := _dodge_speed * _dodge_time * (_dodged(1.0 - _dodge_left / _dodge_time) - gone)
	_step(_dodge_way * far)
	camera.fall_behind(Iso.to_screen(_dodge_way * far))
	if is_instance_valid(_dash):
		_dash.follow(ground)
	_velocity = _dodge_way * SPEED
	_run_time = SPRINT_AFTER + SPRINT_BUILD
	_ghost_left -= far
	if _ghost_left <= 0.0:
		_ghost_left = GHOST_GAP
		level.add_effect(Ghost.create(Iso.to_screen(ground), _body))
		if _trail != null:
			_trail.light(ground)
	for enemy: Draugr in level.enemies_within(ground, DODGE_WIDTH):
		if not _shoved.has(enemy):
			_shoved.append(enemy)
			var side := _dodge_way.orthogonal() * (1.0 if _dodge_way.orthogonal().dot(enemy.ground - ground) >= 0.0 else -1.0)
			enemy.shove((side + _dodge_way * 0.6).normalized() * DODGE_SHOVE)
	if not is_dodging():
		_body.land()
		level.add_effect(Dust.create(ground, 6, _dodge_way * 150.0))
		if is_instance_valid(_dash):
			_dash.land()


## The share of a dodge's way that is behind him after a share of its time.
static func _dodged(share: float) -> float:
	return share * (1.0 + DODGE_BURST - DODGE_BURST * share)


## Streaks of air behind a sprint.
func _draw_wind() -> void:
	var strength := sprint() if _velocity.length() > SPEED else 0.0
	if strength <= 0.0:
		return
	var back := -Iso.to_screen(_velocity).normalized()
	for i: int in 5:
		# Each streak runs backwards at its own pace.
		var share := fmod(_run_time * 2.6 + i * 0.37, 1.0)
		var from := Vector2(0, -12.0 - 15.0 * i) + back * (18.0 + 60.0 * share)
		draw_line(from, from + back * 34.0 * (1.0 - share * 0.5), Color(0.75, 0.9, 1.0, 0.4 * strength * sin(share * PI)), 2.0)


## How near an enemy must be before a skill goes off by itself: a throw or a bolt from afar, a blast only when it would land.
## Whom his own hand strikes at now: the nearest, and every second time the boss when he is in the fight,
## in reach and in sight, so a crowd between them does not keep every blow from him. Null for nobody.
func auto_mark(prey: Draugr, reach: float) -> Draugr:
	var boss := level.boss
	for lord: Boss in level.lords():
		if ground.distance_to(lord.ground) < ground.distance_to(boss.ground):
			boss = lord
	if _auto_casts % 2 == 1 and boss != null and is_instance_valid(boss) and level.awake.has(boss) \
			and ground.distance_to(boss.ground) - boss.radius <= reach and level.map.has_line(ground, boss.ground):
		return boss
	if prey != null and is_instance_valid(prey) and ground.distance_to(prey.ground) - prey.radius <= reach:
		return prey
	return null


## Whether a skill flies at an enemy from afar, and so locks on to one. Blows close by land where he aims them.
static func locks(spec: SkillSpec) -> bool:
	return Bare.on and (spec.rune.shape == Rune.Shape.PROJECTILE or spec.rune.shape == Rune.Shape.BOLT)


## The enemy nearest his pointer, of those a ranged attack can get to from here. Null when there is none.
func lock_target(spec: SkillSpec) -> Draugr:
	if not locks(spec):
		return null
	var reach := Bare.spear_throw_reach if Spear.wields(spec.rune) else BOLT_RANGE if spec.rune.shape == Rune.Shape.BOLT else LOCK_RANGE
	var best: Draugr = null
	var nearest := INF
	for enemy: Draugr in level.enemies:
		var off := enemy.ground.distance_to(aim) - enemy.radius
		if off < nearest and enemy.ground.distance_to(ground) - enemy.radius <= reach and level.map.has_line(ground, enemy.ground):
			best = enemy
			nearest = off
	return best


## Whom his main skill would fly at if it went off now, for the mark under them.
func locked() -> Draugr:
	if is_dead() or won or level.is_home or skills.is_empty() or not locks(skills[0]):
		return null
	var wielded := Spear.wields(skills[0].rune)
	if wielded and spear.is_out():
		return null
	# With auto attack on it is his own hand that picks, until he takes over. It never throws the spear.
	if Settings.auto_fire and not wielded and not Input.is_action_pressed(SKILL_ACTIONS[0]):
		var own := auto_mark(level.nearest_enemy(ground, AUTO_RANGE), AUTO_RANGE)
		if own != null:
			return own
	return lock_target(skills[0])


## One enemy for each thing thrown: the locked one first, then those nearest to it. With fewer of them than that,
## they are gone through again.
func _marks(first: Draugr, count: int) -> Array[Draugr]:
	var found: Array[Draugr] = []
	if first == null:
		return found
	for enemy: Draugr in level.enemies:
		if enemy != first and enemy.ground.distance_to(ground) - enemy.radius <= LOCK_RANGE and level.map.has_line(ground, enemy.ground):
			found.append(enemy)
	found.sort_custom(func(a: Draugr, b: Draugr) -> bool: return a.ground.distance_squared_to(first.ground) < b.ground.distance_squared_to(first.ground))
	found.push_front(first)
	var others := mini(found.size(), count)
	found.resize(count)
	for i: int in range(others, count):
		found[i] = found[i % others]
	return found


static func auto_reach(spec: SkillSpec) -> float:
	match spec.rune.shape:
		Rune.Shape.SLAM:
			return AUTO_SLAM + spec.radius * 0.8
		Rune.Shape.NOVA:
			return spec.radius * 0.8
	return AUTO_RANGE


## `mark` is whom his own hand picked. A ranged attack he aims himself finds its own.
func _cast(index: int, mark: Draugr = null) -> void:
	var spec := skills[index]
	if Spear.wields(spec.rune):
		spear.thrust(index)
		return
	cooldowns[index] = spec.cooldown
	_run_time = 0.0
	var use := SkillUse.of(spec)
	if mark == null:
		mark = lock_target(spec)
	if mark != null:
		aim = mark.ground
	var direction := ground.direction_to(aim) if aim.distance_to(ground) > 1.0 else _facing.normalized()
	_facing = direction
	_face_aim_left = 0.25
	var toward := Iso.to_screen(direction).normalized()
	_body.swing(spec.rune.shape, toward)
	Sound.play(CAST_SOUNDS[spec.rune.shape])
	level.add_effect(RuneMark.create(ground, spec.rune))
	_release(use, direction, true, mark)


## A side weapon goes off by itself at the one nearest him. It neither turns him nor stops his run.
func _cast_side(index: int, mark: Draugr) -> void:
	var spec := side_skills[index]
	side_cooldowns[index] = spec.cooldown
	var held_aim := aim
	aim = mark.ground
	var direction := ground.direction_to(aim) if aim.distance_to(ground) > 1.0 else _facing.normalized()
	Sound.play(CAST_SOUNDS[spec.rune.shape])
	_release(SkillUse.of(spec), direction, false, mark)
	aim = held_aim


## What a skill does once it is let go. `own` is false for a side weapon, which does not shake the view.
func _release(use: SkillUse, direction: Vector2, own := true, mark: Draugr = null) -> void:
	var spec := use.spec
	var toward := Iso.to_screen(direction).normalized()
	match spec.rune.shape:
		Rune.Shape.PROJECTILE:
			# Sorted behind him when he throws away from the viewer.
			var behind := Vector2(0, 36) if toward.y < 0.0 else Vector2.ZERO
			level.add_effect(Sparks.create(Iso.to_screen(ground) - behind, Vector2(0, -40) + toward * 20.0 + behind, toward, spec.rune.color, 0.6))
			var marks := _marks(mark, spec.projectiles) if locks(spec) else ([] as Array[Draugr])
			for i: int in spec.projectiles:
				var spread := (i - (spec.projectiles - 1) / 2.0) * 0.22
				# The middle one flies at the one he locked on to.
				var nth := absi(i - spec.projectiles / 2) * 2 - int(i > spec.projectiles / 2)
				level.add_effect(Hammer.create(level, use, ground, direction.rotated(spread), null if marks.is_empty() else marks[mini(nth, marks.size() - 1)]))
		Rune.Shape.SLAM:
			var at := ground + direction * minf(AUTO_SLAM, ground.distance_to(aim))
			if not level.map.has_line(ground, at):
				at = ground
			GroundCrack.smash(level, at, spec.radius, spec.rune.color)
			_hit_area(use, at, 150.0)
			_aftershock(use, at)
			_burn_ground(spec, at)
			if own:
				camera.shake(4.0)
		Rune.Shape.NOVA:
			IceSpike.burst(level, ground, spec.radius)
			_hit_area(use, ground, 60.0)
			_aftershock(use, ground)
			_burn_ground(spec, ground)
		Rune.Shape.BOLT:
			_strike_bolt(use, mark)
			if own:
				camera.shake(2.5)


func _fall_in(delta: float) -> void:
	_arrive_left -= delta
	if _arrive_left > 0.0:
		# Speeds up like a fall.
		var fallen := 1.0 - _arrive_left / ARRIVE_TIME
		_body.position.y -= ARRIVE_HEIGHT * (1.0 - fallen * fallen)
		return
	_body.land()
	camera.shake(5.0)
	Sound.play(&"land")
	level.add_effect(Dust.create(ground, 12, Vector2.ZERO))


## A bigger puff when setting off or turning sharply.
func _kick_up_dust(move: Vector2) -> void:
	if move != Vector2.ZERO and (_last_move == Vector2.ZERO or move.dot(_last_move) < 0.0):
		level.add_effect(Dust.create(ground, 5, move * -130.0))
	_last_move = move


## Hits the same ground again a moment later.
func _aftershock(use: SkillUse, at: Vector2) -> void:
	if use.spec.aftershock <= 0.0:
		return
	var hit_on := level.map
	await get_tree().create_timer(AFTERSHOCK_DELAY, false).timeout
	if level.map != hit_on:
		return
	Sound.play(CAST_SOUNDS[use.spec.rune.shape])
	_hit_area(use, at, 0.0, use.spec.aftershock)


## Lightning to the enemy nearest his aim, then on to the nearest one not yet struck, each time a little weaker.
func _strike_bolt(use: SkillUse, mark: Draugr = null) -> void:
	var spec := use.spec
	var reach := ground + ground.direction_to(aim) * minf(BOLT_RANGE, ground.distance_to(aim))
	var struck: Array[Draugr] = []
	var path: Array[Vector2] = [ground]
	var share := 1.0
	var target := mark if mark != null and locks(spec) else level.nearest_enemy(reach, BOLT_AIM)
	while target != null and struck.size() <= spec.chains:
		var from := path[-1]
		var at := target.ground
		struck.append(target)
		path.append(at)
		var parts := {}
		for element: StringName in spec.parts:
			parts[element] = spec.parts[element] * share
		var crit := rolls_crit(spec.crit_chance)
		use.strike(target, Player.crit_parts(parts) if crit else parts, from.direction_to(at) * 40.0, from.direction_to(at), crit)
		heal(use.healing())
		level.add_effect(Sparks.create(Iso.to_screen(at), Vector2(0, -Bolt.CHEST), Vector2.UP, spec.rune.color, 0.5))
		share *= 1.0 - spec.rune.falloff
		target = level.nearest_enemy(at, spec.radius, struck)
	if struck.is_empty():
		# Into the ground, so a miss is seen too.
		path.append(reach if level.map.has_line(ground, reach) else ground)
	level.add_effect(Bolt.create(path, spec.rune.color))


## Fire over the ground that an area skill hit: rings of flames, close enough to leave no gap.
func _burn_ground(spec: SkillSpec, at: Vector2) -> void:
	if spec.burning <= 0.0:
		return
	var fire := FireTrail.create(level, spec.hit_damage() * spec.burning)
	fire.hand = spec.rune.id
	level.add_effect(fire)
	var reach := 0.0
	while reach <= maxf(0.0, spec.radius - FireTrail.WIDTH):
		var flames := maxi(1, roundi(TAU * reach / FLAME_GAP))
		for i: int in flames:
			var flame := at + Vector2.from_angle(TAU * i / flames) * reach
			if level.map.has_line(at, flame):
				fire.light(flame)
		reach += FLAME_GAP


## `share` is how much of the skill's damage lands.
func _hit_area(use: SkillUse, at: Vector2, knockback: float, share := 1.0) -> void:
	var spec := use.spec
	var parts := {}
	for element: StringName in spec.parts:
		parts[element] = spec.parts[element] * share
	level.add_effect(Burst.create(at, spec.radius, spec.rune.color))
	for enemy: Draugr in level.enemies_within(at, spec.radius):
		var away := ground.direction_to(enemy.ground)
		var crit := rolls_crit(spec.crit_chance)
		# Fast enough to cover the way to the middle before it wears off.
		var push := (at - enemy.ground) * PULL if spec.pulls else away * knockback
		use.strike(enemy, Player.crit_parts(parts) if crit else parts, push, away, crit)
		heal(use.healing())


func _refresh() -> void:
	# Keep running cooldowns, so reopening the bracer can't reset them.
	var running := {}
	for i: int in skills.size():
		running[skills[i].rune.id] = cooldowns[i]
	skills = inventory.bracer.resolve()
	if Bare.on:
		for spec: SkillSpec in skills:
			spec.crit_chance += Bare.crit
	var main := inventory.bracer.main_rune()
	_body.light_bracer(main.color if main != null else VikingBody.GLOW_COLOR)
	cooldowns.resize(skills.size())
	for i: int in skills.size():
		cooldowns[i] = minf(running.get(skills[i].rune.id, 0.0), skills[i].cooldown)
	var side_running := {}
	for i: int in side_skills.size():
		side_running[side_skills[i].rune.id] = side_cooldowns[i]
	side_skills = inventory.side_specs()
	side_cooldowns.resize(side_skills.size())
	for i: int in side_skills.size():
		side_cooldowns[i] = minf(side_running.get(side_skills[i].rune.id, side_skills[i].cooldown * 0.5), side_skills[i].cooldown)
	if not is_dead():
		health = minf(health, max_health())
	dodges = minf(dodges, max_dodges())
	pickup_range = inventory.stat(&"pickup", PICKUP_RANGE)
	skills_changed.emit()
