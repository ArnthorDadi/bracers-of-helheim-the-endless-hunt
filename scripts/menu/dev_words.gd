class_name DevWords
## What the dev menu says about each thing: what it does, and what it comes to in this run now.

const NUMBERS: Dictionary[StringName, String] = {
	&"crit": "Chance that a hit is critical and deals double damage. 0.25 is one hit in four.",
	&"support_gain": "The most all your support runes together may add to one hit. 0.6 is 60% more. However strong you make their damage or added fire, ice and lightning, the hit stops here, so raise this when a support rune seems to do nothing more.",
	&"artifact_gain": "The most all your artifacts together may add to one hit. 0.4 is 40% more. Raise it when a stronger artifact changes nothing.",
	&"spear_reach": "Only for Hrimnir's Spear as your main rune. How far a thrust reaches. It hits everyone on the way. The third thrust reaches a little further, and one right after a dash much further.",
	&"spear_heavy": "Only for Hrimnir's Spear. What the third thrust in a row deals, in percent of the spear's Damage. The first two deal 100.",
	&"spear_charge": "Only for Hrimnir's Spear. How long you hold the attack button before letting go spins the spear around you. Attack speed shortens it.",
	&"spear_spin": "Only for Hrimnir's Spear. What the spin deals to everyone around you, in percent of the spear's Damage.",
	&"spear_spin_reach": "Only for Hrimnir's Spear. How far around you the spin hits. You are about 30 wide.",
	&"spear_throw": "Only for Hrimnir's Spear. What the thrown spear deals to everyone it passes, in percent of its Damage. It deals it again on the way back.",
	&"spear_throw_reach": "Only for Hrimnir's Spear. How far the thrown spear flies before it lands. A wall stops it sooner.",
	&"health": "Your full health. An enemy's Damage is taken straight from it. No single hit can take more than half of it, and after a hit nothing can hurt you for 0.4 seconds. You start a run with all of it, and bring what is left from stage to stage. Only a Spring of Eir and the artifact Eldhrimnir give any back.",
	&"run_speed": "How fast you run. When you run without attacking for a moment you build up a sprint, 38% faster.",
	&"dodges": "How many dodges you can hold. A dodge is a quick dash, and nothing hurts you while it lasts.",
	&"dodge_wait": "Seconds until a used dodge is back.",
	&"pack": "How many enemies stand in each group that waits on the map. Up to four more stand with them, by chance. The first groups of a run are smaller. A room of the way has two groups, a great one three, and a side room none. All of a room must fall before its doors open.",
	&"spikes": "How much health a spike plate in the floor takes from you. Plates lie in barrows. From enemies it takes about a third of their health.",
	&"shock": "The most health lightning takes from you when you strike an enemy in the same water you stand in. A weak hit takes less. You are soaked there, so what that adds comes on top.",
	&"touch_reach": "How close an enemy or boss must be to hurt you by contact alone, without an attack. 0 is only when you touch. 18 is about a step away. One enemy does it at most once a second, and never while it winds up an attack.",
	&"touch_share": "How much contact with an enemy takes from you, in percent of its Damage on the enemy page. 50 is half of a hit. Bosses go by the number below instead.",
	&"boss_near": "How long bosses warn you before a melee attack: Hrodvar's slam and leap, Gullveig's staff, Garm's bite and charge. 100 is how long it was at first, lower is less time to react.",
	&"boss_far": "How long bosses warn you before a ranged attack: Hrodvar's axe and ground split, Gullveig's spears and curses. 100 is how long it was at first, lower is less time to react.",
	&"boss_touch": "Contact with a boss takes this many times what contact with a Draugr takes. The Damage of the boss is only for its attacks.",
	&"length": "How many stages you must clear to win. Every three stages are a phase, with each place once. On the third stage of each phase you fight all the bosses so far: three, then six, then nine. The bosses of phase 2 have a new attack. In phase 3 champions hold the first two arenas.",
	&"round_health": "How much more health every enemy and boss has in phase 2, in percent of the numbers on the enemy page. Phase 3 adds it twice. 0 keeps them the same all the way. A phase is three stages.",
	&"round_damage": "How much more every hit takes from you in phase 2, in percent of the numbers on the enemy page. Phase 3 adds it twice. 0 keeps them the same all the way.",
	&"round_pack": "How many more enemies stand in each group in phase 2. Phase 3 adds it twice.",
	&"champions": "How many elites wait in the arena of stages 7 and 8, where no boss stands. All must fall to open the way on. No two are alike.",
	&"lords_most": "The most bosses that stand at once on stages 3, 6 and 9. The next joins when the last to come is at half health, or when fewer than two are left, but never past this number.",
	&"champion_health": "The health of each champion, before what the phase adds. Their damage and speed are those of their elite on the enemy page.",
	&"patches": "How many patches lie on the floor of each stage. Mud and some water in barrows, lava and some mud in forges, ice and some water in the ice. On ice you slide straight on and cannot turn until you are off it or hit a wall. Water slows to 75%, carries lightning and soaks you and enemies. 0 is none.",
	&"chests": "In how many side rooms of a stage a golden chest stands, with a pink light in the way there. You take one of three artifacts from it and keep it until the run ends. A stage has as many side rooms as it has chests, and one more for a healing spring and for a shrine. 0 is none.",
	&"boss_runes": "How many support runes a fallen boss lays out. You take one and it goes into your bracer until the run ends. With four supports it takes the place of one, and a rune you have already gains levels. After champions you choose an artifact instead. 0 is none.",
	&"monuments": "In how many rooms of a stage a great monument stands, like a skull, a tree or a statue. They are only to look at and to know a room by, but nobody walks through one. The first room has none. 0 is none.",
	&"plates": "How many spike plates lie on the floor of a barrow. They hurt whoever steps on them, enemies most. 0 is none.",
	&"mud_speed": "How much of your speed you keep in mud. 55 is a little over half. Enemies in mud keep the same share of theirs.",
	&"mud_dodge": "How far a dash goes with mud on your boots. 50 is half as far. It lasts as long, so nothing hurts you for just as long. A dash begun before the mud is not shortened.",
	&"mud_time": "How many seconds the mud stays on your boots after you leave it. You are slow and your dash is short until it is off.",
	&"lava_damage": "How much health lava takes from you each time it burns you. It burns at once when you step in, and again for as long as you stay. A dash crosses it unhurt. 0 only slows.",
	&"lava_foes": "How much health lava takes from an enemy each time it burns it, as often as it burns you. Enemies that have not noticed you yet do not burn, and neither do those in the middle of a leap. 0 only slows them.",
	&"lava_wait": "How many seconds pass between two burns while you or an enemy stand in lava. Lower hurts more. Stepping out and in again does not make it burn sooner.",
	&"lava_speed": "How much of your speed you keep in lava. 55 is a little over half. Enemies in lava keep the same share of theirs.",
	&"soak_time": "How many seconds you and enemies stay soaked after leaving water. Blue drops show who is. Lightning does more to the soaked and fire does less. 0 is only while standing in it.",
	&"soak_lightning": "How much more damage lightning does to anyone soaked, in percent. 50 is half as much again. Of what hurts you, lightning in the water you stand in counts.",
	&"soak_fire": "How much less damage fire does to anyone soaked, in percent. 100 is none at all. Of what hurts you, lava and the burst of a Volatile elite count.",
	&"minutes": "How long you have on each stage. When the time is up you die. 0 is no clock at all.",
	&"fights": "How many rooms of each stage hold enemies in phase 1. A stage has more rooms than these: the first one, the boss's, and one for each chest, shrine and spring. You need not clear them all to reach the boss.",
	&"round_fights": "How many more rooms with enemies each phase adds.",
	&"shrine_chance": "How likely each stage is to have a shrine of Hel, in a side room with a red light in the way there. Her chest offers three artifacts for some of your health. 0 is never.",
	&"shrine_price": "How much of your full health the chest in a shrine of Hel takes when you open it, in percent. With too little left you cannot open it, so it never kills you.",
	&"spring_share": "How much of your full health the Spring of Eir gives back, in percent. It stands in a side room with a green light in the way there, and works once. 30 is what a rest gives in Slay the Spire 2.",
	&"spring_chance": "How likely each stage of phase 2 and 3 is to have a healing spring. At 33 a run has two on average, and about one run in eleven has none. Phase 1 never has one.",
	&"spring_more": "How much is added to that chance when you come to a stage with less than a tenth of your health. 0 is the same chance for everyone.",
}
## What each number inside a rune, an artifact or an upgrade does.
const PARTS: Dictionary[StringName, String] = {
	&"damage": "How much it changes the damage of each hit. Below 0 is a price: -50 is half as much.",
	&"speed": "How much faster you attack. 100 is twice as often. Below 0 is slower.",
	&"radius": "How much wider smashes and bursts reach, how much thicker thrown weapons are, and how far lightning jumps. Below 0 is smaller.",
	&"projectiles": "How many more are thrown at once. Each hits by itself.",
	&"chains": "How many more enemies it jumps to after the first.",
	&"pierces": "How many more enemies a thrown weapon goes through before it stops or jumps.",
	&"added_fire": "Fire damage added to each hit, as a share of its damage.",
	&"added_ice": "Ice damage added to each hit, as a share of its damage.",
	&"added_lightning": "Lightning damage added to each hit, as a share of its damage.",
	&"returns": "1: what you throw flies back to you and hits again on the way. 0: it does not.",
	&"pull": "1: enemies that are hit are pulled to the middle. 0: they are not.",
	&"warn": "1: the map shows where ambushes wait. 0: it does not.",
	&"aftershock": "The same ground is hit again a moment later, for this share of the damage. 0 is no second hit.",
	&"burning": "Fire is left on the ground, and burns whoever stands in it for this share of the damage. 0 is none.",
	&"cull": "An enemy that a hit leaves with less health than this dies at once. Not bosses.",
	&"life_on_hit": "Health you get back for each enemy hit. One use never gives more than 5.",
	&"skill_crit": "Added chance that a hit of this skill is critical and deals double damage.",
	&"crit_chance": "Added chance that a hit is critical and deals double damage.",
	&"max_health": "Health added to your full health. Below 0 takes some away.",
	&"damage_taken": "How much it changes all damage you take. Below 0 is less damage, which is good. Above 0 is a price.",
	&"regen": "Health you get back each second.",
	&"life_on_kill": "Health you get back for each enemy that dies.",
	&"pickup": "How much further off experience flies to you.",
	&"sight": "How much further around you the map is uncovered.",
	&"dodge_length": "How much further a dodge carries you.",
	&"dodge_recharge": "How much faster a used dodge comes back. Below 0 is slower.",
	&"stage_time": "Seconds added to the time you have on each stage.",
	&"shard_worth": "How much more experience each piece gives.",
	&"dodges": "How many more dodges you can hold.",
	&"move_speed": "How much faster you run. Below 0 is slower.",
	&"feast": "How many enemies must die for 1 more full health, which also heals 1. It lasts until the run ends, and the count goes on from stage to stage.",
	&"spring": "How much more health a Spring of Eir gives back, as a share of what it gives without this.",
	&"explode": "Enemies burst as they die and hurt those beside them, for this share of their own full health.",
	&"fire_trail": "Your dodge leaves fire on the ground that burns for this share of your hardest hit.",
	&"find": "How much more often the better upgrades are offered at a level.",
	&"per_level": "Damage added for each level after the first. For a main rune it is a share of the rune's own damage. For a support rune it is how much harder your main rune hits.",
	&"first": "Experience you need to go from level 1 to level 2.",
	&"step": "How much more each level needs than the one before it.",
	&"rerolls": "How many times in one run you may swap the three choices for new ones.",
	&"skip": "What you get for taking none of the three: this share of the experience the next level needs.",
	&"odds": "How often a common enemy leaves experience when it dies.",
	&"odds_rare": "How often a rarer kind leaves experience. Elites and bosses always do.",
	&"pays": "Experience from what a common enemy leaves.",
	&"pays_rare": "Experience from what a rarer kind leaves.",
	&"pays_elite": "Experience from an elite.",
	&"pays_boss": "Experience from a boss.",
	&"chance_1": "How often an upgrade is offered as rare. What the three chances leave over is common.",
	&"chance_2": "How often an upgrade is offered as epic.",
	&"chance_3": "How often an upgrade is offered as legendary.",
	&"times_0": "What a common upgrade gives: this many times its own number.",
	&"times_1": "What a rare upgrade gives: this many times its own number.",
	&"times_2": "What an epic upgrade gives: this many times its own number.",
	&"times_3": "What a legendary upgrade gives: this many times its own number.",
	&"held": "How many different side weapons you can have at once. 0 switches them off.",
	&"offered": "How often one of the three choices is a side weapon. The first level always offers one.",
	&"share": "How hard a side weapon hits at level 1, as a share of that rune's own damage as a main rune.",
	&"grows": "How much of that share each further level of it adds.",
	&"most": "The highest level of a side weapon. After that it is not offered again.",
	&"gain": "The most your upgrades and artifacts together may add to a side weapon's hit.",
}
## Those that say something else for a main rune, whose numbers are its own and not added to anything.
const OWN_PARTS: Dictionary[StringName, String] = {
	&"damage": "What one hit takes from an enemy's health, at level 1 and with nothing else on you.",
	&"cooldown": "Seconds between two attacks. Your damage a second is Damage divided by this number, so a longer wait here makes you weaker.",
	&"radius": "How far a smash or burst reaches, how thick a thrown weapon is, or how far lightning can jump.",
	&"projectiles": "How many are thrown at once, before runes and artifacts. Each locks on to an enemy of its own while there are enough.",
	&"chains": "How many enemies it jumps to after the first.",
	&"falloff": "How much of its damage is lost with each jump. 0 hits all of them as hard, 100 leaves nothing after the first.",
}
const SPEAR_PARTS: Dictionary[StringName, String] = {
	&"cooldown": "Seconds between two thrusts. After the third you wait twice as long.",
	&"radius": "How wide a thrust and the thrown spear are. Enemies are hit when they touch it.",
	&"projectiles": "How many points a thrust has, side by side, and how many spears are thrown.",
	&"chains": "How many more enemies the frost of a thrust leaps to.",
}
const GROUPS: Dictionary[StringName, String] = {
	&"levels": "How much experience each level needs, and what you can do when you like none of the choices.",
	&"shards": "Experience lies where an enemy fell, and you pick it up. This is how often it is there and how much it gives.",
	&"rarity": "Every upgrade is offered as common, rare, epic or legendary. The better, the more it gives.",
	&"side": "Side weapons are other main runes that fire by themselves at whoever is near. A level can offer one, or a level more of one you have. They use the damage and wait of their rune, so what you change on the Runes page holds for them too.",
}
const RISES: Dictionary[StringName, String] = {
	&"might": "More damage with every hit, side weapons too.", &"hide": "More health. It makes room for more, but does not heal you.", &"eye": "A better chance of critical hits, which deal double damage.",
	&"wind": "You attack faster, and so do your side weapons.", &"stride": "You run faster.", &"blood": "You heal slowly, all the time.",
	&"grit": "All damage you take is less.", &"breadth": "Smashes and bursts reach further, thrown weapons are thicker, lightning jumps further.",
}
const KIND_COLUMNS: Array[String] = [
	"Its health in the first three stages. Later phases add to it (Stages page). Your hits take their damage from it.",
	"What one hit takes from your health. 0 makes it harmless.",
	"How fast it moves. You run at %d. It does not make it attack more often.",
	"The first stage this kind comes on. From there it comes on every stage. 1 is from the start, 11 is never.",
]
const KINDS: Dictionary[StringName, String] = {
	&"draugr": "The common dead. Walks up to you and claws. About half of every group.",
	&"archer": "Keeps its distance and shoots where you are heading. A red line shows the shot: step off it. From stage 3 it shoots twice in a row. ",
	&"leaper": "Crouches far away, then jumps to where you stood. A ring shows where it lands: step aside. Close up it claws.",
	&"spearman": "Stops a few steps away and plants its feet. A red strip shows where the spear will go: step to the side, then hit it while it stands open.",
	&"muspel": "Only in the forges (stages 2, 5 and 8). Sweeps a burning sword through the red slice before it, and the ground there burns for 2 seconds, a fifth of its damage each time. Step back or behind it. Lava does nothing to it, and fire half.",
	&"bloated": "Slow and tough. Bursts a moment after it dies, or once it reaches you, and hurts everyone near, its own kind too.",
	&"warlock": "Stands back. Heals the two most wounded and those beside them for 30% of their health, and shoots a bolt along a line it shows first. Kill it first.",
	&"wolf": "Fast and weak, comes in packs. Circles you, crouches, then leaps at where you are heading. Turn or stop when it crouches.",
	&"chanter": "Never attacks, but it hurts to run into. Enemies inside its ring take only 40% of your damage. Kill it first.",
	&"shield_bearer": "Its shield stops 88% of hits from the front. Hit it as it swings, or from the side or behind.",
	&"hexer": "Stands back and lays a circle under you, again and again. It goes off a moment later: keep moving.",
	&"swift": "Elite: a large, yellow enemy with a name over it, faster than you. Whatever kind it is, it has these numbers.",
	&"hulking": "Elite: the largest and slowest, with the most health and the hardest hit. Whatever kind it is, it has these numbers.",
	&"ancient": "Elite: large and violet, tough and a little fast. Whatever kind it is, it has these numbers.",
	&"volatile": "Elite: large and orange. Bursts a moment after it dies: step back. Whatever kind it is, it has these numbers.",
	&"twin": "Elite: large and green. Two common ones rise where it falls. Whatever kind it is, it has these numbers.",
	&"jarl": "Boss of stages 1 and 4, and one of those on stages 3, 6 and 9. Slams the ground around him, leaps at you, calls Draugr as he is hurt, then throws his axe.",
	&"seer": "Boss of stages 2 and 5, and one of those on stages 3, 6 and 9. Keeps away, throws a fan of bone spears, lays curses under you, and is suddenly elsewhere when you get close.",
	&"garm": "One of the bosses on stages 3, 6 and 9. A huge hound. Charges the length of the arena along a strip he shows first, bites up close, and calls wolves.",
}
const AILMENTS := "Burn, chill and shock are switched off in this run, so here it only deals the damage."


