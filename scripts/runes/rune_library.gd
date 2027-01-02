class_name RuneLibrary
extends RefCounted
## Every rune in the prototype. Tune numbers here.


## What he knows from the start: two skills and a handful of supports. The rest is carved at the rune stone.
const STARTING: Array[StringName] = [&"mjolnir", &"jotunn", &"splinter", &"reach", &"haste", &"ember", &"weight"]

## Ids of the runes the player knows: his own list, which grows as he learns (know). Empty means no one has, and nothing is held back.
static var known: Array[StringName] = []
## The skill rune he chose at the rune stone for his hunts. A hunt turns up that rune and the supports that
## feed it, and no other skill. Empty means no one has chosen, and nothing is held back for it.
static var main: StringName = &""


## From now on a hunt turns up no runes but these. It is the list itself, so what he learns later counts too.
static func know(runes: Array[StringName]) -> void:
	known = runes


## The main rune of the hunts to come.
static func choose(rune: StringName) -> void:
	main = rune


## The runes of the run being played.
static func all() -> Array[Rune]:
	return Tuning.dress(shipped())


static func shipped() -> Array[Rune]:
	return [
		_skill(&"mjolnir", "Mjölnir's Call", "Throw", "Throw a hammer that shocks. Shocked enemies take more damage from later hits.",
			Rune.Shape.PROJECTILE, &"lightning", [&"projectile", &"chain", &"lightning"], 22.0, 0.45, 16.0, Element.COLORS[&"lightning"],
			[0.35, 0.12, 0.35, 0.88, 0.35, 0.3, 0.68, 0.5, 0.68, 0.5, 0.35, 0.7]),
		_skill(&"jotunn", "Jötunn Slam", "Smash", "Smash the ground in front of you.",
			Rune.Shape.SLAM, &"physical", [&"area", &"physical"], 34.0, 0.75, 95.0, Element.COLORS[&"physical"],
			[0.3, 0.88, 0.3, 0.12, 0.3, 0.12, 0.7, 0.35, 0.7, 0.35, 0.7, 0.88]),
		_skill(&"nifl", "Breath of Niflheim", "Frost burst", "Burst of frost around you. Chills and slows.",
			Rune.Shape.NOVA, &"ice", [&"area", &"ice"], 20.0, 1.4, 165.0, Element.COLORS[&"ice"],
			[0.5, 0.1, 0.5, 0.9]),
		_skill(&"storm", "Wrath of Thor", "Chain bolt", "Lightning strikes the enemy nearest your aim and jumps to 3 more. Each jump hits 20% softer. Shocks.",
			Rune.Shape.BOLT, &"lightning", [&"chain", &"lightning", &"bolt"], 26.0, 0.9, 190.0, Element.COLORS[&"lightning"],
			[0.6, 0.1, 0.3, 0.5, 0.3, 0.5, 0.65, 0.5, 0.65, 0.5, 0.35, 0.9]),
		_support(&"splinter", "Splinter", "+2 thrown", "+2 projectiles, 50% less damage.", &"projectile", Color("9d7bea"),
			[0.5, 0.9, 0.5, 0.1, 0.5, 0.5, 0.2, 0.15, 0.5, 0.5, 0.8, 0.15],
			[StatMod.make(&"projectiles", StatMod.Kind.FLAT, 2.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.5)]),
		_support(&"leap", "Leaping Bolt", "+2 jumps", "The skill jumps to 2 more enemies, 25% less damage.", &"chain", Color("6fd08c"),
			[0.65, 0.1, 0.3, 0.4, 0.3, 0.4, 0.7, 0.6, 0.7, 0.6, 0.35, 0.9],
			[StatMod.make(&"chains", StatMod.Kind.FLAT, 2.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.25)]),
		_support(&"reach", "Ymir's Reach", "+22% radius", "22% increased radius.", &"area", Color("e6c84f"),
			[0.5, 0.15, 0.82, 0.5, 0.82, 0.5, 0.5, 0.85, 0.5, 0.85, 0.18, 0.5, 0.18, 0.5, 0.5, 0.15],
			[StatMod.make(&"radius", StatMod.Kind.INCREASED, 0.22)]),
		_support(&"haste", "Berserker's Haste", "+25% speed", "25% increased speed, 10% less damage.", &"", Color("e8e8f0"),
			[0.3, 0.12, 0.3, 0.88, 0.7, 0.12, 0.7, 0.88, 0.3, 0.35, 0.7, 0.65],
			[StatMod.make(&"speed", StatMod.Kind.INCREASED, 0.25), StatMod.make(&"damage", StatMod.Kind.MORE, -0.1)]),
		_support(&"ember", "Fehu's Ember", "+20% fire", "Adds 20% of damage as fire. Fire burns, up to 3 stacks.", &"", Element.COLORS[&"fire"],
			[0.35, 0.1, 0.35, 0.9, 0.35, 0.4, 0.75, 0.15, 0.35, 0.62, 0.75, 0.37],
			[StatMod.make(&"added_fire", StatMod.Kind.FLAT, 0.2)]),
		_support(&"recall", "Gungnir's Return", "Comes back", "Projectiles fly back to you and hit again on the way, 35% less damage.", &"projectile", Color("4fd0d8"),
			[0.3, 0.88, 0.3, 0.12, 0.3, 0.12, 0.72, 0.4, 0.72, 0.4, 0.3, 0.6],
			[StatMod.make(&"returns", StatMod.Kind.FLAT, 1.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.35)]),
		_support(&"fang", "Fenrir's Fang", "+2 pierce", "Projectiles pass through 2 enemies before they stop or jump, 30% less damage.", &"projectile", Color("c3d05a"),
			[0.5, 0.9, 0.5, 0.1, 0.5, 0.1, 0.25, 0.4, 0.5, 0.1, 0.75, 0.4],
			[StatMod.make(&"pierces", StatMod.Kind.FLAT, 2.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.3)]),
		_support(&"echo", "Jörmungandr's Coil", "Hits again", "The same ground is hit again a moment later for 25% of the damage. 10% less damage.", &"area", Color("b98be0"),
			[0.5, 0.1, 0.8, 0.5, 0.8, 0.5, 0.5, 0.9, 0.5, 0.9, 0.2, 0.5, 0.35, 0.5, 0.65, 0.5],
			[StatMod.make(&"aftershock", StatMod.Kind.FLAT, 0.25), StatMod.make(&"damage", StatMod.Kind.MORE, -0.1)]),
		_support(&"weight", "Thor's Weight", "+45% damage", "45% more damage, 20% reduced speed.", &"", Color("e08a8a"),
			[0.5, 0.9, 0.5, 0.35, 0.2, 0.12, 0.8, 0.12, 0.2, 0.12, 0.5, 0.35, 0.8, 0.12, 0.5, 0.35],
			[StatMod.make(&"damage", StatMod.Kind.MORE, 0.45), StatMod.make(&"speed", StatMod.Kind.INCREASED, -0.2)]),
		_support(&"rime", "Skadi's Rime", "+12% ice", "Adds 12% of damage as ice. Ice chills and slows.", &"", Element.COLORS[&"ice"],
			[0.5, 0.1, 0.5, 0.9, 0.2, 0.3, 0.8, 0.7],
			[StatMod.make(&"added_ice", StatMod.Kind.FLAT, 0.12)]),
		_support(&"oath", "Blood Oath", "Heals on hit", "Heals 1 health for each enemy hit, up to 5 each time you use the skill. 20% less damage.", &"", Color("ff5a6e"),
			[0.3, 0.1, 0.3, 0.9, 0.3, 0.1, 0.7, 0.3, 0.7, 0.3, 0.3, 0.5, 0.3, 0.5, 0.7, 0.9],
			[StatMod.make(&"life_on_hit", StatMod.Kind.FLAT, 1.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.2)]),
		_support(&"eye", "Odin's Eye", "+10% crit", "+10% chance of a critical hit with this skill, for double damage. 5% less damage.", &"", Color("e070d0"),
			[0.15, 0.5, 0.5, 0.25, 0.5, 0.25, 0.85, 0.5, 0.85, 0.5, 0.5, 0.75, 0.5, 0.75, 0.15, 0.5, 0.5, 0.4, 0.5, 0.6],
			[StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.1), StatMod.make(&"damage", StatMod.Kind.MORE, -0.05)]),
		_support(&"maw", "Ginnungagap", "Pulls in", "Enemies that are hit are pulled to the middle. 25% less damage.", &"area", Color("7a6cf0"),
			[0.15, 0.15, 0.4, 0.4, 0.85, 0.15, 0.6, 0.4, 0.15, 0.85, 0.4, 0.6, 0.85, 0.85, 0.6, 0.6],
			[StatMod.make(&"pull", StatMod.Kind.FLAT, 1.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.25)]),
		_support(&"pyre", "Surtr's Pyre", "Burns ground", "Leaves fire on the ground, which burns for 30% of the damage over 2 seconds. 10% less damage.", &"area", Element.COLORS[&"fire"],
			[0.5, 0.1, 0.25, 0.6, 0.25, 0.6, 0.5, 0.9, 0.5, 0.9, 0.75, 0.6, 0.75, 0.6, 0.5, 0.1, 0.5, 0.5, 0.5, 0.9],
			[StatMod.make(&"burning", StatMod.Kind.FLAT, 0.3), StatMod.make(&"damage", StatMod.Kind.MORE, -0.1)]),
		# Lightning for any skill, as Fehu's Ember is fire and Skadi's Rime is ice. Last, so the others keep their places.
		_support(&"flash", "Thrud's Flash", "+15% lightning", "Adds 15% of damage as lightning. Lightning shocks.", &"", Element.COLORS[&"lightning"],
			[0.62, 0.1, 0.35, 0.52, 0.35, 0.52, 0.65, 0.48, 0.65, 0.48, 0.38, 0.9],
			[StatMod.make(&"added_lightning", StatMod.Kind.FLAT, 0.15)]),
		# Three that give two things at once, one for each kind of skill. After the others, which keep their places.
		_support(&"volley", "Skirnir's Volley", "+1 and pierce", "+1 projectile, and each passes through 1 more enemy. 40% less damage.", &"projectile", Color("d0a26a"),
			[0.3, 0.9, 0.3, 0.1, 0.7, 0.9, 0.7, 0.1, 0.15, 0.3, 0.3, 0.1, 0.3, 0.1, 0.45, 0.3, 0.55, 0.3, 0.7, 0.1, 0.7, 0.1, 0.85, 0.3],
			[StatMod.make(&"projectiles", StatMod.Kind.FLAT, 1.0), StatMod.make(&"pierces", StatMod.Kind.FLAT, 1.0), StatMod.make(&"damage", StatMod.Kind.MORE, -0.4)]),
		_support(&"tide", "Aegir's Tide", "Wide and fast", "12% increased radius and 12% increased speed. 10% less damage.", &"area", Color("5fb8c8"),
			[0.1, 0.35, 0.3, 0.2, 0.3, 0.2, 0.5, 0.35, 0.5, 0.35, 0.7, 0.2, 0.7, 0.2, 0.9, 0.35, 0.1, 0.7, 0.3, 0.55, 0.3, 0.55, 0.5, 0.7, 0.5, 0.7, 0.7, 0.55, 0.7, 0.55, 0.9, 0.7],
			[StatMod.make(&"radius", StatMod.Kind.INCREASED, 0.12), StatMod.make(&"speed", StatMod.Kind.INCREASED, 0.12), StatMod.make(&"damage", StatMod.Kind.MORE, -0.1)]),
		_support(&"fork", "Mistilteinn", "Jump and crit", "The skill jumps to 1 more enemy, with +8% chance of a critical hit. 20% less damage.", &"chain", Color("a8e06a"),
			[0.5, 0.9, 0.5, 0.5, 0.5, 0.5, 0.2, 0.15, 0.5, 0.5, 0.8, 0.15, 0.5, 0.7, 0.3, 0.55, 0.5, 0.7, 0.7, 0.55],
			[StatMod.make(&"chains", StatMod.Kind.FLAT, 1.0), StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.08), StatMod.make(&"damage", StatMod.Kind.MORE, -0.2)]),
		# One that does what nothing else does: it ends what a hit has left nearly dead.
		_support(&"claim", "Hel's Claim", "Slays the weak", "An enemy a hit leaves under 8% health is slain. Not bosses. 10% less damage.", &"", Color("c8f0a0"),
			[0.5, 0.1, 0.5, 0.9, 0.2, 0.35, 0.8, 0.35, 0.3, 0.9, 0.7, 0.9],
			[StatMod.make(&"cull", StatMod.Kind.FLAT, 0.08), StatMod.make(&"damage", StatMod.Kind.MORE, -0.1)]),
		# Three more for blasts, as the throws and the leaps each got three: half the skills are blasts.
		_support(&"quake", "Hrym's Quake", "Wide, hits again", "10% increased radius, and the same ground is hit again a moment later for 15% of the damage. 15% less damage.", &"area", Color("c8a878"),
			[0.1, 0.5, 0.3, 0.3, 0.3, 0.3, 0.5, 0.7, 0.5, 0.7, 0.7, 0.3, 0.7, 0.3, 0.9, 0.5, 0.2, 0.9, 0.8, 0.9],
			[StatMod.make(&"radius", StatMod.Kind.INCREASED, 0.1), StatMod.make(&"aftershock", StatMod.Kind.FLAT, 0.15), StatMod.make(&"damage", StatMod.Kind.MORE, -0.15)]),
		_support(&"well", "Hvergelmir's Well", "Pulls in, ice", "Enemies that are hit are pulled to the middle, and 10% of damage is added as ice. 25% less damage.", &"area", Color("88c8e8"),
			[0.2, 0.2, 0.8, 0.2, 0.2, 0.2, 0.35, 0.85, 0.8, 0.2, 0.65, 0.85, 0.35, 0.85, 0.65, 0.85, 0.5, 0.35, 0.5, 0.65],
			[StatMod.make(&"pull", StatMod.Kind.FLAT, 1.0), StatMod.make(&"added_ice", StatMod.Kind.FLAT, 0.1), StatMod.make(&"damage", StatMod.Kind.MORE, -0.25)]),
		_support(&"gale", "Hræsvelgr's Gale", "Wide and crit", "12% increased radius, with +6% chance of a critical hit. 10% less damage.", &"area", Color("b0e0c0"),
			[0.1, 0.3, 0.9, 0.3, 0.9, 0.3, 0.75, 0.15, 0.1, 0.55, 0.7, 0.55, 0.1, 0.8, 0.9, 0.8, 0.9, 0.8, 0.75, 0.95],
			[StatMod.make(&"radius", StatMod.Kind.INCREASED, 0.12), StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.06), StatMod.make(&"damage", StatMod.Kind.MORE, -0.1)]),
		# Three more for what is thrown: four supports of their own, and the spear, which does not jump, had the fewest in all.
		_support(&"ullr", "Ullr's Arrow", "+1 thrown, ice", "+1 projectile, and adds 10% of damage as ice. 35% less damage.", &"projectile", Color("a0e0f0"),
			[0.5, 0.9, 0.5, 0.1, 0.5, 0.1, 0.3, 0.3, 0.5, 0.1, 0.7, 0.3, 0.35, 0.75, 0.65, 0.75],
			[StatMod.make(&"projectiles", StatMod.Kind.FLAT, 1.0), StatMod.make(&"added_ice", StatMod.Kind.FLAT, 0.1), StatMod.make(&"damage", StatMod.Kind.MORE, -0.35)]),
		_support(&"barb", "Gleipnir's Barb", "Pierce and crit", "Projectiles pass through 1 more enemy, with +8% chance of a critical hit. 20% less damage.", &"projectile", Color("e0c0a0"),
			[0.2, 0.8, 0.8, 0.2, 0.8, 0.2, 0.55, 0.2, 0.8, 0.2, 0.8, 0.45, 0.45, 0.55, 0.3, 0.4],
			[StatMod.make(&"pierces", StatMod.Kind.FLAT, 1.0), StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.08), StatMod.make(&"damage", StatMod.Kind.MORE, -0.2)]),
		_support(&"hail", "Hrungnir's Hail", "+3 thrown, fast", "+3 projectiles and 12% increased speed. 60% less damage.", &"projectile", Color("b8b8d0"),
			[0.2, 0.15, 0.2, 0.5, 0.5, 0.3, 0.5, 0.65, 0.8, 0.45, 0.8, 0.8, 0.35, 0.6, 0.35, 0.9],
			[StatMod.make(&"projectiles", StatMod.Kind.FLAT, 3.0), StatMod.make(&"speed", StatMod.Kind.INCREASED, 0.12), StatMod.make(&"damage", StatMod.Kind.MORE, -0.6)]),
		# Three more for skills that jump: they had two supports of their own, the fewest of any kind of skill.
		_support(&"skein", "Norn's Skein", "Jump and haste", "The skill jumps to 1 more enemy, with 12% increased speed. 25% less damage.", &"chain", Color("d0b0f0"),
			[0.2, 0.2, 0.8, 0.5, 0.8, 0.5, 0.2, 0.8, 0.2, 0.2, 0.2, 0.8],
			[StatMod.make(&"chains", StatMod.Kind.FLAT, 1.0), StatMod.make(&"speed", StatMod.Kind.INCREASED, 0.12), StatMod.make(&"damage", StatMod.Kind.MORE, -0.25)]),
		_support(&"ire", "Storm's Ire", "Jump and lightning", "The skill jumps to 1 more enemy and adds 10% of damage as lightning. 25% less damage.", &"chain", Element.COLORS[&"lightning"],
			[0.6, 0.1, 0.35, 0.45, 0.35, 0.45, 0.65, 0.55, 0.65, 0.55, 0.4, 0.9],
			[StatMod.make(&"chains", StatMod.Kind.FLAT, 1.0), StatMod.make(&"added_lightning", StatMod.Kind.FLAT, 0.1), StatMod.make(&"damage", StatMod.Kind.MORE, -0.25)]),
		_support(&"errand", "Ratatosk's Errand", "+3 jumps, slow", "The skill jumps to 3 more enemies. 20% reduced speed, 30% less damage.", &"chain", Color("d9955a"),
			[0.15, 0.7, 0.4, 0.3, 0.4, 0.3, 0.6, 0.7, 0.6, 0.7, 0.85, 0.3],
			[StatMod.make(&"chains", StatMod.Kind.FLAT, 3.0), StatMod.make(&"speed", StatMod.Kind.INCREASED, -0.2), StatMod.make(&"damage", StatMod.Kind.MORE, -0.3)]),
		# Three that trade one thing for another in ways the others do not.
		_support(&"focus", "Vidar's Heel", "Small and hard", "20% reduced radius, 22% more damage.", &"area", Color("d8a070"),
			[0.5, 0.1, 0.5, 0.6, 0.3, 0.4, 0.5, 0.6, 0.7, 0.4, 0.5, 0.6, 0.2, 0.85, 0.8, 0.85],
			[StatMod.make(&"radius", StatMod.Kind.INCREASED, -0.2), StatMod.make(&"damage", StatMod.Kind.MORE, 0.22)]),
		_support(&"mercy", "Eir's Mercy", "Heal and haste", "Heals 1 health for each enemy hit, up to 5 each time you use the skill, and 10% increased speed. 20% less damage.", &"", Color("7fe0b0"),
			[0.5, 0.15, 0.5, 0.85, 0.15, 0.5, 0.85, 0.5],
			[StatMod.make(&"life_on_hit", StatMod.Kind.FLAT, 1.0), StatMod.make(&"speed", StatMod.Kind.INCREASED, 0.1), StatMod.make(&"damage", StatMod.Kind.MORE, -0.2)]),
		_support(&"kiss", "Hel's Kiss", "Ice and crit", "Adds 8% of damage as ice, with +5% chance of a critical hit. 5% less damage.", &"", Color("b0c8ff"),
			[0.5, 0.1, 0.5, 0.9, 0.15, 0.3, 0.85, 0.7, 0.15, 0.7, 0.85, 0.3],
			[StatMod.make(&"added_ice", StatMod.Kind.FLAT, 0.08), StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.05), StatMod.make(&"damage", StatMod.Kind.MORE, -0.05)]),
		# Two that trade one thing for another, for any skill: quick and keen, or slow and heavy.
		_support(&"gold", "Sif's Gold", "Crit and haste", "+6% chance of a critical hit and 8% increased speed. 8% less damage.", &"", Color("f0d060"),
			[0.2, 0.15, 0.35, 0.9, 0.5, 0.1, 0.5, 0.9, 0.8, 0.15, 0.65, 0.9],
			[StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.06), StatMod.make(&"speed", StatMod.Kind.INCREASED, 0.08), StatMod.make(&"damage", StatMod.Kind.MORE, -0.08)]),
		_support(&"rage", "Modi's Rage", "Slow and heavy", "25% more damage. 15% reduced speed.", &"", Color("e06050"),
			[0.2, 0.2, 0.8, 0.2, 0.8, 0.2, 0.5, 0.5, 0.5, 0.5, 0.8, 0.8, 0.8, 0.8, 0.2, 0.8],
			[StatMod.make(&"damage", StatMod.Kind.MORE, 0.25), StatMod.make(&"speed", StatMod.Kind.INCREASED, -0.15)]),
		# A fifth skill: Jötunn Slam's shape in fire. Last, so the others keep their places.
		# A hit of fire burns for as much again over two seconds (Ailments.BURN_FRACTION), so the hit itself is well under
		# the Jötunn's 34: 20 and 20 more in burning is a little over it, paid late.
		_skill(&"surtr", "Surtr's Fall", "Fire smash", "Bring fire down on the ground in front of you. Burns, up to 3 stacks.",
			Rune.Shape.SLAM, &"fire", [&"area", &"fire"], 20.0, 0.75, 95.0, Element.COLORS[&"fire"],
			[0.5, 0.1, 0.5, 0.9, 0.25, 0.3, 0.75, 0.3, 0.3, 0.9, 0.5, 0.65, 0.5, 0.65, 0.7, 0.9]),
		# A sixth skill: a thrown thing of ice. It does not leap as the hammer does (no chain tag), so it is built
		# with what makes thrown things pass through. Last, so the others keep their places.
		_skill(&"hrim", "Hrímnir's Spear", "Ice throw", "Throw a spear of ice. Chills and slows.",
			Rune.Shape.PROJECTILE, &"ice", [&"projectile", &"ice", &"spear"], 24.0, 0.5, 16.0, Element.COLORS[&"ice"],
			[0.15, 0.85, 0.85, 0.15, 0.85, 0.15, 0.6, 0.2, 0.85, 0.15, 0.8, 0.4]),
		# A seventh skill: a heavy spear of no element that goes through a line of them. Slow, and it does not leap,
		# so it is built on what feeds a throw, as the ice spear is, but it asks him to line his enemies up.
		_piercing(_skill(&"lance", "Gungnir's Flight", "Piercing throw", "Throw a heavy spear that passes through 3 enemies. Slow.",
			Rune.Shape.PROJECTILE, &"physical", [&"projectile", &"physical", &"spear", &"lance"], 38.0, 0.9, 16.0, Element.COLORS[&"physical"],
			[0.1, 0.5, 0.9, 0.5, 0.9, 0.5, 0.7, 0.3, 0.9, 0.5, 0.7, 0.7, 0.3, 0.35, 0.3, 0.65]), 3),
		# Two more that give two things at once, for any skill: two elements, or fire with a keen edge as Hel's Kiss
		# is ice with one. Last, so the others keep their places.
		_support(&"spite", "Loki's Spite", "Fire and lightning", "Adds 10% of damage as fire and 10% as lightning. 8% less damage.", &"", Color("ffb060"),
			[0.3, 0.9, 0.3, 0.2, 0.3, 0.2, 0.5, 0.45, 0.7, 0.1, 0.55, 0.5, 0.55, 0.5, 0.75, 0.5, 0.75, 0.5, 0.6, 0.9],
			[StatMod.make(&"added_fire", StatMod.Kind.FLAT, 0.1), StatMod.make(&"added_lightning", StatMod.Kind.FLAT, 0.1), StatMod.make(&"damage", StatMod.Kind.MORE, -0.08)]),
		_support(&"glare", "Sól's Glare", "Fire and crit", "Adds 8% of damage as fire, with +5% chance of a critical hit. 5% less damage.", &"", Color("ffd27a"),
			[0.5, 0.3, 0.7, 0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.7, 0.3, 0.5, 0.3, 0.5, 0.5, 0.3, 0.5, 0.05, 0.5, 0.18, 0.5, 0.82, 0.5, 0.95, 0.05, 0.5, 0.18, 0.5, 0.82, 0.5, 0.95, 0.5],
			[StatMod.make(&"added_fire", StatMod.Kind.FLAT, 0.08), StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.05), StatMod.make(&"damage", StatMod.Kind.MORE, -0.05)]),
		# The third of its kind: lightning with a keen edge, as Hel's Kiss is ice and Sól's Glare fire. Last, so the others keep their places.
		_support(&"spark", "Magni's Spark", "Lightning and crit", "Adds 8% of damage as lightning, with +5% chance of a critical hit. 5% less damage.", &"", Color("c8b8ff"),
			[0.6, 0.05, 0.3, 0.5, 0.3, 0.5, 0.6, 0.5, 0.6, 0.5, 0.35, 0.95, 0.75, 0.2, 0.9, 0.2, 0.82, 0.12, 0.82, 0.28],
			[StatMod.make(&"added_lightning", StatMod.Kind.FLAT, 0.08), StatMod.make(&"skill_crit", StatMod.Kind.FLAT, 0.05), StatMod.make(&"damage", StatMod.Kind.MORE, -0.05)]),
	]


