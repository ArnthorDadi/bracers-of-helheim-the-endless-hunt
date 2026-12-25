class_name SkillSpec
extends RefCounted
## A skill rune with its linked supports already worked out.

## Enemies a bolt of lightning jumps to with no support, and what is left of its damage after each jump.
const BOLT_JUMPS := 3.0
const BOLT_FALLOFF := 0.8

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


static func build(p_rune: Rune, linked: Array[Rune], character_mods: Array[StatMod]) -> SkillSpec:
	var spec := SkillSpec.new()
	spec.rune = p_rune
	var mods: Array[StatMod] = character_mods.duplicate()
	mods.append(p_rune.level_mod())
	for support: Rune in linked:
		if support.supports(p_rune):
			spec.supports.append(support)
			mods.append_array(support.mods)
			mods.append(support.level_mod())
		else:
			spec.ignored.append(support)

	var tags := p_rune.tags
	var main := StatMod.total(p_rune.damage, &"damage", mods, tags)
	spec.parts[p_rune.element] = main
	for element: StringName in [&"fire", &"ice", &"lightning"]:
		var added := StatMod.total(0.0, StringName("added_%s" % element), mods, tags)
		if added > 0.0:
			spec.parts[element] = float(spec.parts.get(element, 0.0)) + main * added
	spec.life_on_hit = StatMod.total(0.0, &"life_on_hit", mods, tags)
	spec.crit_chance = StatMod.total(0.0, &"skill_crit", mods, tags)
	spec.cull = StatMod.total(0.0, &"cull", mods, tags)
	spec.cooldown = p_rune.cooldown / maxf(0.1, StatMod.total(1.0, &"speed", mods, tags))
	spec.radius = StatMod.total(p_rune.radius, &"radius", mods, tags)
	if p_rune.shape == Rune.Shape.PROJECTILE:
		spec.projectiles = roundi(StatMod.total(1.0, &"projectiles", mods, tags))
		spec.chains = roundi(StatMod.total(0.0, &"chains", mods, tags))
		spec.pierces = roundi(StatMod.total(float(p_rune.pierces), &"pierces", mods, tags))
		spec.returns = StatMod.total(0.0, &"returns", mods, tags) > 0.0
	elif p_rune.shape == Rune.Shape.BOLT:
		spec.chains = roundi(StatMod.total(BOLT_JUMPS, &"chains", mods, tags))
	else:
		spec.aftershock = StatMod.total(0.0, &"aftershock", mods, tags)
		spec.pulls = StatMod.total(0.0, &"pull", mods, tags) > 0.0
		spec.burning = StatMod.total(0.0, &"burning", mods, tags)
	return spec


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
