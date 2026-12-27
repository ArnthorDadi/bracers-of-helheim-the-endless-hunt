class_name DevWords
## What the dev menu says about each thing: what it does, and what it comes to in this run now.

const NUMBERS: Dictionary[StringName, String] = {
	&"skill_damage": "Multiplies the damage of every hit of your skill. 2 is twice as much.",
	&"wait": "Seconds added between two attacks. Higher is slower, but each hit is made harder by as much, so your damage a second stays the same: few heavy hits or many light ones. 0 is the pace of the full game. Below 0 is faster than it.",
	&"area": "Multiplies how far a smash or burst reaches, and how thick a thrown weapon is. For lightning it is how far it can jump. Bigger hits more enemies at once.",
	&"thrown": "More hammers or spears with each throw, side by side. Each hits for full damage. Does nothing for smashes, bursts and lightning.",
	&"through": "How many more enemies a thrown weapon goes through before it stops. Does nothing for smashes, bursts and lightning.",
	&"crit": "Chance that a hit is critical and deals double damage. 0.25 is one hit in four.",
	&"health": "Your full health. You start every stage with all of it, and nothing heals you on the way unless a rune or artifact does.",
	&"harm": "Multiplies all damage you take, from everything. 0.5 is half. 0 is none. No single hit can take more than half of your full health, and after a hit nothing can hurt you for 0.4 seconds.",
	&"run_speed": "How fast you run. When you run without attacking for a moment you build up a sprint, 38% faster.",
	&"dodges": "How many dodges you can hold. A dodge is a quick dash, and nothing hurts you while it lasts.",
	&"dodge_wait": "Seconds until a used dodge is back.",
	&"foe_health": "Multiplies the health of every enemy, bosses too.",
	&"foe_damage": "Multiplies the damage of every enemy, bosses too. Unlike Damage taken it leaves out spikes in the floor.",
	&"foe_speed": "Multiplies how fast every enemy moves, bosses too. It does not make them attack more often.",
	&"crowd": "How full the screen is kept. While fewer enemies than this are awake, new groups keep coming, so killing faster brings them faster. Groups also come by the clock, and once a minute a ring of weak ones rushes in.",
	&"pack": "How many enemies stand in each group that waits on the map. More makes the map fuller from the start.",
	&"boss_health": "Multiplies the health of bosses, on top of Health for all enemies.",
	&"boss_damage": "Multiplies the damage of bosses, on top of Damage for all enemies.",
	&"length": "How many stages you must clear to win. Past the third, places and bosses come around again, with new kinds of enemies.",
	&"foe_health_step": "Multiplies enemy health once more for each stage after the first. Enemies grow by themselves too, by a third or so each stage. At 0.7 that is about cancelled out. At 1 they get tougher fast, while you do not.",
	&"harm_step": "Multiplies the damage you take once more for each stage after the first. Enemies hit harder by themselves on later stages, and below 1 this holds that back.",
	&"mud": "How many patches of mud or water and how many spike plates lie on the floor. Mud slows you and enemies to 55%, water to 75%. Spikes hurt whoever steps on them, enemies most. They lie in barrows only. 0 is none.",
	&"minutes": "How long you have on each stage. When the time is up you die.",
}
const KIND_COLUMNS: Array[String] = [
	"Multiplies the health of this kind alone.", "Multiplies the damage of this kind alone. 0 makes it harmless.",
	"Multiplies how fast this kind moves. It does not make it attack more often.",
	"The first stage this kind comes on. From there it comes on every stage. 1 is from the start, 11 is never.",
]
const KINDS: Dictionary[StringName, String] = {
	&"draugr": "The common dead. Walks up to you and claws. Most of what you fight.",
	&"archer": "Keeps its distance and shoots where you are heading. A red line shows the shot: step off it. From stage 3 it shoots twice in a row. Less health than a Draugr, but hits harder.",
	&"leaper": "Crouches far away, then jumps to where you stood. A ring shows where it lands: step aside. Close up it claws.",
	&"bloated": "Slow, with twice the health. Bursts a moment after it dies, or once it reaches you, and hurts everyone near, its own kind too.",
	&"warlock": "Stands back. Heals the two most wounded and those beside them for 30% of their health, and shoots a bolt along a line it shows first. Kill it first.",
	&"wolf": "Fast and weak, comes in packs. Circles you, crouches, then leaps at where you are heading. Turn or stop when it crouches.",
	&"chanter": "Never attacks. Enemies inside its ring take only 40% of your damage. Kill it first.",
	&"shield_bearer": "Its shield stops 88% of hits from the front. Hit it as it swings, or from the side or behind.",
	&"hexer": "Stands back and lays a circle under you, again and again. It goes off a moment later: keep moving.",
	&"swarm": "Every enemy that comes running from outside the screen, whatever its kind. They are weaker than the ones that wait on the map: 45% of the health and 60% of the damage. Changes here come on top of their own kind's row.",
	&"elite": "The large, coloured enemies with a name over them. Some burst or split in two as they die. How much stronger they are differs a little by name. Changes here come on top of their own kind's row.",
	&"jarl": "Boss of stages 1, 4, 7 and 10, in the barrow. Slams the ground around him, leaps at you, calls Draugr as he is hurt, then throws his axe.",
	&"seer": "Boss of stages 2, 5 and 8, in the forge. Keeps away, throws a fan of bone spears, lays curses under you, and is suddenly elsewhere when you get close.",
	&"garm": "Boss of stages 3, 6 and 9, in the ice. A huge hound. Charges the length of the arena along a strip he shows first, bites up close, and calls wolves.",
}
const AILMENTS := "Burn, chill and shock are switched off in this run, so here it only deals the damage."


