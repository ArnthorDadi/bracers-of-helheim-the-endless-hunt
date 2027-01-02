class_name Foes
## Every kind of the dead there is. A new kind is a scene, a record here and a place in StageBuilder.

## Every kind, in the order of the developer menu. What stands here is what they have in the first round: only
## DeadNumbers.round_health and DeadNumbers.round_damage add to it, later. An elite has its own numbers, whatever kind it is an elite of.
static var all: Array[Foe] = [
	_make(&"draugr", "Draugr", 0, 13.0, 6.0, 185.0,
		"The common dead. Walks up to you and claws. About half of every group.",
		{"page": 1, "title": "Draugr", "advice": "They walk up to you and claw. Strike first, or step back as they draw back.", "does": [
			[&"relic_claw", "Claw", "Walks up to you, draws back and claws.", &"near"]]}),
	_make(&"archer", "Archer", 2, 9.0, 9.0, 190.0,
		"Keeps its distance and shoots where you are heading. A red line shows the shot: step off it. From stage 3 it shoots twice in a row. ",
		{"spoken": "%s Archer", "most_at_once": 5, "page": 4, "title": "Archers", "advice": "Step off the red line before they loose.", "does": [
			[&"volley", "Shot", "Takes aim along a red line, then looses at where you are.", &""]]}),
	_make(&"leaper", "Leaper", 1, 10.0, 8.0, 210.0,
		"Crouches far away, then jumps to where you stood. A ring shows where it lands: step aside. Close up it claws.",
		{"spoken": "%s Leaper", "most_at_once": 2, "page": 3, "title": "Leapers", "advice": "They jump to where you stand. Step out of the ring.", "does": [
			[&"focus", "Leap", "Crouches far off and jumps to where you stood. A ring shows the spot.", &"far"],
			[&"relic_claw", "Claw", "Up close he claws like any other.", &"near"]]}),
	_make(&"spearman", "Spearman", 1, 12.0, 8.0, 175.0,
		"Stops a few steps away and plants its feet. A red strip shows where the spear will go: step to the side, then hit it while it stands open.",
		{"spoken": "%s Spearman", "most_at_once": 3, "page": 2, "title": "Spearmen", "advice": "They thrust straight ahead. Step to the side, then strike.", "does": [
			[&"lance", "Thrust", "Plants his feet and thrusts down the strip he shows. It does not follow you.", &""]]}),
	_make(&"muspel", "Son of Muspel (fire)", 2, 18.0, 10.0, 170.0,
		"Only in the forges (stages 2, 5 and 8). Sweeps a burning sword through the red slice before it, and the ground there burns for 2 seconds, a fifth of its damage each time. Step back or behind it. Lava does nothing to it, and fire half.",
		{"spoken": "Son of Muspel", "most_at_once": 2, "page": 11, "title": "Sons of Muspel", "advice": "Their swords sweep wide and leave fire. Step back, let it burn out, then strike.", "does": [
			[&"surtr", "Sweep", "Draws back and sweeps his burning sword through the slice he shows.", &""],
			[&"pyre", "Burning ground", "What the sword swept over stays on fire for a while.", &""],
			[&"ember", "Fire's own", "Walks in lava as on stone. Fire does half to him.", &""]]}),
	_make(&"bloated", "Bloated", 3, 25.0, 15.0, 125.0,
		"Slow and tough. Bursts a moment after it dies, or once it reaches you, and hurts everyone near, its own kind too.",
		{"spoken": "Bloated %s", "page": 7, "title": "Bloated draugr", "advice": "They burst when they die. Stand back, or kill them chilled.", "does": [
			[&"quake", "Burst", "Close to you he swells and bursts by himself.", &"near"],
			[&"claim", "Death burst", "Bursts a moment after he dies and hurts all around, his own too.", &"falls"]]}),
	_make(&"warlock", "Seidkona (mends, casts)", 3, 9.0, 7.0, 195.0,
		"Stands back. Heals the two most wounded and those beside them for 30% of their health, and shoots a bolt along a line it shows first. Kill it first.",
		{"spoken": "Seidkona", "page": 10, "title": "Seidkonur", "advice": "They mend the others and cast at you. Kill them first.", "does": [
			[&"flash", "Bolt", "Casts at you along a line she shows first.", &""],
			[&"mercy", "Mending", "Heals the worst wounded near her, and it jumps on to those beside them.", &"company"]]}),
	_make(&"wolf", "Wolf", 4, 9.0, 10.0, 315.0,
		"Fast and weak, comes in packs. Circles you, crouches, then leaps at where you are heading. Turn or stop when it crouches.",
		{"spoken": "Fenris Whelp", "most_at_once": 3, "page": 5, "title": "Wolves", "advice": "They leap at where you are heading. Turn when they crouch.", "does": [
			[&"relic_tooth", "Pounce", "Runs around you, crouches and leaps along a strip at where you are heading.", &""]]}),
	_make(&"chanter", "Chanter (shields)", 5, 13.0, 6.0, 215.0,
		"Never attacks, but it hurts to run into. Enemies inside its ring take only 40% of your damage. Kill it first.",
		{"spoken": "Chanter", "page": 9, "title": "Chanters", "advice": "They shield the draugr inside their ring. Kill them first.", "does": [
			[&"echo", "Ward", "Never attacks. The dead inside his ring take far less harm.", &"company"]]}),
	_make(&"shield_bearer", "Shield-bearer", 6, 20.0, 6.0, 185.0,
		"Its shield stops 88% of hits from the front. Hit it as it swings, or from the side or behind.",
		{"spoken": "Shield-bearer", "page": 6, "title": "Shield-bearers", "advice": "They block from the front. Strike as they swing, or get behind.", "does": [
			[&"cuff", "Shield", "Blows from the front glance off it. He turns slowly.", &""],
			[&"rage", "Swing", "His shield is down while he swings.", &"near"]]}),
	_make(&"hexer", "Hexer (curses)", 7, 13.0, 8.0, 225.0,
		"Stands back and lays a circle under you, again and again. It goes off a moment later: keep moving.",
		{"spoken": "Hexer", "page": 8, "title": "Hexers", "advice": "They lay a curse under you. Step out of the circle, and kill them to end it.", "does": [
			[&"maw", "Curse", "Lays a circle under you that goes off a moment later.", &""]]}),
	_make(&"swift", "Elite: Swift", 0, 61.0, 12.0, 260.0,
		"Elite: a large, yellow enemy with a name over it, faster than you. Whatever kind it is, it has these numbers.",
		{"rank": Foe.Rank.ELITE, "spoken": "Swift %s", "color": Color(1.0, 0.95, 0.4), "size": 1.25}),
	_make(&"hulking", "Elite: Hulking", 0, 123.0, 20.0, 160.0,
		"Elite: the largest and slowest, with the most health and the hardest hit. Whatever kind it is, it has these numbers.",
		{"rank": Foe.Rank.ELITE, "spoken": "Hulking %s", "color": Color(1.0, 0.5, 0.45), "size": 1.7}),
	_make(&"ancient", "Elite: Ancient", 0, 92.0, 15.0, 205.0,
		"Elite: large and violet, tough and a little fast. Whatever kind it is, it has these numbers.",
		{"rank": Foe.Rank.ELITE, "spoken": "Ancient %s", "color": Color(0.7, 0.6, 1.0), "size": 1.4}),
	_make(&"volatile", "Elite: Volatile", 0, 70.0, 12.0, 195.0,
		"Elite: large and orange. Bursts a moment after it dies: step back. Whatever kind it is, it has these numbers.",
		{"rank": Foe.Rank.ELITE, "spoken": "Volatile %s", "color": Color(1.0, 0.6, 0.2), "size": 1.35, "trait_name": &"bursts", "page": 12, "title": "Volatile elites", "advice": "They burst a moment after they die. Step back, or kill them chilled.", "does": [
			[&"quake", "Death burst", "Bursts a moment after it dies.", &"falls"]]}),
	_make(&"twin", "Elite: Twin-souled", 0, 70.0, 12.0, 185.0,
		"Elite: large and green. Two common ones rise where it falls. Whatever kind it is, it has these numbers.",
		{"rank": Foe.Rank.ELITE, "spoken": "Twin-souled %s", "color": Color(0.5, 1.0, 0.75), "size": 1.35, "trait_name": &"splits", "page": 13, "title": "Twin-souled elites", "advice": "Two more rise where they fall.", "does": [
			[&"splinter", "Two rise", "Two more rise where it falls.", &"falls"]]}),
	_make(&"jarl", "Boss: Hrodvar", 0, 1120.0, 44.0, 125.0,
		"Boss of stages 1 and 4, and one of those on stages 3, 6 and 9. Slams the ground around him, leaps at you, calls Draugr as he is hurt, then throws his axe.",
		{"rank": Foe.Rank.BOSS, "title": "Hrodvar, the Barrow Jarl", "advice": "Slams around him, leaps at you and throws his axe. Strike while his hands are empty.", "learned": "New: he splits the ground in eight lines. Stand between them."}),
	_make(&"seer", "Boss: Gullveig", 0, 1140.0, 32.0, 120.0,
		"Boss of stages 2 and 5, and one of those on stages 3, 6 and 9. Keeps away, throws a fan of bone spears, lays curses under you, and is suddenly elsewhere when you get close.",
		{"rank": Foe.Rank.BOSS, "title": "Gullveig, the Bone Seer", "advice": "Keeps away, throws spears in a fan and curses where you stand. Strike when she rests.", "learned": "New: she lays a ring of curses. Stay inside, then step out."}),
	_make(&"garm", "Boss: Garm", 0, 1000.0, 28.0, 165.0,
		"One of the bosses on stages 3, 6 and 9. A huge hound. Charges the length of the arena along a strip he shows first, bites up close, and calls wolves.",
		{"rank": Foe.Rank.BOSS, "title": "Garm, Hound of Hel", "advice": "Charges along a strip he shows first. Strike when he is out of breath.", "learned": "New: his charge leaves fire behind. Do not cross it."}),
]


