class_name SkillSpec
extends RefCounted
## A skill rune with its linked supports already worked out.

## Enemies a bolt of lightning jumps to with no support, and what is left of its damage after each jump.
const BOLT_JUMPS := 3.0
const BOLT_FALLOFF := 0.8
## The most his support runes together can add to one hit, and the most his artifacts together can: a hit is
## never more than this much above what it would be without them. Past it the hit is held back, whatever
## mix of more damage and added elements made it so. His skill rune's own damage and level are not held back.
const SUPPORT_GAIN_MOST := 0.6
const ARTIFACT_GAIN_MOST := 0.4
const ELEMENTS: Array[StringName] = [&"fire", &"ice", &"lightning"]

var rune: Rune
var supports: Array[Rune] = []
## Linked, but the skill lacks the tag they need.
var ignored: Array[Rune] = []
## Damage of one hit, by element.
var parts: Dictionary = {}
var cooldown: float
var projectiles: int
var chains: int
## Enemies a projectile passes through before it stops or jumps.
var pierces: int
## Projectiles fly back to the player.
var returns: bool
var radius: float
## Share of the damage that hits the same ground again.
var aftershock: float
var life_on_hit: float
## Chance of a critical hit that the supports add to his own.
var crit_chance: float
## Enemies hit by the area are pulled to its middle.
var pulls: bool
## Share of the damage that fire left on the ground deals to whoever stays in it.
var burning: float
## An enemy a hit leaves with this share of its health or less is slain. Never a boss.
var cull: float
## Whether its hit met the limit on what support runes add, and the one on what artifacts add.
var supports_held_back: bool
var artifacts_held_back: bool


static func build(p_rune: Rune, linked: Array[Rune], character_mods: Array[StatMod]) -> SkillSpec:
	var spec := SkillSpec.new()
	spec.rune = p_rune
	var mods: Array[StatMod] = character_mods.duplicate()
	mods.append(p_rune.level_mod())
	var from_supports: Array[StatMod] = []
	for support: Rune in linked:
		if support.supports(p_rune):
			spec.supports.append(support)
			from_supports.append_array(support.mods)
			from_supports.append(support.level_mod())
		else:
			spec.ignored.append(support)
	mods.append_array(from_supports)
	var from_artifacts: Array[StatMod] = mods.filter(func(mod: StatMod) -> bool: return mod.source == Artifacts.SOURCE)

	var tags := p_rune.tags
	var main := StatMod.total(p_rune.damage, &"damage", mods, tags)
	spec.parts[p_rune.element] = main
	for element: StringName in ELEMENTS:
		var added := StatMod.total(0.0, StringName("added_%s" % element), mods, tags)
		if added > 0.0:
			spec.parts[element] = float(spec.parts.get(element, 0.0)) + main * added
	var kept_of_supports := _kept(p_rune, mods, from_supports, support_gain())
	var kept_of_artifacts := _kept(p_rune, mods, from_artifacts, artifact_gain())
	spec.supports_held_back = kept_of_supports < 1.0
	spec.artifacts_held_back = kept_of_artifacts < 1.0
	for element: StringName in spec.parts:
		spec.parts[element] = float(spec.parts[element]) * kept_of_supports * kept_of_artifacts
	spec.life_on_hit = StatMod.total(0.0, &"life_on_hit", mods, tags)
	spec.crit_chance = StatMod.total(0.0, &"skill_crit", mods, tags)
	spec.cull = StatMod.total(0.0, &"cull", mods, tags)
	spec.cooldown = p_rune.cooldown / maxf(0.1, StatMod.total(1.0, &"speed", mods, tags))
	spec.radius = StatMod.total(p_rune.radius, &"radius", mods, tags)
	if p_rune.shape == Rune.Shape.PROJECTILE:
		spec.projectiles = roundi(StatMod.total(float(p_rune.projectiles), &"projectiles", mods, tags))
		spec.chains = roundi(StatMod.total(float(p_rune.chains), &"chains", mods, tags))
		spec.pierces = roundi(StatMod.total(float(p_rune.pierces), &"pierces", mods, tags))
		spec.returns = StatMod.total(0.0, &"returns", mods, tags) > 0.0
	elif p_rune.shape == Rune.Shape.BOLT:
		spec.chains = roundi(StatMod.total(float(p_rune.chains), &"chains", mods, tags))
	else:
		spec.aftershock = StatMod.total(0.0, &"aftershock", mods, tags)
		spec.pulls = StatMod.total(0.0, &"pull", mods, tags) > 0.0
		spec.burning = StatMod.total(0.0, &"burning", mods, tags)
	return spec


## What the two limits are in this run.
static func support_gain() -> float:
	return Bare.support_gain if Bare.on else SUPPORT_GAIN_MOST


static func artifact_gain() -> float:
	return Bare.artifact_gain if Bare.on else ARTIFACT_GAIN_MOST


## One hit of this rune with these changes, all its elements together.
static func _hit(p_rune: Rune, mods: Array[StatMod]) -> float:
	var added := 0.0
	for element: StringName in ELEMENTS:
		added += maxf(0.0, StatMod.total(0.0, StringName("added_%s" % element), mods, p_rune.tags))
	return StatMod.total(p_rune.damage, &"damage", mods, p_rune.tags) * (1.0 + added)


## The share of a hit that is left when `some` of its changes may add no more than `most` to it: 1 below the limit.
static func _kept(p_rune: Rune, mods: Array[StatMod], some: Array[StatMod], most: float) -> float:
	var with := _hit(p_rune, mods)
	var without := _hit(p_rune, mods.filter(func(mod: StatMod) -> bool: return not some.has(mod)))
	return 1.0 if with <= without * (1.0 + most) else without * (1.0 + most) / with


func hit_damage() -> float:
	var sum := 0.0
	for amount: float in parts.values():
		sum += amount
	return sum


## Rough damage a second against a small group. Leaves out area and what bonuses do on a kill.
func power() -> float:
	# A critical hit deals double, and half of them stay in the fire.
	var hits := maxi(1, projectiles) * (1.0 + 0.5 * (chains + pierces)) * (1.0 + aftershock + 0.5 * burning) * (1.0 + crit_chance)
	# Some of the enemies move out of the way before it comes back.
	return hit_damage() * hits * (1.7 if returns else 1.0) / cooldown