## What a number does, how it ships and how far it goes.
static func number(row: Array) -> String:
	return "%s\nThe game ships with %s. You can set %s to %s." % [NUMBERS[row[0]], _short(Bare.shipped(row[0])), _short(row[3]), _short(row[4])]


static func number_now(main: Main, id: StringName) -> String:
	var level := main.level
	var player := main.player
	var stage := level.depth
	match id:
		&"skill_damage", &"wait", &"area", &"thrown", &"through", &"crit":
			return skill(main) + "\n" + enemy(main, &"draugr", stage)
		&"health", &"harm", &"foe_damage":
			return "You have %d health.\n%s\n%s" % [roundi(player.max_health()), _hits_you(main, &"draugr", stage), _hits_you(main, _boss(main), stage)]
		&"run_speed", &"foe_speed":
			return "You run at %d, and at %d in a sprint.\nA Draugr moves at about %d on this stage, the boss at %d." % [roundi(player.run_speed()), roundi(player.run_speed() * (1.0 + Player.SPRINT)),
				roundi(level.measure(&"draugr", stage).z), roundi(level.measure(_boss(main), stage).z)]
		&"dodges", &"dodge_wait":
			return "You hold %d, and each is back after %.1f seconds." % [player.max_dodges(), player.dodge_refill()]
		&"foe_health":
			return "%s\n%s" % [enemy(main, &"draugr", stage), enemy(main, _boss(main), stage)]
		&"boss_health", &"boss_damage":
			return enemy(main, _boss(main), stage)
		&"crowd":
			var most := level.swarm.full_floor()
			return "At the start of a stage at least %d are kept awake around you. It rises to %d after two and a half minutes." % [int(most * Swarm.FLOOR_START), most]
		&"pack":
			var times := Menace.eased(Menace.pack, 1) * Bare.pack
			return "A group has %d to %d enemies.\n%d enemies are on the map now." % [roundi(Level.PACK_SIZE * times), roundi((Level.PACK_SIZE + 4) * times), level.enemies.size()]
		&"length":
			return "You are on stage %d of %d." % [stage, Bare.length]
		&"foe_health_step":
			return "Health of a Draugr, stage by stage:\n%s" % _by_stage(func(at: int) -> float: return level.measure(&"draugr", at).x)
		&"harm_step":
			return "What a Draugr's hit takes from you, stage by stage:\n%s" % _by_stage(func(at: int) -> float: return hurt(main, level.measure(&"draugr", at).y, at))
		&"mud":
			return "%d patches and %d spike plates lie on this stage." % [level.mires.size(), level.plates.size()]
		&"minutes":
			return "%s left on this stage. The next lasts %s." % [_clock(level.time_left), _clock(level.stage_time())]
	return ""


