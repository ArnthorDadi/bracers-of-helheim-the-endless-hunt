class_name Casting
extends RefCounted
## What he strikes with: his main skill and his side weapons, how long each has to wait, whom they go for, and what
## happens when one goes off. It asks his body for little: where he is, where he aims, to turn and to swing.
## Hrimnir's Spear is wielded by hand (Spear), and strikes through this too.

## How much harder a critical hit lands.
const CRIT_DAMAGE := 2.0
## Share of the way to the middle of a pulling skill that an enemy is thrown each second, at first.
const PULL := 8.5
## Between the flames a burning skill leaves.
const FLAME_GAP := 52.0
const AFTERSHOCK_DELAY := 0.4
const SOUNDS := {Rune.Shape.PROJECTILE: &"throw", Rune.Shape.SLAM: &"slam", Rune.Shape.NOVA: &"frost", Rune.Shape.BOLT: &"thunder"}
## How far a bolt of lightning reaches, and how near his aim its first enemy must stand.
const BOLT_RANGE := 430.0
const BOLT_AIM := 120.0
## With auto attack on: how far off he picks a mark, and how far ahead of him a slam lands.
const AUTO_RANGE := 420.0
const AUTO_SLAM := 75.0
## A ranged attack he aims himself locks on to an enemy this near him: the one nearest his pointer.
const LOCK_RANGE := 560.0
## He has one skill, and this casts it.
const ACTIONS: Array[StringName] = [&"skill_1"]

var skills: Array[SkillSpec] = []
## Seconds left per skill, matching `skills`.
var cooldowns: PackedFloat32Array = []
## His side weapons (see Growth.SIDE) and how long until each fires again. They fire by themselves.
var side_skills: Array[SkillSpec] = []
var side_cooldowns: Array[float] = []

var _him: Player
## Blows his own hand has aimed, with auto attack on.
var _auto_casts := 0


func _init(him: Player) -> void:
	_him = him


## Takes up what he holds now. Running cooldowns go on, so reopening the bracer can't reset them.
func refresh() -> void:
	var running := {}
	for i: int in skills.size():
		running[skills[i].rune.id] = cooldowns[i]
	skills = _him.inventory.bracer.resolve()
	for spec: SkillSpec in skills:
		spec.crit_chance += HunterNumbers.crit
	cooldowns.resize(skills.size())
	for i: int in skills.size():
		cooldowns[i] = minf(running.get(skills[i].rune.id, 0.0), skills[i].cooldown)
	var side_running := {}
	for i: int in side_skills.size():
		side_running[side_skills[i].rune.id] = side_cooldowns[i]
	side_skills = _him.inventory.side_specs()
	side_cooldowns.resize(side_skills.size())
	for i: int in side_skills.size():
		side_cooldowns[i] = minf(side_running.get(side_skills[i].rune.id, side_skills[i].cooldown * 0.5), side_skills[i].cooldown)


## His main skill is ready at once.
func reset() -> void:
	cooldowns.fill(0.0)


## Every frame that he can strike: what he asks for with the keys, what his own hand does, and his side weapons.
func tick(delta: float) -> void:
	var prey: Draugr = _him.level.nearest_enemy(_him.ground, AUTO_RANGE) if Settings.auto_fire else null
	for i: int in skills.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
		if SpearRune.wields(skills[i].rune):
			_him.spear.wield(i, delta, prey)
			continue
		if cooldowns[i] > 0.0 or _him.is_dodging():
			continue
		if i < ACTIONS.size() and Input.is_action_pressed(ACTIONS[i]):
			cast(i)
		else:
			# His own hand, not the pointer, picks the mark.
			var mark := auto_mark(prey, auto_reach(skills[i]))
			if mark != null:
				aim_by_himself(mark)
				cast(i, mark)
	for i: int in side_skills.size():
		side_cooldowns[i] = maxf(0.0, side_cooldowns[i] - delta)
		if side_cooldowns[i] > 0.0:
			continue
		var near := _him.level.nearest_enemy(_him.ground, auto_reach(side_skills[i]))
		if near != null:
			cast_side(i, near)


## What the hardest hit of his main skill does.
func hardest_hit() -> float:
	var strongest := 0.0
	for spec: SkillSpec in skills:
		strongest = maxf(strongest, spec.hit_damage())
	return strongest


## Whether this hit of a skill is a critical one; `added` is what the skill's supports give. Draws no random number when it can't be.
func rolls_crit(added := 0.0) -> bool:
	var chance := clampf(_him.crit_chance() + added, 0.0, 1.0)
	return chance > 0.0 and randf() < chance


static func crit_parts(parts: Dictionary) -> Dictionary:
	var harder := {}
	for element: StringName in parts:
		harder[element] = parts[element] * CRIT_DAMAGE
	return harder


## One enemy is hit by this use of a skill, with `share` of its damage: critical or not, and with the health it gives him.
func strike(use: SkillUse, enemy: Draugr, knockback: Vector2, fling: Vector2, share := 1.0) -> void:
	var parts := {}
	for element: StringName in use.spec.parts:
		parts[element] = use.spec.parts[element] * share
	var crit := rolls_crit(use.spec.crit_chance)
	use.strike(enemy, crit_parts(parts) if crit else parts, knockback, fling, crit)
	_him.heal(use.healing())


