class_name Inventory
extends RefCounted
## What he wears on a run: his bracer, his artifacts and his levels. The run takes all of it. What he finds he also
## reports to his saga, which outlasts it. There is one of each rune: finding it again levels it up.

signal changed

## The runes on his arm. A run takes them.
var bracer := Bracer.new():
	set(value):
		bracer = value
		bless()
## A run takes these too.
var artifacts := Artifacts.new()
## The levels of this run and the rises he chose. It takes them.
var growth := Growth.new()
## Whether his second chance (Boons.SECOND_CHANCE) has saved him on this run already.
var spared := false
## What outlasts the run: his upgrades strengthen it, and it is told what he holds.
var saga := Saga.new():
	set(value):
		saga.changed.disconnect(bless)
		saga = value
		saga.changed.connect(bless)
		bless()
var rng := RandomNumberGenerator.new()
## What he was last dressed in, runes with their levels and artifacts: all he has beyond it he found.
var _worn: Dictionary[StringName, int] = {}
var _worn_relics: Array[StringName] = []


func _init() -> void:
	saga.changed.connect(bless)
	rng.randomize()
	bracer.socket_count = 1
	bracer.sockets[0] = RuneLibrary.find(&"mjolnir")


## His skill rune and the supports that fit it, in a bracer of their own whose grade gives nothing, and his artifacts.
## With `keep` what he has found in this run stays his: the dev menu dresses him again at every change.
func dress(main: StringName, keep := false) -> void:
	# What he has by finds alone: whole runes, and levels of those he began with.
	var grown: Dictionary[StringName, int] = {}
	var relics: Array[StringName] = []
	if keep:
		for rune: Rune in bracer.sockets:
			if rune != null and rune.level > _worn.get(rune.id, 0):
				grown[rune.id] = rune.level - _worn.get(rune.id, 0)
		relics.assign(artifacts.held.filter(func(id: StringName) -> bool: return not _worn_relics.has(id)))
	var had := _worn.duplicate()
	_worn.clear()
	_worn_relics.assign(Build.artifacts)
	RuneLibrary.choose(main)
	bracer.sockets.fill(null)
	bracer.sockets[0] = RuneLibrary.find(main)
	bracer.sockets[0].level = Build.levels[0] + grown.get(main, 0)
	_worn[main] = Build.levels[0]
	bracer.socket_count = 1
	for i: int in Build.supports.size():
		var rune := RuneLibrary.find(Build.supports[i]) if Build.supports[i] != &"" else null
		if rune != null and rune.supports(bracer.sockets[0]):
			rune.level = Build.levels[i + 1] + grown.get(rune.id, 0)
			_worn[rune.id] = Build.levels[i + 1]
			bracer.sockets[bracer.socket_count] = rune
			bracer.socket_count += 1
	for id: StringName in grown:
		var rune := RuneLibrary.find(id)
		if not had.has(id) and not _worn.has(id) and rune.supports(bracer.sockets[0]) and bracer.socket_count < Bracer.MAX_SOCKETS:
			rune.level = grown[id]
			bracer.sockets[bracer.socket_count] = rune
			bracer.socket_count += 1
	artifacts.held.assign(Build.artifacts)
	for id: StringName in relics:
		if not Build.artifacts.has(id):
			artifacts.held.append(id)
	bless()
	changed.emit()


## An artifact is his for the whole run: nothing is replaced, and his skills have it at once.
func take_artifact(id: StringName, kept := Keeping.PLAIN, rare := 0) -> String:
	if artifacts.has(id) or Artifacts.row(id).is_empty():
		return ""
	saga.note_artifact(id, kept, rare)
	artifacts.take(id, kept, rare)
	bless()
	changed.emit()
	return "%s is yours" % Artifacts.title(id)


## A blow would kill him. True once a run, if he has bought the second chance: he is to be left alive.
func spare() -> bool:
	if spared or saga.boons.ranks[Boons.SECOND_CHANCE] <= 0:
		return false
	spared = true
	return true


## He chooses a rise for a level he reached.
func take_rise(rise: int) -> void:
	growth.take(rise)
	if Growth.is_side(rise):
		saga.meet(Saga.SIDE + Growth.SIDE[Growth.kind(rise) - Growth.SIDE_BASE])
		saga.note_best(Saga.SIDE + Growth.SIDE[Growth.kind(rise) - Growth.SIDE_BASE], Growth.kept(rise), Growth.tier(rise))
	elif Growth.is_rise(rise):
		saga.note_best(Saga.RISE + str(Growth.kind(rise)), Growth.kept(rise), Growth.tier(rise))
	bless()
	changed.emit()