## What a number does, how it ships and how far it goes.
static func number(row: Array) -> String:
	return "%s\nThe game ships with %s. You can set %s to %s." % [NUMBERS[row[0]], _short(Bare.shipped(row[0])), _short(row[3]), _short(row[4])]


static func number_now(main: Main, id: StringName) -> String:
	var level := main.level
	var player := main.player
	match id:
		&"spear_reach", &"spear_heavy", &"spear_charge", &"spear_spin", &"spear_spin_reach", &"spear_throw", &"spear_throw_reach":
			return skill(main) if main.bare == Spear.RUNE else "You do not have the spear now. Choose it as the main rune on the Runes page."
		&"crit", &"support_gain", &"artifact_gain":
			return skill(main) + "\n" + enemy(main, &"draugr")
		&"health":
			return "You have %d health.\n%s\n%s" % [roundi(player.max_health()), _hits_you(main, &"draugr"), _hits_you(main, _boss(main))]
		&"run_speed":
			return "You run at %d, and at %d in a sprint.\nA Draugr moves at about %d, the boss at %d." % [roundi(player.run_speed()), roundi(player.run_speed() * (1.0 + Player.SPRINT)),
				roundi(Bare.numbers_of(&"draugr").z), roundi(Bare.numbers_of(_boss(main)).z)]
		&"dodges", &"dodge_wait":
			return "You hold %d, and each is back after %.1f seconds." % [player.max_dodges(), player.dodge_refill()]
		&"pack":
			return "A group has %d to %d enemies in this phase.\n%d enemies are on the map now." % [Bare.pack + Bare.round_pack * (Bare.round_of(level.depth) - 1), Bare.pack + Bare.round_pack * (Bare.round_of(level.depth) - 1) + 4, level.enemies.size()]
		&"round_health", &"round_damage":
			var each: Array[String] = []
			for round: int in range(1, 4):
				var has := Bare.in_round(Bare.numbers_of(&"draugr"), 1 + (round - 1) * Bare.ROUND)
				each.append("Phase %d: a Draugr has %s health and %s damage." % [round, _amount(has.x), _amount(has.y)])
			return "\n".join(each)
		&"round_pack":
			return "Groups of at least %d, then %d, then %d." % [Bare.pack, Bare.pack + Bare.round_pack, Bare.pack + Bare.round_pack * 2]
		&"champions", &"champion_health":
			return "In phase 3: %d champions with %s health each." % [Bare.champions, _amount(Bare.in_round(Vector3(Bare.champion_health, 0.0, 0.0), Bare.ROUND * 2 + 1).x)]
		&"lords_most":
			return "Stage 3 has %d bosses, stage 6 has %d and stage 9 has %d. At most %d at once." % [Bare.lords_of(3).size(), Bare.lords_of(6).size(), Bare.lords_of(9).size(), Bare.lords_most]
		&"soak_time", &"soak_lightning", &"soak_fire":
			return "A hit of 20 does %s to the soaked if it is lightning, and %s if it is fire." % [_amount(20.0 * Bare.soaked(&"lightning")), _amount(20.0 * Bare.soaked(&"fire"))]
		&"boss_near":
			return "Seconds of warning now: slam %s, leap %s, staff %s, bite %s, charge %s." % [Jarl.SLAM_TIME, Jarl.LEAP_TIME, Seer.SWEEP_TIME, Garm.SNAP_TIME, Garm.CROUCH_TIME].map(func(time: float) -> String: return "%.2f" % Boss.near_windup(time))
		&"boss_far":
			return "Seconds of warning now: axe %s, ground split %s, spears %s, each curse %s." % [Jarl.THROW_TIME, Jarl.QUAKE_TIME, Seer.SPEAR_TIME, Curse.FUSE].map(func(time: float) -> String: return "%.2f" % Boss.far_windup(time))
		&"touch_reach", &"touch_share", &"boss_touch":
			var common := Bare.in_round(Bare.numbers_of(&"draugr"), level.depth).y * Bare.touch_share / 100.0
			return "Contact with a Draugr takes %s from you now, with a boss %s.\nYou have %d health." % [_amount(hurt(main, common)), _amount(hurt(main, common * Bare.boss_touch)), roundi(player.max_health())]
		&"spikes", &"shock":
			return "It takes %s of your %d health." % [_amount(hurt(main, float(Bare.number(id)) * (Bare.soaked(&"lightning") if id == &"shock" else 1.0))), roundi(player.max_health())]
		&"length":
			return "You are on stage %d of %d." % [level.depth, Bare.length]
		&"chests":
			return "On this stage: %d, and %d opened. You hold %d artifacts." % [level.chests_here, level.chests_opened, player.inventory.artifacts.held.size()]
		&"boss_runes":
			return "You have %d of %d support runes." % [player.inventory.bracer.supports().size(), Bracer.MOST_SUPPORTS]
		&"monuments":
			return "On this stage: %d." % level.landmarks.size()
		&"patches", &"plates":
			var lie := func(kind: Mire.Kind) -> int: return level.mires.filter(func(one: Mire) -> bool: return one.kind == kind).size()
			return "On this stage: %d of mud, %d of ice, %d of water, %d of lava, and %d spike plates." % [lie.call(Mire.Kind.MUD), lie.call(Mire.Kind.ICE), lie.call(Mire.Kind.WATER), lie.call(Mire.Kind.LAVA), level.plates.size()]
		&"mud_speed", &"mud_dodge", &"mud_time":
			var length := Player.DODGE_SPEED * player.dodge_time()
			return "In mud you run at %d instead of %d, and a dash goes %d instead of %d.\nIt holds on for %s seconds." % [roundi(player.run_speed() * Bare.mud_speed / 100.0), roundi(player.run_speed()), roundi(length * Bare.mud_dodge / 100.0), roundi(length), _short(Bare.mud_time)]
		&"lava_foes":
			return "A Draugr has %s health and loses %s a second in lava." % [_amount(Bare.in_round(Bare.numbers_of(&"draugr"), level.depth).x), _amount(Bare.lava_foes / Bare.lava_wait)]
		&"lava_damage", &"lava_wait", &"lava_speed":
			var burn := hurt(main, Bare.lava_damage)
			return "Lava takes %s of your %d health every %s seconds: %s a second.\nIn it you run at %d instead of %d." % [_amount(burn), roundi(player.max_health()), _short(Bare.lava_wait), _amount(burn / Bare.lava_wait), roundi(player.run_speed() * Bare.lava_speed / 100.0), roundi(player.run_speed())]
		&"minutes":
			if not level.is_timed():
				return "No clock runs."
			return "%s left on this stage. The next lasts %s." % [_clock(level.time_left), _clock(level.stage_time())]
		&"fights", &"round_fights":
			return "Phases 1, 2 and 3 have %d, %d and %d rooms with enemies." % [Bare.fights_on(1), Bare.fights_on(Bare.ROUND + 1), Bare.fights_on(Bare.ROUND * 2 + 1)]
		&"shrine_chance":
			return "This stage has %s." % ("none" if level.shrine == null else "one, %s" % ("used" if level.shrine.opened else "not used yet"))
		&"shrine_price":
			return "It takes %s of your %d health." % [_amount(player.max_health() * Bare.shrine_price / 100.0), roundi(player.max_health())]
		&"spring_share":
			return "It would give you %s of your %d health." % [_amount(Wellspring.gives(player)), roundi(player.max_health())]
		&"spring_chance", &"spring_more":
			var here := "This stage has none." if level.springs.is_empty() else "This stage has one, %s." % ("used" if level.springs[0].spent else "not used yet")
			return "%s\nA stage of phase 2 or 3 has one with %d%%, or %d%% when you are nearly dead." % [here, roundi(minf(100.0, Bare.spring_chance)), roundi(minf(100.0, Bare.spring_chance + Bare.spring_more))]
	return ""


