class_name Spear
extends Node2D
## Hrimnir's Spear in his hands, in a bare run. A press thrusts: two quick ones and then a heavy one, each through
## everyone in its way. The key held winds up a spin that hits all around him. The other key throws the spear, and it
## stays where it lands until he calls it back. Out of a dodge the first thrust reaches further.

const RUNE := &"hrim"
const THROW_KEY := &"skill_2"
## How long a press is remembered while he is not free to act on it.
const WISH := 0.3
## After the wait of a thrust, how long the next one still follows it.
const FOLLOWS := 0.45
## A thrust this soon after a dodge is a lunge, and how much further it reaches.
const LUNGE_WITHIN := 0.22
const LUNGE_REACH := 1.35
## Waits as a share of the one between two thrusts: after the heavy one, after a spin and once it is back in his hand.
const HEAVY_WAIT := 2.0
const SPIN_WAIT := 1.6
const CATCH_WAIT := 0.5
## Winding up, he walks. A press shorter than this is no wind-up yet.
const DRAG := 0.5
const TAP := 0.14
## What a thing passed through more than one adds to its reach, as the spear already goes through all of them.
const REACH_EACH := 0.15
## How long after a thrust it strikes again when it is drawn back, for one who holds what makes throws return.
const DRAWN_BACK := 0.12
## The step he takes into a thrust, and what it does to those it hits.
const STEP := 170.0
const PUSH := 90.0
const HEAVY_PUSH := 230.0
## Between two spears of several.
const APART := 0.22
## As a side weapon it is only thrown, through one enemy: heavier and more seldom than a thrust.
const SIDE_DAMAGE := 2.0
const SIDE_WAIT := 2.625
const SIDE_PIERCES := 1

const LENGTH := 86.0
const HAND := Vector2(0, -30)
const THRUST_TIME := 0.2
const SPIN_TIME := 0.3
const EDGE := Color(0.04, 0.07, 0.14, 0.95)
const WOOD := Color(0.5, 0.33, 0.2)
const BAND := Color(0.95, 0.78, 0.4)
const ICE := Color(0.82, 0.96, 1.0)
const ICE_DARK := Color(0.42, 0.72, 0.98)

enum Pose { REST, THRUST, SPIN }

var player: Player
## Those he has thrown and not got back.
var thrown: Array[ThrownSpear] = []
## Which of the three thrusts comes next.
var combo := 0
## Seconds the key has been held towards a spin.
var charge := 0.0

var _strike_wish := 0.0
var _throw_wish := 0.0
var _follow_left := 0.0
var _lunge_left := 0.0
var _rang := false
var _pose := Pose.REST
var _pose_age := 0.0
var _pose_way := Vector2.RIGHT
var _pose_reach := 0.0


## Whether this is a skill he wields in this way.
static func wields(rune: Rune) -> bool:
	return Bare.on and rune.id == RUNE


static func reach_of(spec: SkillSpec) -> float:
	return Bare.spear_reach * (1.0 + REACH_EACH * spec.pierces)


## How near an enemy must be before his own hand thrusts, with auto attack on.
static func auto_reach(spec: SkillSpec) -> float:
	return reach_of(spec) * 0.9


## How far around him a spin hits. What makes a throw thicker makes it wider.
static func spin_reach(spec: SkillSpec) -> float:
	return Bare.spear_spin_reach * (1.0 + (spec.radius / maxf(1.0, spec.rune.radius) - 1.0)) + REACH_EACH * spec.pierces * Bare.spear_spin_reach


static func charge_time(spec: SkillSpec) -> float:
	return Bare.spear_charge * spec.cooldown / maxf(0.01, spec.rune.cooldown)


## The share of a hit each of the three thrusts lands.
static func share_of(step: int) -> float:
	return Bare.spear_heavy / 100.0 if step == 2 else 1.0


## What a change made for thrown things does for this spear, as a sentence to put after its own words. "" for none.
static func note(mods: Array[StatMod]) -> String:
	if not Bare.on or RuneLibrary.main != RUNE:
		return ""
	for mod: StatMod in mods:
		if mod.value <= 0.0:
			continue
		match mod.stat:
			&"pierces": return " Your spear: longer reach."
			&"chains": return " Your spear: thrusts leap."
			&"returns": return " Your spear: thrusts hit twice."
			&"projectiles": return " Your spear: more points."
	return ""


func is_out() -> bool:
	thrown = thrown.filter(func(spear: Variant) -> bool: return is_instance_valid(spear) and not (spear as Node).is_queued_for_deletion())
	return not thrown.is_empty()


## The share of his speed he keeps.
func drag() -> float:
	return DRAG if charge > TAP else 1.0


func reset() -> void:
	combo = 0
	charge = 0.0
	_strike_wish = 0.0
	_throw_wish = 0.0
	_follow_left = 0.0
	_lunge_left = 0.0
	_pose = Pose.REST
	thrown.clear()


