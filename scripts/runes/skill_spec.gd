class_name SkillSpec
extends RefCounted
## A skill rune with its linked supports already worked out.

var rune: Rune
var supports: Array[Rune] = []
## Linked, but the skill lacks the tag they need.
var ignored: Array[Rune] = []
## Damage of one hit, by element.
var parts: Dictionary = {}
var cooldown: float
var projectiles: int
var chains: int
var radius: float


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
	var added_fire := StatMod.total(0.0, &"added_fire", mods, tags)
	if added_fire > 0.0:
		spec.parts[&"fire"] = float(spec.parts.get(&"fire", 0.0)) + main * added_fire
	spec.cooldown = p_rune.cooldown / maxf(0.1, StatMod.total(1.0, &"speed", mods, tags))
	spec.radius = StatMod.total(p_rune.radius, &"radius", mods, tags)
	if p_rune.shape == Rune.Shape.PROJECTILE:
		spec.projectiles = roundi(StatMod.total(1.0, &"projectiles", mods, tags))
		spec.chains = roundi(StatMod.total(0.0, &"chains", mods, tags))
	return spec


func hit_damage() -> float:
	var sum := 0.0
	for amount: float in parts.values():
		sum += amount
	return sum


## Rough damage a second against a small group. Leaves out area and what bonuses do on a kill.
func power() -> float:
	return hit_damage() * maxi(1, projectiles) * (1.0 + 0.5 * chains) / cooldown