## What one number inside a thing does, how it ships and how far it goes.
static func part(id: StringName, row: Array) -> String:
	var rune := RuneLibrary.find(id)
	var own: bool = rune != null and rune.is_skill() and OWN_PARTS.has(row[0]) and Tuning.rows(Tuning.Of.RUNE, id).has(row)
	var scale := 100.0 if row[2] else 1.0
	var says: String = OWN_PARTS[row[0]] if own else PARTS[row[0]]
	if own and id == Spear.RUNE:
		says = SPEAR_PARTS.get(row[0], says)
	return "%s\nIt ships with %s. You can set %s to %s." % [says, Tuning.shown(row, row[6]), Tuning.shown(row, row[3] / scale), Tuning.shown(row, row[4] / scale)]


## The rise an id of Tuning stands for, or -1 for a group of numbers.
static func _rise(id: StringName) -> int:
	return range(Growth.RISES.size()).filter(func(at: int) -> bool: return Tuning.rise_id(Growth.RISES[at]) == id).front() if RISES.has(id) else -1


static func upgrade_name(id: StringName) -> String:
	if RISES.has(id):
		return Growth.RISES[_rise(id)][0]
	for group: Array in Tuning.LEVELS:
		if group[0] == id:
			return group[1]
	return ""


static func upgrade_short(id: StringName) -> String:
	if RISES.has(id):
		return Growth.says(_rise(id))
	match id:
		&"levels": return "How fast you level, rerolls and skips"
		&"shards": return "What killed enemies leave"
		&"rarity": return "How often better upgrades come, and how good"
	return "Runes that fire by themselves"