## Every frame that it is his main skill. `index` is its place among his skills.
func wield(index: int, delta: float, prey: Draugr) -> void:
	var spec := player.skills[index]
	var free := player.cooldowns[index] <= 0.0 and not player.is_dodging()
	# The press that closed a menu is not a blow.
	var fresh := Engine.get_process_frames() != player._unpaused_at
	var strike := Player.SKILL_ACTIONS[0]
	_strike_wish = WISH if fresh and Input.is_action_just_pressed(strike) else maxf(0.0, _strike_wish - delta)
	_throw_wish = WISH if fresh and Input.is_action_just_pressed(THROW_KEY) else maxf(0.0, _throw_wish - delta)
	_lunge_left = LUNGE_WITHIN if player.is_dodging() else maxf(0.0, _lunge_left - delta)
	if player.cooldowns[index] <= 0.0:
		_follow_left -= delta
		if _follow_left <= 0.0:
			combo = 0
	if player.level.is_home:
		return
	if is_out():
		charge = 0.0
		var waits := thrown.any(func(spear: ThrownSpear) -> bool: return spear.is_stuck())
		if _strike_wish > 0.0 or _throw_wish > 0.0 or (waits and _own_mark(spec, prey) != null):
			call_back()
		return
	if not free:
		if player.is_dodging():
			charge = 0.0
		return
	if _throw_wish > 0.0:
		throw(index)
	elif _strike_wish > 0.0:
		thrust(index)
	elif Input.is_action_pressed(strike) and fresh:
		_wind_up(spec, delta)
	elif charge > 0.0:
		var full := charge >= charge_time(spec)
		charge = 0.0
		if full:
			spin(index)
	else:
		var mark := _own_mark(spec, prey)
		if mark != null:
			player.aim = mark.ground
			player._auto_casts += 1
			thrust(index)


## Whom his own hand would strike at, with auto attack on.
func _own_mark(spec: SkillSpec, prey: Draugr) -> Draugr:
	return player.auto_mark(prey, auto_reach(spec)) if prey != null else null


func _wind_up(spec: SkillSpec, delta: float) -> void:
	if charge == 0.0:
		_rang = false
	charge += delta
	player._run_time = 0.0
	player._facing = _way()
	player._face_aim_left = 0.1
	if charge >= charge_time(spec) and not _rang:
		_rang = true
		Sound.play(&"socket")
		player.level.add_effect(Burst.create(player.ground, 34.0, spec.rune.color))


func _way() -> Vector2:
	return player.ground.direction_to(player.aim) if player.aim.distance_to(player.ground) > 1.0 else player._facing.normalized()


## Turns him, throws his body into it and starts the wait.
func _begin(index: int, waits: float, pose: Pose, reach: float) -> Vector2:
	var way := _way()
	player.cooldowns[index] = player.skills[index].cooldown * waits
	player._run_time = 0.0
	player._facing = way
	player._face_aim_left = 0.25
	charge = 0.0
	_strike_wish = 0.0
	_throw_wish = 0.0
	_pose = pose
	_pose_age = 0.0
	_pose_way = way
	_pose_reach = reach
	return way


## The next thrust of the three.
func thrust(index: int) -> void:
	var spec := player.skills[index]
	var level := player.level
	var lunges := _lunge_left > 0.0
	if lunges:
		combo = 0
	var step := combo
	var heavy := step == 2
	var reach := reach_of(spec) * (LUNGE_REACH if lunges else 1.15 if heavy else 1.0)
	var way := _begin(index, HEAVY_WAIT if heavy else 1.0, Pose.THRUST, reach)
	combo = (step + 1) % 3
	_follow_left = FOLLOWS
	_lunge_left = 0.0
	if not player.is_sliding():
		player._velocity += way * STEP * (1.6 if heavy or lunges else 1.0)
	player._body.swing(Rune.Shape.PROJECTILE, Iso.to_screen(way).normalized())
	Sound.play(&"swipe", 0.0 if heavy else 2.0, 0.8 if heavy else 1.0 + 0.12 * step)
	if heavy:
		player.camera.shake(3.0)
	var use := SkillUse.of(spec)
	var struck: Array[Draugr] = []
	for i: int in spec.projectiles:
		var line := way.rotated((i - (spec.projectiles - 1) / 2.0) * APART)
		var hit := in_line(level, player.ground, line, reach, spec.radius * (1.5 if heavy else 1.0))
		for enemy: Draugr in hit:
			_strike(use, enemy, line, share_of(step), HEAVY_PUSH if heavy else PUSH)
			if not struck.has(enemy):
				struck.append(enemy)
		var air := Thrust.create(player.ground + line * 20.0, player.ground + line * _clear_way(line, reach), spec.rune.color.lightened(0.35), 15.0 if heavy else 9.0)
		level.add_effect(air)
		if spec.returns and not hit.is_empty():
			_strike_again(use, hit, line, share_of(step))
	_leap(use, struck, share_of(step))