## How near an enemy must be before a skill goes off by itself: a throw or a bolt from afar, a blast only when it would land.
## Whom his own hand strikes at now: the nearest, and every second time the boss when he is in the fight,
## in reach and in sight, so a crowd between them does not keep every blow from him. Null for nobody.
func auto_mark(prey: Draugr, reach: float) -> Draugr:
	var boss := _him.level.boss
	for lord: Boss in _him.level.lords():
		if _him.ground.distance_to(lord.ground) < _him.ground.distance_to(boss.ground):
			boss = lord
	if _auto_casts % 2 == 1 and boss != null and is_instance_valid(boss) and _him.level.awake.has(boss) \
			and _him.ground.distance_to(boss.ground) - boss.radius <= reach and _him.level.map.has_line(_him.ground, boss.ground):
		return boss
	if prey != null and is_instance_valid(prey) and _him.ground.distance_to(prey.ground) - prey.radius <= reach:
		return prey
	return null


## His own hand aims at this one.
func aim_by_himself(mark: Draugr) -> void:
	_him.aim = mark.ground
	_auto_casts += 1


## Whether a skill flies at an enemy from afar, and so locks on to one. Blows close by land where he aims them.
static func locks(spec: SkillSpec) -> bool:
	return spec.rune.shape == Rune.Shape.PROJECTILE or spec.rune.shape == Rune.Shape.BOLT


## The enemy nearest his pointer, of those a ranged attack can get to from here. Null when there is none.
func lock_target(spec: SkillSpec) -> Draugr:
	if not locks(spec):
		return null
	var reach := HunterNumbers.spear_throw_reach if SpearRune.wields(spec.rune) else BOLT_RANGE if spec.rune.shape == Rune.Shape.BOLT else LOCK_RANGE
	var best: Draugr = null
	var nearest := INF
	for enemy: Draugr in _him.level.enemies:
		var off := enemy.ground.distance_to(_him.aim) - enemy.radius
		if off < nearest and enemy.ground.distance_to(_him.ground) - enemy.radius <= reach and not _him.level.is_out_of_reach(enemy) and _him.level.map.has_line(_him.ground, enemy.ground):
			best = enemy
			nearest = off
	return best


## Whom his main skill would fly at if it went off now, for the mark under them.
func locked() -> Draugr:
	if _him.is_dead() or _him.won or skills.is_empty() or not locks(skills[0]):
		return null
	var wielded := SpearRune.wields(skills[0].rune)
	if wielded and _him.spear.is_out():
		return null
	# With auto attack on it is his own hand that picks, until he takes over. It never throws the spear.
	if Settings.auto_fire and not wielded and not Input.is_action_pressed(ACTIONS[0]):
		var own := auto_mark(_him.level.nearest_enemy(_him.ground, AUTO_RANGE), AUTO_RANGE)
		if own != null:
			return own
	return lock_target(skills[0])


## One enemy for each thing thrown: the locked one first, then those nearest to it. With fewer of them than that,
## they are gone through again.
func marks(first: Draugr, count: int) -> Array[Draugr]:
	var found: Array[Draugr] = []
	if first == null:
		return found
	for enemy: Draugr in _him.level.enemies:
		if enemy != first and enemy.ground.distance_to(_him.ground) - enemy.radius <= LOCK_RANGE and not _him.level.is_out_of_reach(enemy) and _him.level.map.has_line(_him.ground, enemy.ground):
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
func cast(index: int, mark: Draugr = null) -> void:
	var spec := skills[index]
	if SpearRune.wields(spec.rune):
		_him.spear.thrust(index)
		return
	cooldowns[index] = spec.cooldown
	var use := SkillUse.of(spec)
	if mark == null:
		mark = lock_target(spec)
	if mark != null:
		_him.aim = mark.ground
	var direction := _him.way_to_aim()
	_him.turn(direction, 0.25)
	var toward := Iso.to_screen(direction).normalized()
	_him.swing(spec.rune.shape, toward)
	Sound.play(SOUNDS[spec.rune.shape])
	_him.level.add_effect(RuneMark.create(_him.ground, spec.rune))
	_release(use, direction, true, mark)


## A side weapon goes off by itself at the one nearest him. It neither turns him nor stops his run.
func cast_side(index: int, mark: Draugr) -> void:
	var spec := side_skills[index]
	side_cooldowns[index] = spec.cooldown
	var held_aim := _him.aim
	_him.aim = mark.ground
	var direction := _him.way_to_aim()
	Sound.play(SOUNDS[spec.rune.shape])
	_release(SkillUse.of(spec), direction, false, mark)
	_him.aim = held_aim