static func upgrade(main: Main, id: StringName) -> Array:
	var growth := main.player.inventory.growth
	var says: String = RISES[id] + " You choose it at a level, as often as it is offered." if RISES.has(id) else GROUPS[id]
	if not Bare.level_ups:
		says += "\nLevel ups are off now. Switch them on at the top of the list."
	var now: PackedStringArray = []
	match id:
		&"levels":
			now.append("Experience needed: " + ", ".join(PackedStringArray(range(2, 8).map(func(at: int) -> String: return "level %d: %d" % [at, Growth.need(at - 1)]))) + ".")
			now.append("You are level %d with %d of %d." % [growth.level(), growth.xp, Growth.need(growth.level())])
		&"shards":
			var each := Growth.odds(Growth.KILL) * Growth.pays(Growth.KILL)
			now.append("About %d common kills for level 2, and %d for level 6." % [ceili(Growth.need(1) / each), ceili(Growth.need(5) / each)] if each > 0.0 else "Common kills bring no level.")
		&"rarity":
			var rest := 1.0
			for step: int in range(1, Growth.TIERS.size()):
				var chance := minf(rest, Growth.number(&"rarity", StringName("chance_%d" % step)))
				rest -= chance
				now.append("%s: %s%% of offers, gives %s." % [Growth.TIERS[step][0], _short(chance * 100.0), StatMod.scaled(Growth.says(0), Growth.tier_times(step * Growth.TIER_STEP))])
			now.insert(0, "Common: %s%% of offers, gives %s." % [_short(rest * 100.0), StatMod.scaled(Growth.says(0), Growth.tier_times(0))])
			now.append("(With Might as the upgrade.)")
		&"side":
			now.append("Power by level: " + ", ".join(PackedStringArray(range(1, mini(Growth.side_most(), 8) + 1).map(func(at: int) -> String: return "%d%%" % roundi(Growth.side_power(at) * 100.0)))) + (" and on." if Growth.side_most() > 8 else "."))
			for spec: SkillSpec in main.player.casting.side_skills:
				now.append("Your %s: %s damage every %.2f seconds." % [spec.rune.title, _amount(spec.hit_damage()), spec.cooldown])
			if main.player.casting.side_skills.is_empty():
				now.append("You have none.")
		_:
			var rise := _rise(id)
			for step: int in Growth.TIERS.size():
				now.append("%s: %s" % [Growth.TIERS[step][0], StatMod.scaled(Growth.says(rise), Growth.tier_times(step * Growth.TIER_STEP))])
			now.append("You have taken it %d time%s in this run." % [growth.held(rise), "" if growth.held(rise) == 1 else "s"])
	return [upgrade_name(id), says, "\n".join(now)]