## His skill as it is now.
static func skill(main: Main) -> String:
	return "Your skill: %s" % told(main.player.skills[0]) if not main.player.skills.is_empty() else ""


static func told(spec: SkillSpec) -> String:
	var words := "%s damage a hit, one attack every %.2f seconds (%s damage a second to one enemy)." % [_amount(spec.hit_damage()), spec.cooldown, _amount(spec.hit_damage() / spec.cooldown)]
	var more: PackedStringArray = []
	match spec.rune.shape:
		Rune.Shape.PROJECTILE:
			more.append("throws %d" % spec.projectiles)
			more.append("each hits up to %d in a row" % (spec.pierces + 1))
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
		words += " Support runes are at the most they may add to a hit (60%)."
	if spec.artifacts_held_back:
		words += " Artifacts are at the most they may add to a hit (40%)."
	return words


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
	Bare.pace(spec)
	return spec


## A rune in one of the five places: what it does, and his skill with it.
static func rune(main: Main, id: StringName, at: int) -> Array:
	if id == &"":
		return ["No support rune", "A support rune changes how your main rune works. You can use up to four. The list shows all that fit your main rune.", "Without one here: " + told(skill_with(main, id, at))]
	var found := RuneLibrary.find(id)
	var says := found.description + _ailments(found.description)
	if at == 0:
		says += "\nMain rune: your attack. Hold the attack button and aim with the mouse. By itself, at the pace of the full game: %d damage every %s seconds." % [roundi(found.damage), _short(found.cooldown)]
	else:
		says += "\nSupport rune: changes your main rune." + (" The same rune in two places counts twice." if Bare.supports.count(id) > 1 else "")
	var worn: bool = id == (main.bare if at == 0 else Bare.supports[at - 1])
	var now := ("With it: " if worn else "With this one: ") + told(skill_with(main, id, at))
	if at > 0:
		now += "\nWithout: " + _brief(skill_with(main, &"", at))
	elif not worn:
		now += "\nNow: " + _brief(main.player.skills[0])
	return [found.title, says, now]


static func rune_level(main: Main, id: StringName, at: int) -> Array:
	if id == &"":
		return ["Level", "The level of the support rune in this place. There is none.", ""]
	var level := Bare.levels[at]
	var says := "Each level of the main rune adds 15% of its first damage." if at == 0 else "Each level of a support rune adds 2.5% to your damage. What else the rune does stays the same."
	return ["%s: level" % RuneLibrary.find(id).title, says + " In a full game you raise it by finding the same rune again. From 1 to %d." % Bare.MOST_LEVEL,
		"Level %d: %s\nLevel %d: %s" % [level, _brief(skill_with(main, id, at, level)), level + 1, _brief(skill_with(main, id, at, level + 1))]]


static func artifact(main: Main, id: StringName, needs_levels: bool) -> String:
	var says := Artifacts.says(id) + ("" if Artifacts.says(id).ends_with(".") else ".") + _ailments(Artifacts.says(id))
	if not Artifacts.fits(id, [main.bare] as Array[StringName]):
		says += "\nIt does nothing for %s: it needs %s." % [RuneLibrary.find(main.bare).title, "a thrown weapon" if Artifacts.SHAPED[Artifacts.row(id)[3]] == [Rune.Shape.PROJECTILE] else "a thrown weapon or lightning" if Artifacts.SHAPED[Artifacts.row(id)[3]].has(Rune.Shape.BOLT) else "a smash or a burst"]
	if needs_levels:
		says += "\nOnly of use with level ups switched on: without them there is no experience to gather."
	if id == &"ring":
		says += " It makes the better upgrades come up more often."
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
static func hurt(main: Main, damage: float, stage: int) -> float:
	var player := main.player
	return minf(damage * player.damage_taken() * Bare.harm_on(stage), player.max_health() * Player.HARDEST_BLOW)