## What a skill does once it is let go. `own` is false for a side weapon, which does not shake the view.
func _release(use: SkillUse, direction: Vector2, own := true, mark: Draugr = null) -> void:
	var spec := use.spec
	var toward := Iso.to_screen(direction).normalized()
	match spec.rune.shape:
		Rune.Shape.PROJECTILE:
			# Sorted behind him when he throws away from the viewer.
			var behind := Vector2(0, 36) if toward.y < 0.0 else Vector2.ZERO
			_him.level.add_effect(Sparks.create(Iso.to_screen(_him.ground) - behind, Vector2(0, -40) + toward * 20.0 + behind, toward, spec.rune.color, 0.6))
			var targets := marks(mark, spec.projectiles) if locks(spec) else ([] as Array[Draugr])
			for i: int in spec.projectiles:
				var spread := (i - (spec.projectiles - 1) / 2.0) * 0.22
				# The middle one flies at the one he locked on to.
				var nth := absi(i - spec.projectiles / 2) * 2 - int(i > spec.projectiles / 2)
				_him.level.add_effect(Hammer.create(_him.level, use, _him.ground, direction.rotated(spread), null if targets.is_empty() else targets[mini(nth, targets.size() - 1)]))
		Rune.Shape.SLAM:
			var at := _him.ground + direction * minf(AUTO_SLAM, _him.ground.distance_to(_him.aim))
			if not _him.level.map.has_line(_him.ground, at):
				at = _him.ground
			GroundCrack.smash(_him.level, at, spec.radius, spec.rune.color)
			_hit_area(use, at, 150.0)
			_aftershock(use, at)
			_burn_ground(spec, at)
			if own:
				_him.camera.shake(4.0)
		Rune.Shape.NOVA:
			IceSpike.burst(_him.level, _him.ground, spec.radius)
			_hit_area(use, _him.ground, 60.0)
			_aftershock(use, _him.ground)
			_burn_ground(spec, _him.ground)
		Rune.Shape.BOLT:
			_strike_bolt(use, mark)
			if own:
				_him.camera.shake(2.5)


## Lightning to the enemy nearest his aim, then on to the nearest one not yet struck, each time a little weaker.
func _strike_bolt(use: SkillUse, mark: Draugr = null) -> void:
	var spec := use.spec
	var reach := _him.ground + _him.ground.direction_to(_him.aim) * minf(BOLT_RANGE, _him.ground.distance_to(_him.aim))
	var struck: Array[Draugr] = []
	var path: Array[Vector2] = [_him.ground]
	var share := 1.0
	var target := mark if mark != null and locks(spec) else _him.level.nearest_enemy(reach, BOLT_AIM)
	while target != null and struck.size() <= spec.chains:
		var from := path[-1]
		var at := target.ground
		struck.append(target)
		path.append(at)
		strike(use, target, from.direction_to(at) * 40.0, from.direction_to(at), share)
		_him.level.add_effect(Sparks.create(Iso.to_screen(at), Vector2(0, -Bolt.CHEST), Vector2.UP, spec.rune.color, 0.5))
		share *= 1.0 - spec.rune.falloff
		target = _him.level.nearest_enemy(at, spec.radius, struck)
	if struck.is_empty():
		# Into the ground, so a miss is seen too.
		path.append(reach if _him.level.map.has_line(_him.ground, reach) else _him.ground)
	_him.level.add_effect(Bolt.create(path, spec.rune.color))


## `share` is how much of the skill's damage lands.
func _hit_area(use: SkillUse, at: Vector2, knockback: float, share := 1.0) -> void:
	var spec := use.spec
	_him.level.add_effect(Burst.create(at, spec.radius, spec.rune.color))
	for enemy: Draugr in _him.level.enemies_within(at, spec.radius):
		var away := _him.ground.direction_to(enemy.ground)
		# Fast enough to cover the way to the middle before it wears off.
		var push := (at - enemy.ground) * PULL if spec.pulls else away * knockback
		strike(use, enemy, push, away, share)


## Hits the same ground again a moment later.
func _aftershock(use: SkillUse, at: Vector2) -> void:
	if use.spec.aftershock <= 0.0:
		return
	var hit_on := _him.level.map
	await _him.get_tree().create_timer(AFTERSHOCK_DELAY, false).timeout
	if _him.level.map != hit_on:
		return
	Sound.play(SOUNDS[use.spec.rune.shape])
	_hit_area(use, at, 0.0, use.spec.aftershock)


## Fire over the ground that an area skill hit: rings of flames, close enough to leave no gap.
func _burn_ground(spec: SkillSpec, at: Vector2) -> void:
	if spec.burning <= 0.0:
		return
	var fire := FireTrail.create(_him.level, spec.hit_damage() * spec.burning)
	fire.hand = spec.rune.id
	_him.level.add_effect(fire)
	var reach := 0.0
	while reach <= maxf(0.0, spec.radius - FireTrail.WIDTH):
		var flames := maxi(1, roundi(TAU * reach / FLAME_GAP))
		for i: int in flames:
			var flame := at + Vector2.from_angle(TAU * i / flames) * reach
			if _him.level.map.has_line(at, flame):
				fire.light(flame)
		reach += FLAME_GAP