## His skill as it is now.
static func skill(main: Main) -> String:
	return "Your skill: %s" % told(main.player.casting.skills[0]) if not main.player.casting.skills.is_empty() else ""


static func told(spec: SkillSpec) -> String:
	var spear := Spear.wields(spec.rune)
	var words := _spear_told(spec) if spear else "%s damage a hit, one attack every %.2f seconds (%s damage a second to one enemy)." % [_amount(spec.hit_damage()), spec.cooldown, _amount(spec.hit_damage() / spec.cooldown)]
	var more: PackedStringArray = []
	match spec.rune.shape:
		Rune.Shape.PROJECTILE:
			more.append("throws %d" % spec.projectiles)
			if not spear:
				more.append("locks on to the enemy nearest your pointer" if spec.projectiles == 1 else "locks on to a different enemy with each")
			if spec.chains > 0:
				more.append("then jumps to %d more" % spec.chains)
			if spec.returns:
				more.append("comes back")
		Rune.Shape.BOLT:
			more.append("jumps to %d more" % spec.chains)
			more.append("up to %d away" % roundi(spec.radius))
		_:
			more.append("reaches %d (you are about 30 wide)" % roundi(spec.radius))
	if spec.crit_chance > 0.0:
		more.append("%d%% critical" % roundi(spec.crit_chance * 100.0))
	if spec.life_on_hit > 0.0:
		more.append("heals %s for each hit" % _short(spec.life_on_hit))
	if spec.aftershock > 0.0:
		more.append("strikes again for %d%%" % roundi(spec.aftershock * 100.0))
	if spec.burning > 0.0:
		more.append("leaves fire for %d%%" % roundi(spec.burning * 100.0))
	if spec.pulls:
		more.append("pulls in")
	if spec.cull > 0.0:
		more.append("slays below %d%% health" % roundi(spec.cull * 100.0))
	words += " It " + ", ".join(more) + "."
	if spec.supports_held_back:
		words += " Support runes are at the most they may add to a hit (%d%%, set on the Player page)." % roundi(Bare.support_gain * 100.0)
	if spec.artifacts_held_back:
		words += " Artifacts are at the most they may add to a hit (%d%%, set on the Player page)." % roundi(Bare.artifact_gain * 100.0)
	return words