## All whom a thrust from here goes through, near ones first.
static func in_line(level: Level, from: Vector2, way: Vector2, reach: float, wide: float) -> Array[Draugr]:
	var found: Array[Draugr] = []
	for enemy: Draugr in level.enemies:
		var to := enemy.ground - from
		var along := clampf(to.dot(way), 0.0, reach)
		if to.distance_to(way * along) <= wide + enemy.radius and level.map.has_line(from, enemy.ground):
			found.append(enemy)
	found.sort_custom(func(a: Draugr, b: Draugr) -> bool: return a.ground.distance_squared_to(from) < b.ground.distance_squared_to(from))
	return found


## How far the point gets before a wall.
func _clear_way(way: Vector2, reach: float) -> float:
	var far := 30.0
	while far < reach and not player.level.map.is_blocked(player.ground + way * (far + 12.0)):
		far += 12.0
	return minf(far, reach)


func _strike(use: SkillUse, enemy: Draugr, way: Vector2, share: float, push: float) -> void:
	if enemy.health <= 0.0:
		return
	var parts := {}
	for element: StringName in use.spec.parts:
		parts[element] = use.spec.parts[element] * share
	var crit := player.rolls_crit(use.spec.crit_chance)
	enemy.take_hit(Player.crit_parts(parts) if crit else parts, way * push, way, crit)
	use.finish(enemy, way)
	player.heal(use.healing())
	player.level.add_effect(Sparks.create(Iso.to_screen(enemy.ground), Vector2(0, -28), Iso.to_screen(way).normalized(), use.spec.rune.color, 0.4))


func _strike_again(use: SkillUse, hit: Array[Draugr], way: Vector2, share: float) -> void:
	var map := player.level.map
	await get_tree().create_timer(DRAWN_BACK, false).timeout
	if player.level.map != map or player.is_dead():
		return
	for enemy: Variant in hit:
		if is_instance_valid(enemy) and player.level.enemies.has(enemy):
			_strike(use, enemy, way, share, -PUSH * 0.5)


## What makes a throw jump makes frost jump from the last one a thrust hit.
func _leap(use: SkillUse, struck: Array[Draugr], share: float) -> void:
	if struck.is_empty() or use.spec.chains <= 0:
		return
	var path: Array[Vector2] = [struck[-1].ground]
	for i: int in use.spec.chains:
		var next := player.level.nearest_enemy(path[-1], Hammer.CHAIN_RANGE, struck)
		if next == null:
			break
		struck.append(next)
		var way := path[-1].direction_to(next.ground)
		path.append(next.ground)
		_strike(use, next, way, share, 40.0)
	if path.size() > 1:
		player.level.add_effect(Bolt.create(path, use.spec.rune.color))


## All the way round.
func spin(index: int) -> void:
	var spec := player.skills[index]
	var level := player.level
	var reach := spin_reach(spec)
	_begin(index, SPIN_WAIT, Pose.SPIN, reach)
	combo = 0
	player._body.swing(Rune.Shape.NOVA, Vector2.ZERO)
	Sound.play(&"swipe", -3.0, 0.65)
	Sound.play(&"frost", 8.0, 1.3)
	player.camera.shake(5.0)
	level.add_effect(FireSweep.create(player.ground, _pose_way, reach, PI * 0.96, spec.rune.color, ICE))
	level.add_effect(Dust.create(player.ground, 10, Vector2.ZERO))
	var use := SkillUse.of(spec)
	for enemy: Draugr in level.enemies_within(player.ground, reach):
		_strike(use, enemy, player.ground.direction_to(enemy.ground), Bare.spear_spin / 100.0, HEAVY_PUSH)


func throw(index: int) -> void:
	var spec := player.skills[index]
	var way := _begin(index, CATCH_WAIT, Pose.REST, 0.0)
	combo = 0
	player._body.swing(Rune.Shape.PROJECTILE, Iso.to_screen(way).normalized())
	Sound.play(&"throw")
	var use := SkillUse.of(spec)
	for i: int in spec.projectiles:
		var spear := ThrownSpear.create(self, use, player.ground, way.rotated((i - (spec.projectiles - 1) / 2.0) * APART))
		thrown.append(spear)
		player.level.add_effect(spear)


func call_back() -> void:
	_strike_wish = 0.0
	_throw_wish = 0.0
	var called := false
	for spear: ThrownSpear in thrown:
		called = spear.come_back() or called
	if called:
		Sound.play(&"axe_spin", 3.0, 1.4)