## The runes a run can turn up: of the ones he knows, those that have a place in it. Everything, while nobody has said
## what he knows.
static func pool() -> Array[Rune]:
	return all().filter(func(rune: Rune) -> bool: return not Bare.NO_RUNES.has(rune.id) and (known.is_empty() or known.has(rune.id)))


## The skill runes he knows, in the game's order: the ones he can choose his main rune from.
static func known_skills(p_known: Array[StringName]) -> Array[Rune]:
	return all().filter(func(rune: Rune) -> bool: return rune.is_skill() and p_known.has(rune.id))


static func find(id: StringName) -> Rune:
	for rune: Rune in all():
		if rune.id == id:
			return rune
	return null


static func _skill(id: StringName, title: String, short: String, text: String, shape: Rune.Shape, element: StringName,
		tags: Array[StringName], damage: float, cooldown: float, radius: float, color: Color, strokes: Array) -> Rune:
	var rune := _base(id, title, short, text, color, strokes)
	rune.kind = Rune.Kind.SKILL
	rune.shape = shape
	rune.element = element
	rune.tags = tags
	rune.damage = damage
	rune.cooldown = cooldown
	rune.radius = radius
	rune.per_level = 0.15
	if shape == Rune.Shape.BOLT:
		rune.chains = int(SkillSpec.BOLT_JUMPS)
	rune.falloff = 1.0 - SkillSpec.BOLT_FALLOFF if shape == Rune.Shape.BOLT else 0.0
	return rune


## A thrown skill that passes through this many with no support.
static func _piercing(rune: Rune, through: int) -> Rune:
	rune.pierces = through
	return rune


static func _support(id: StringName, title: String, short: String, text: String, needs_tag: StringName, color: Color,
		strokes: Array, mods: Array[StatMod]) -> Rune:
	var rune := _base(id, title, short, text, color, strokes)
	rune.kind = Rune.Kind.SUPPORT
	rune.needs_tag = needs_tag
	rune.mods = mods
	rune.per_level = 0.025
	return rune


static func _base(id: StringName, title: String, short: String, text: String, color: Color, strokes: Array) -> Rune:
	var rune := Rune.new()
	rune.id = id
	rune.title = title
	rune.short = short
	rune.description = text
	rune.color = color
	for i: int in range(0, strokes.size(), 2):
		rune.glyph.append(Vector2(strokes[i], strokes[i + 1]))
	return rune