static func _spear_told(spec: SkillSpec) -> String:
	var hit := spec.hit_damage()
	var round_time := spec.cooldown * (2.0 + Spear.HEAVY_WAIT)
	return "Thrusts of %s, %s and %s damage in %.2f seconds (%s damage a second to one enemy), %d far. The spin deals %s after %.2f seconds of holding, and the throw %s each way." % [
		_amount(hit), _amount(hit), _amount(hit * Spear.share_of(2)), round_time, _amount(hit * (2.0 + Spear.share_of(2)) / round_time), roundi(Spear.reach_of(spec)),
		_amount(hit * Bare.spear_spin / 100.0), Spear.charge_time(spec), _amount(hit * Bare.spear_throw / 100.0)]


## His skill with another rune in one place: 0 is the main rune, 1 to 4 the supports. Nothing is changed by asking.
static func skill_with(main: Main, id: StringName, at: int, level := 0) -> SkillSpec:
	var ids: Array[StringName] = [main.bare]
	ids.append_array(Bare.supports)
	ids[at] = id
	var skill_rune := RuneLibrary.find(ids[0])
	skill_rune.level = level if at == 0 and level > 0 else Bare.levels[0]
	var linked: Array[Rune] = []
	for i: int in range(1, ids.size()):
		var rune := RuneLibrary.find(ids[i]) if ids[i] != &"" else null
		if rune != null and rune.supports(skill_rune):
			rune.level = level if at == i and level > 0 else Bare.levels[i]
			linked.append(rune)
	var spec := SkillSpec.build(skill_rune, linked, main.player.inventory.bracer.skill_mods())
	spec.crit_chance += Bare.crit
	return spec