static func enemy(main: Main, kind: StringName, stage: int) -> String:
	var has := main.level.measure(kind, stage)
	return "%s on stage %d: %s health, moves at about %d. %s\n%s" % [name_of(kind), stage, _amount(has.x), roundi(has.z), _falls(main, has.x), _hits_you(main, kind, stage)]


static func enemy_short(main: Main, kind: StringName, stage: int) -> String:
	var has := main.level.measure(kind, stage)
	var harm := "no attack" if kind == &"chanter" else "hits for %s" % _amount(hurt(main, has.y, stage))
	return "%s health, %s, dies in %d" % [_amount(has.x), harm, _count(main, has.x)]


static func row_name(kind: StringName) -> String:
	for row: Array in Bare.KINDS:
		if row[0] == kind:
			return (row[1] as String).trim_prefix("Boss: ")
	return String(kind)


static func name_of(kind: StringName) -> String:
	if kind == &"swarm":
		return "A Draugr of the swarm"
	if kind == &"elite":
		return "A %s Draugr" % Draugr.ELITES[0][0]
	for row: Array in Bare.KINDS:
		if row[0] == kind:
			return (row[1] as String).trim_prefix("Boss: ").get_slice(" (", 0)
	return String(kind)


static func _boss(main: Main) -> StringName:
	return [&"jarl", &"seer", &"garm"][clampi(main.level.boss_kind, 0, 2)]


static func _count(main: Main, health: float) -> int:
	return ceili(health / maxf(0.001, main.player.skills[0].hit_damage()) - 0.001)


static func _falls(main: Main, health: float) -> String:
	var hits := _count(main, health)
	return "Dies in %d of your hits." % hits if hits != 1 else "Dies in one hit."


static func _hits_you(main: Main, kind: StringName, stage: int) -> String:
	if kind == &"chanter":
		return "It does not attack."
	var harm := hurt(main, main.level.measure(kind, stage).y, stage)
	if harm < 0.01:
		return "%s cannot hurt you." % name_of(kind)
	return "%s hits you for %s: %d hits kill you." % [name_of(kind), _amount(harm), ceili(main.player.max_health() / harm - 0.001)]


static func _him(main: Main) -> String:
	var player := main.player
	return "%d health, %d%% damage taken\nRun speed %d, %d dodge%s, back in %.1fs" % [roundi(player.max_health()), roundi(player.damage_taken() * Bare.harm_on(main.level.depth) * 100.0),
		roundi(player.run_speed()), player.max_dodges(), "" if player.max_dodges() == 1 else "s", player.dodge_refill()]


static func _brief(spec: SkillSpec) -> String:
	return "%s a hit, every %.2fs, %s a second" % [_amount(spec.hit_damage()), spec.cooldown, _amount(spec.hit_damage() / spec.cooldown)] \
		+ (", throws %d" % spec.projectiles if spec.rune.shape == Rune.Shape.PROJECTILE else "") + (", %d%% critical" % roundi(spec.crit_chance * 100.0) if spec.crit_chance > 0.0 else "")


static func _by_stage(of: Callable) -> String:
	var words: PackedStringArray = []
	for stage: int in range(1, Bare.length + 1):
		words.append("%d: %s" % [stage, _amount(of.call(stage))])
	return "    ".join(words)


static func _ailments(text: String) -> String:
	var low := text.to_lower()
	return " " + AILMENTS if ["fire burns", "burns, up", "chills", "shocks"].any(func(word: String) -> bool: return low.contains(word)) else ""


## Whole numbers from ten up, one decimal below.
static func _amount(value: float) -> String:
	return str(roundi(value)) if value >= 10.0 or is_equal_approx(value, roundf(value)) else "%.1f" % value


static func _short(value: Variant) -> String:
	return String.num(float(value), 2)


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