## His side weapons as they fire: each alone, with what he himself gives every skill and no support rune,
## at the share of its power its level gives. One that is his main rune now stays silent.
func side_specs() -> Array[SkillSpec]:
	var specs: Array[SkillSpec] = []
	var worn := bracer.main_rune()
	for rise: int in growth.sides():
		var rune := Growth.side_rune(rise)
		if rune == null or (worn != null and worn.id == rune.id):
			continue
		var spec := SkillSpec.build(rune, [] as Array[Rune], bracer.skill_mods() + growth.evolved_mods(rise))
		var share := Growth.EVOLVED_POWER if growth.is_evolved(rise) else growth.side_share(rise)
		# Held back at the most a side weapon may gain from what he holds (Growth.SIDE_GAIN_MOST).
		var most := rune.damage * (1.0 + Growth.number(&"side", &"gain"))
		var kept := minf(1.0, most / spec.hit_damage()) if spec.hit_damage() > 0.0 else 1.0
		for element: StringName in spec.parts:
			spec.parts[element] = float(spec.parts[element]) * share * kept
		if growth.is_evolved(rise):
			spec.cooldown *= Growth.EVOLVED_WAIT
		if SpearRune.wields(rune):
			# Its numbers are those of a thrust. As a side weapon it is thrown.
			for element: StringName in spec.parts:
				spec.parts[element] = float(spec.parts[element]) * SpearRune.SIDE_DAMAGE
			spec.cooldown *= SpearRune.SIDE_WAIT
		specs.append(spec)
	return specs


## Hands the bracer what his upgrades, levels and artifacts give, so his skills have it.
func bless() -> void:
	bracer.boons = saga.boons.mods() + growth.mods() + artifacts.mods()


## Takes everything he wore. Nothing he found survives a run. The next begins with this skill rune alone.
func new_run(main: StringName = saga.main_rune) -> void:
	spared = false
	artifacts = Artifacts.new()
	growth = Growth.new()
	bracer = Bracer.new()
	bracer.socket_count = 1
	bracer.sockets[0] = RuneLibrary.find(main)
	changed.emit()


## In his bracer, from the top.
func runes() -> Array[Rune]:
	return bracer.sockets.filter(func(rune: Rune) -> bool: return rune != null)


## The socket a new rune would take and work in at once: an empty one, or for a support the next one
## the bracer has not opened yet (take_rune opens it). -1 when it would lie idle: a skill while he casts
## one, a support while four feed his skill already.
func open_socket_for(rune: Rune) -> int:
	if rune.is_skill() and bracer.main_rune() != null:
		return -1
	if not rune.is_skill() and bracer.supports().size() >= Bracer.MOST_SUPPORTS:
		return -1
	if bracer.first_empty() >= 0 or rune.is_skill():
		return bracer.first_empty()
	return bracer.socket_count if bracer.socket_count < Bracer.MAX_SOCKETS else -1


## Whether taking this rune would open a new socket for it.
func opens_socket(rune: Rune) -> bool:
	return find_rune(rune.id) == null and open_socket_for(rune) >= bracer.socket_count


## The supports one of which a new support must replace, for it has no socket of its own: four feed
## his skill already, or no socket is empty. None when it needs no such place.
func swap_choices(rune: Rune) -> Array[Rune]:
	if rune.is_skill() or find_rune(rune.id) != null or open_socket_for(rune) >= 0:
		return []
	return bracer.supports()


## A rune taken from a chest's or a boss's three. One he has grows. A skill rune takes the place of the
## one he casts, which is destroyed. A support that would work at once goes straight into the
## bracer; with no socket for it, it takes the place of `replaced`, one of his supports, which is destroyed
## (the lowest of them when none is named). "" when there is no socket for it.
func take_rune(loot: Loot, replaced: Rune = null) -> String:
	saga.note_best(Saga.BEST_RUNE + loot.rune.id, loot.kept, loot.rare)
	return _socket(loot, replaced)


func _socket(loot: Loot, replaced: Rune) -> String:
	var owned := find_rune(loot.rune.id)
	# How its card was kept goes with the rune: a part of a level more or less.
	if owned != null:
		owned.level += loot.rune.level
		owned.grade += Keeping.card_times(loot.kept, loot.rare) - 1.0
		changed.emit()
		return "%s is now level %d!" % [owned.title, owned.level]
	loot.rune.grade = Keeping.card_times(loot.kept, loot.rare) - 1.0
	var cast := bracer.main_rune()
	if loot.rune.is_skill() and cast != null:
		bracer.sockets[bracer.sockets.find(cast)] = loot.rune
		changed.emit()
		return "%s replaces %s" % [loot.rune.title, cast.title]
	var choices := swap_choices(loot.rune)
	if not choices.is_empty():
		if not choices.has(replaced):
			replaced = choices[0]
			for rune: Rune in choices:
				if rune.level < replaced.level:
					replaced = rune
		bracer.sockets[bracer.sockets.find(replaced)] = loot.rune
		changed.emit()
		return "%s replaces %s" % [loot.rune.title, replaced.title]
	var socket := open_socket_for(loot.rune)
	if socket < 0:
		return ""
	if socket >= bracer.socket_count:
		# A support he lacks opens its own socket: there is no other way to one.
		grant_socket()
		bracer.sockets[socket] = loot.rune
		changed.emit()
		return "A socket opens for %s" % loot.rune.title
	bracer.sockets[socket] = loot.rune
	changed.emit()
	return "New rune, socketed: %s!" % loot.rune.title