## A rune in one of the five places: what it does, and his skill with it.
static func rune(main: Main, id: StringName, at: int) -> Array:
	if id == &"":
		return ["No support rune", "A support rune changes how your main rune works. You can use up to four. The list shows all that fit your main rune.", "Without one here: " + told(skill_with(main, id, at))]
	var found := RuneLibrary.find(id)
	var says := found.description + _ailments(found.description)
	if at == 0:
		says += "\nMain rune: your attack. Aim with the mouse. The Player page has more numbers for it." if Spear.wields(found) else "\nMain rune: your attack. Hold the attack button and aim with the mouse. By itself: %d damage every %s seconds." % [roundi(found.damage), _short(found.cooldown)]
	else:
		says += "\nSupport rune: changes your main rune." + (" The same rune in two places counts twice." if Bare.supports.count(id) > 1 else "")
	var worn: bool = id == (main.bare if at == 0 else Bare.supports[at - 1])
	var now := ("With it: " if worn else "With this one: ") + told(skill_with(main, id, at))
	if at > 0:
		now += "\nWithout: " + _brief(skill_with(main, &"", at))
	elif not worn:
		now += "\nNow: " + _brief(main.player.casting.skills[0])
	return [found.title, says, now]


static func rune_level(main: Main, id: StringName, at: int) -> Array:
	if id == &"":
		return ["Level", "The level of the support rune in this place. There is none.", ""]
	var level := Bare.levels[at]
	var says := ("Each level of the main rune adds %s%% of its first damage." if at == 0 else "Each level of a support rune adds %s%% to your damage. What else the rune does stays the same.") % _short(RuneLibrary.find(id).per_level * 100.0)
	return ["%s: level" % RuneLibrary.find(id).title, says + " On a run you raise it by finding the same rune again. From 1 to %d." % Bare.MOST_LEVEL,
		"Level %d: %s\nLevel %d: %s" % [level, _brief(skill_with(main, id, at, level)), level + 1, _brief(skill_with(main, id, at, level + 1))]]