static func _make(p_id: StringName, p_word: String, p_first: int, p_health: float, p_damage: float, p_speed: float, p_told: String, more := {}) -> Foe:
	var foe := Foe.new()
	foe.id = p_id
	foe.word = p_word
	foe.first_stage = p_first
	foe.health = p_health
	foe.damage = p_damage
	foe.speed = p_speed
	foe.told = p_told
	for part: String in more:
		foe.set(part, more[part])
	return foe


## Null for a name no kind has, as the queen of the dead, who stands on no stage yet.
static func of(wanted: StringName) -> Foe:
	for foe: Foe in all:
		if foe.id == wanted:
			return foe
	return null


## The one whose card has this name, or null.
static func titled(name: String) -> Foe:
	for foe: Foe in all:
		if name != "" and foe.title == name:
			return foe
	return null


static func of_rank(wanted: Foe.Rank) -> Array[Foe]:
	return all.filter(func(foe: Foe) -> bool: return foe.rank == wanted)


static func elites() -> Array[Foe]:
	return of_rank(Foe.Rank.ELITE)


## The lords, in the order they take turns. A save counts its trophies in this order.
static func bosses() -> Array[Foe]:
	return of_rank(Foe.Rank.BOSS)


## Which of the lords has this name, or -1.
static func boss_at(name: String) -> int:
	return bosses().find_custom(func(foe: Foe) -> bool: return foe.title == name)


## Those with a card, as the cards lie: the lords last.
static func with_cards() -> Array[Foe]:
	var found: Array[Foe] = all.filter(func(foe: Foe) -> bool: return foe.page > 0)
	found.sort_custom(func(a: Foe, b: Foe) -> bool: return a.page < b.page)
	return found + bosses()