## His things as they would be with this prize taken: a copy to read numbers from, of which nobody is told. A support
## that must replace one of his, before he has said which, leaves them as they are.
func tried(loot: Loot, replaced: Rune = null) -> Inventory:
	if loot == null or loot.kind == Loot.Kind.RUNE and replaced == null and not swap_choices(loot.rune).is_empty():
		return self
	var copy := Inventory.new()
	copy.saga = saga
	copy.growth = growth
	copy.artifacts = artifacts.copy()
	copy.bracer = bracer.copy()
	if loot.kind == Loot.Kind.ARTIFACT:
		copy.artifacts.take(loot.artifact, loot.kept, loot.rare)
		copy.bless()
	else:
		var one := Loot.of_rune(loot.rune.duplicate() as Rune)
		one.kept = loot.kept
		one.rare = loot.rare
		copy._socket(one, copy.find_rune(replaced.id) if replaced != null else null)
	return copy


## A support that would not feed the skill he casts. Never a skill rune, and never when he casts nothing.
func misfit(rune: Rune) -> bool:
	var cast := bracer.main_rune()
	return not rune.is_skill() and cast != null and not rune.supports(cast)


## A skill rune he lacks, found while he casts another: taking it destroys that one.
func replaces_skill(rune: Rune) -> bool:
	return rune.is_skill() and find_rune(rune.id) == null and bracer.main_rune() != null


## What taking this rune would do, in a line, for one who must choose.
func rune_fate(rune: Rune) -> String:
	var owned := find_rune(rune.id)
	if owned != null:
		return "You have it: it becomes level %d." % (owned.level + rune.level)
	var cast := bracer.main_rune()
	# A support only feeds the skills it is made for: said before he pays for it.
	var unfed := "" if rune.is_skill() or cast == null or rune.supports(cast) else " It does not feed %s." % cast.title
	if opens_socket(rune):
		return "Opens a new socket in your bracer%s.%s" % ["" if cast == null or unfed != "" else " and feeds %s" % cast.title, unfed]
	if open_socket_for(rune) >= 0:
		if unfed != "":
			return "Goes into an empty socket.%s" % unfed
		return "Goes into an empty socket%s." % ("" if rune.is_skill() or cast == null else " and feeds %s" % cast.title)
	if rune.is_skill():
		var idle: PackedStringArray = []
		for support: Rune in bracer.supports():
			if not support.supports(rune):
				idle.append(support.title)
		return "Taking it destroys %s, which you cast now.%s" % [cast.title, "" if idle.is_empty() else " %s will not feed it." % " and ".join(idle)]
	if not swap_choices(rune).is_empty():
		return "Replaces one of your supports, which is destroyed: you choose which.%s" % unfed
	return "Not taken: %s." % ("four supports already feed your skill" if bracer.supports().size() >= Bracer.MOST_SUPPORTS else "your bracer has every socket")


func find_rune(id: StringName) -> Rune:
	for rune: Rune in runes():
		if rune.id == id:
			return rune
	return null


func owned_runes() -> Array[StringName]:
	var ids: Array[StringName] = []
	for rune: Rune in runes():
		ids.append(rune.id)
	return ids


## One more socket, for a support he lacks. False when it has them all.
func grant_socket() -> bool:
	if bracer.socket_count >= Bracer.MAX_SOCKETS:
		return false
	bracer.socket_count += 1
	changed.emit()
	return true


func stat(id: StringName, base: float) -> float:
	return StatMod.total(base, id, saga.boons.mods() + artifacts.mods() + growth.mods(), [])


func max_health() -> float:
	return maxf(1.0, stat(&"max_health", HunterNumbers.health))


func crit_chance() -> float:
	return clampf(stat(&"crit_chance", 0.0), 0.0, 1.0)


func run_speed() -> float:
	return stat(&"move_speed", HunterNumbers.run_speed)


func max_dodges() -> int:
	return int(stat(&"dodges", HunterNumbers.dodges))