## One is in his hand again.
func caught(spear: ThrownSpear) -> void:
	thrown.erase(spear)
	Sound.play(&"axe_catch", 4.0, 1.2)
	for i: int in player.skills.size():
		if wields(player.skills[i].rune):
			player.cooldowns[i] = maxf(player.cooldowns[i], player.skills[i].cooldown * CATCH_WAIT)


## Follows his body. Call after the body has been animated.
func pose(delta: float) -> void:
	visible = not player.skills.is_empty() and wields(player.skills[0].rune) and not is_out() and not player.is_dead() and not player.level.is_home
	if not visible:
		return
	_pose_age += delta
	if _pose == Pose.THRUST and _pose_age >= THRUST_TIME or _pose == Pose.SPIN and _pose_age >= SPIN_TIME:
		_pose = Pose.REST
	# Behind him when it points up the screen, before him otherwise.
	var way := _pose_way if _pose == Pose.THRUST else player._facing.normalized()
	var at := player._body.get_index()
	var behind := way.y < -0.35 and _pose != Pose.SPIN
	if (get_index() < at) != behind:
		player.move_child(self, at if behind or get_index() < at else at + 1)
	queue_redraw()


func _draw() -> void:
	if player == null or player.skills.is_empty():
		return
	var spec := player.skills[0]
	var parts := spec.parts
	match _pose:
		Pose.THRUST:
			var way := Iso.to_screen(_pose_way)
			# Out at once, a moment there, and back.
			var share := _pose_age / THRUST_TIME
			var out := 1.0 if share < 0.35 else 1.0 - smoothstep(0.35, 1.0, share)
			var tip := way * lerpf(48.0, _pose_reach, out)
			paint(self, HAND + tip, way.angle(), parts)
		Pose.SPIN:
			var turned := _pose_way.angle() - PI * 0.96 + TAU * minf(1.0, _pose_age / SPIN_TIME / 0.6)
			var way := Iso.to_screen(Vector2.from_angle(turned))
			paint(self, HAND + way * _pose_reach, way.angle(), parts)
		_:
			if charge > TAP:
				_draw_wind_up(spec)
				return
			# Carried slanting over his shoulder, point up.
			var side := -1.0 if player._facing.x < 0.0 else 1.0
			paint(self, Vector2(side * 30.0, -78.0), Vector2(side * 0.5, -1.0).angle(), parts)


func _draw_wind_up(spec: SkillSpec) -> void:
	var share := clampf(charge / charge_time(spec), 0.0, 1.0)
	var full := share >= 1.0
	# A ring on the ground that closes as he winds up, as wide as the spin will hit.
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	var reach := spin_reach(spec)
	draw_arc(Vector2.ZERO, reach, -PI / 2.0, -PI / 2.0 + TAU * share, 48, Color(ICE if full else spec.rune.color, 0.9 if full else 0.55), 5.0 if full else 3.0)
	draw_set_transform(Vector2.ZERO)
	# Drawn back behind him, trembling once it is ready.
	var way := Iso.to_screen(_way())
	var shiver := Vector2(sin(charge * 70.0), cos(charge * 90.0)) * (1.6 if full else 0.0)
	paint(self, HAND + way * lerpf(52.0, 26.0, share) + shiver, way.angle(), spec.parts, share)


## The spear with its point at `tip`: an ash shaft bound with gold, and a leaf of ice.
static func paint(canvas: CanvasItem, tip: Vector2, angle: float, parts: Dictionary, shine := 0.0) -> void:
	canvas.draw_set_transform(tip, angle)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(4, 0), Vector2(-14, -10), Vector2(-32, 0), Vector2(-14, 10)]), EDGE)
	canvas.draw_line(Vector2(-LENGTH - 2.0, 0), Vector2(-24, 0), EDGE, 8.0)
	canvas.draw_line(Vector2(-LENGTH, 0), Vector2(-24, 0), WOOD, 4.0)
	canvas.draw_line(Vector2(-LENGTH, -1), Vector2(-24, -1), WOOD.lightened(0.25), 1.5)
	for at: float in [-30.0, -52.0, -LENGTH + 4.0]:
		canvas.draw_line(Vector2(at - 3.0, 0), Vector2(at, 0), BAND, 5.0)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-14, -7), Vector2(-28, 0)]), ICE.lerp(Color.WHITE, shine))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-28, 0), Vector2(-14, 7)]), ICE_DARK.lerp(ICE, shine))
	if parts.has(&"fire"):
		canvas.draw_circle(Vector2(-16, 0), 4.0, Color(1.0, 0.5, 0.15))
	if parts.has(&"lightning"):
		canvas.draw_line(Vector2(-20, -3), Vector2(-8, 2), Color(1.0, 0.95, 0.5), 2.0)
	canvas.draw_set_transform(Vector2.ZERO)