static func artifact(main: Main, id: StringName, needs_levels: bool) -> String:
	var says := Artifacts.says(id) + ("" if Artifacts.says(id).ends_with(".") else ".") + _ailments(Artifacts.says(id))
	if not Artifacts.fits(id, [main.bare] as Array[StringName]):
		says += "\nIt does nothing for %s: it needs %s." % [RuneLibrary.find(main.bare).title, "a thrown weapon" if Artifacts.SHAPED[Artifacts.row(id)[3]] == [Rune.Shape.PROJECTILE] else "a thrown weapon or lightning" if Artifacts.SHAPED[Artifacts.row(id)[3]].has(Rune.Shape.BOLT) else "a smash or a burst"]
	if needs_levels:
		says += "\nOnly of use with level ups switched on: without them there is no experience to gather."
	if id == &"ring":
		says += " It makes the better upgrades come up more often."
	says += "\nSwitched off: no chest and no champion offers it." if Bare.switched_off.has(id) else "\nIt can be found. The switch on its row takes it out of the run."
	return says + "\nYou hold it now. Click to put it away." if Bare.artifacts.has(id) else says + "\nClick to hold it."


## What he has with an artifact and without it. Nothing is changed by asking.
static func with_artifact(main: Main, id: StringName) -> String:
	var bag := main.player.inventory
	var held := bag.artifacts.held.duplicate()
	var lines: Array[String] = []
	for on: bool in [true, false]:
		bag.artifacts.held.erase(id)
		if on:
			bag.artifacts.held.append(id)
		bag.bless()
		lines.append("%s: %s\n%s" % ["With it" if on else "Without", _brief(skill_with(main, main.bare, 0)), _him(main)])
	bag.artifacts.held.assign(held)
	bag.bless()
	return "\n".join(lines) + ("\nIt changes none of these." if lines[0].trim_prefix("With it") == lines[1].trim_prefix("Without") else "")


## The blow that reaches him, after all that shields him.
static func hurt(main: Main, damage: float) -> float:
	return minf(damage * main.player.damage_taken(), main.player.max_health() * Player.HARDEST_BLOW)


## What a number of a kind does, and what it ships with.
static func column(kind: StringName, at: int) -> String:
	var says := KIND_COLUMNS[at]
	if at == 2:
		says = says % roundi(Bare.run_speed)
	elif at == 1 and kind == &"chanter":
		says = "It never attacks. Only contact with it hurts you, for %d%% of this." % roundi(Bare.touch_share)
	return "%s\nIt ships with %s." % [says, _short(Bare.kind_shipped(kind)[at])]


## What a kind has on the stage he stands on.
static func _now(main: Main, kind: StringName) -> Vector3:
	return Bare.in_round(Bare.numbers_of(kind), main.level.depth)


static func enemy(main: Main, kind: StringName) -> String:
	return "%s %s" % [_falls(main, _now(main, kind).x), _hits_you(main, kind)]


static func enemy_short(main: Main, kind: StringName) -> String:
	var has := _now(main, kind)
	return "%s health, %s damage, dies in %d" % [_amount(has.x), _amount(has.y), _count(main, has.x)]


static func row_name(kind: StringName) -> String:
	for row: Array in Bare.KINDS:
		if row[0] == kind:
			return (row[1] as String).trim_prefix("Boss: ")
	return String(kind)


static func name_of(kind: StringName) -> String:
	return row_name(kind).trim_prefix("Elite: ").get_slice(" (", 0)


static func _boss(main: Main) -> StringName:
	return Bare.BOSSES[clampi(main.level.boss_kind, 0, 2)]


static func _count(main: Main, health: float) -> int:
	return ceili(health / maxf(0.001, main.player.casting.skills[0].hit_damage()) - 0.001)


static func _falls(main: Main, health: float) -> String:
	var hits := _count(main, health)
	return "Dies in %d of your hits." % hits if hits != 1 else "Dies in one hit."


static func _hits_you(main: Main, kind: StringName) -> String:
	var harm := hurt(main, _now(main, kind).y * (Bare.touch_share / 100.0 if kind == &"chanter" else 1.0))
	if harm < 0.01:
		return "%s cannot hurt you." % name_of(kind)
	return "%s hits you for %s: %d hits kill you." % [name_of(kind), _amount(harm), ceili(main.player.max_health() / harm - 0.001)]


static func _him(main: Main) -> String:
	var player := main.player
	var shield := roundi(player.damage_taken() * 100.0)
	return "%d health%s\nRun speed %d, %d dodge%s, back in %.1fs" % [roundi(player.max_health()), "" if shield == 100 else ", %d%% damage taken" % shield,
		roundi(player.run_speed()), player.max_dodges(), "" if player.max_dodges() == 1 else "s", player.dodge_refill()]


static func _brief(spec: SkillSpec) -> String:
	return "%s a hit, every %.2fs, %s a second" % [_amount(spec.hit_damage()), spec.cooldown, _amount(spec.hit_damage() / spec.cooldown)] \
		+ (", throws %d" % spec.projectiles if spec.rune.shape == Rune.Shape.PROJECTILE else "") + (", %d%% critical" % roundi(spec.crit_chance * 100.0) if spec.crit_chance > 0.0 else "")


static func _ailments(text: String) -> String:
	var low := text.to_lower()
	return " " + AILMENTS if ["fire burns", "burns, up", "chills", "shocks"].any(func(word: String) -> bool: return low.contains(word)) else ""


## Whole numbers from ten up, one decimal below.
static func _amount(value: float) -> String:
	return str(roundi(value)) if value >= 10.0 or is_equal_approx(value, roundf(value)) else "%.1f" % value


static func _short(value: Variant) -> String:
	return String.num(float(value), 2).trim_suffix(".0")


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
