class_name CardFace
## What a card of his collection (Cards) looks like and says: on the page of the collection, and as a hunt raised it.

## A picture for each upgrade: one of RuneArt's.
const UPGRADE_PICTURES: Array[StringName] = [&"rest", &"mercy", &"relic_hide", &"rage", &"reach", &"tide", &"awl", &"relic_cloak", &"eye", &"mercy"]
## An upgrade's card is rarer the more of its ranks he has: none, some, half, all.
const UPGRADE_RANKS: Array[float] = [0.0, 0.01, 0.5, 1.0]
## A keeping in words, as Keeping counts them.
const KEPT_WORDS: Array[String] = ["plain", "worn", "mint"]


## Under a card that souls can buy.
const BOUGHT := "A bought card comes worn, the weakest"
## Under a lifted card he can remove a worse keeping of, until he has removed one.
const REMOVES := "Remove the worst, and it comes no more."
## On Odin's card in the book: while it is lent, and once Odin has it again.
const LENT := "Lent by Odin: one hunt"
const ODINS := "Odin's. Not yours yet"

## Makes a card say all of one thing: which game it is of, its name, picture and words, and how rare it looks. It is shown
## as the rarest and best kept he has held, or as `as_kept` and `as_rare` say. One that is `hidden` looks as if it were
## not his.
static func dress(shown: DealtCard, cards: Cards, kind: int, key: Variant, as_kept := -1, as_rare := -1, hidden := false) -> void:
	var saga := cards.saga
	var mine: bool = cards.has(kind, key) and not hidden
	var named := Cards.key_of(kind, key)
	var keeping := as_kept if as_kept >= 0 else saga.shown_kept(named)
	var rarity := as_rare if as_rare >= 0 else saga.rarest_of(named)
	shown.face_down = not mine and kind > Cards.Kind.ARTIFACTS
	shown.aside = not mine and kind <= Cards.Kind.ARTIFACTS
	shown.kept = DealtCard.Kept.PLAINLY
	shown.tag = ""
	shown.held = ""
	shown.draw_window = Callable()
	# What it costs stands at the right end of its foot: only the number, after the picture of souls.
	var offered := cards.offer(kind, key) if not hidden else []
	shown.price = str(str(offered[1]).to_int()) if not offered.is_empty() and offered[1] != "" else ""
	match kind:
		Cards.Kind.UPGRADES:
			var boon: int = key
			var rank: int = saga.boons.ranks[boon]
			var price := saga.boons.cost(boon)
			shown.suit = DealtCard.Suit.RISE
			shown.title = Boons.ALL[boon][0]
			shown.body = Boons.gives(boon)
			shown.note = "Upgrade"
			shown.note_color = Palette.QUIET
			shown.color = Palette.SOUL
			# One he has no rank of keeps its picture in shadow.
			shown.picture = RuneArt.picture(UPGRADE_PICTURES[boon], Palette.SOUL) if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(RuneArt.picture(UPGRADE_PICTURES[boon], Palette.SOUL))
			shown.held = "%d of %d%s" % [rank, Boons.most(boon), "      Full" if price == 0 else ""]
			var share := float(rank) / Boons.most(boon)
			shown.rank = UPGRADE_RANKS.filter(func(from: float) -> bool: return share >= from).size() - 1
		Cards.Kind.MAINS, Cards.Kind.SUPPORTS:
			var rune := RuneLibrary.find(key)
			var prize := Loot.of_rune(rune)
			var chosen: bool = key == saga.main_rune
			shown.suit = DealtCard.Suit.RUNE
			shown.title = rune.title
			shown.body = rune.description
			shown.note = HoardView.tag(prize)
			shown.note_color = Palette.QUIET
			shown.color = rune.color
			# One he does not know keeps its picture in shadow.
			shown.picture = RuneArt.texture(rune) if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(RuneArt.texture(rune))
			shown.held = "Your main rune" if chosen else ""
			# While Odin's card is lent, the book shows it in the place of his own.
			if mine and as_kept < 0 and as_rare < 0 and key == saga.lent_rune and saga.lent == Saga.Lent.OUT:
				keeping = Keeping.MINT
				rarity = Keeping.LEGENDARY
				shown.held = LENT
			shown.rank = rarity if mine else 0
			shown.kept = DealtCard.kept_as(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.note = Keeping.sort(keeping, shown.rank, shown.note) if mine else shown.note
		Cards.Kind.ARTIFACTS:
			var prize := Loot.of_artifact(key)
			shown.suit = DealtCard.Suit.ARTIFACT
			shown.title = Artifacts.title(key)
			# One he does not have is shown as the worn card souls buy.
			if not mine:
				keeping = Keeping.WORN
				rarity = 0
			shown.body = Artifacts.says_kept(key, keeping, rarity)
			shown.note = Keeping.sort(keeping, rarity, HoardView.tag(prize))
			shown.kept = DealtCard.kept_as(keeping)
			shown.note_color = Palette.QUIET
			shown.color = Artifacts.tint(key)
			var art := RuneArt.picture(StringName("relic_%s" % key), Artifacts.tint(key))
			shown.picture = art if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(art)
			shown.rank = rarity
		Cards.Kind.SIDES:
			var rune := RuneLibrary.find(key)
			var grown: Array = Growth.EVOLVED[Growth.SIDE.find(key)]
			shown.suit = DealtCard.Suit.WEAPON
			shown.title = rune.title if mine else ""
			shown.body = "Strikes by itself at whatever is near. At its highest level it can become %s." % grown[0] if mine else ""
			shown.rank = rarity if mine else 0
			shown.tag = Keeping.sort(keeping, shown.rank, "Weapon") if mine else ""
			shown.kept = DealtCard.kept_as(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.tag_color = rune.color
			shown.color = rune.color
			shown.picture = RuneArt.texture(rune) if mine else null
		Cards.Kind.ENEMIES:
			var title: String = key
			var foe := Foes.titled(title)
			var boss := Foes.boss_at(title)
			var elite := foe.rank == Foe.Rank.ELITE
			# One of the dead is a creature of the game the runes are from.
			shown.suit = DealtCard.Suit.RUNE
			shown.title = title if mine else ""
			shown.body = foe.advice if mine else ""
			# How he is kept is the best of his kind ever slain, and his foot says how many of them fell.
			# A boss was counted by his trophies before the slain were.
			var slain := maxi(saga.kills_of(title), saga.trophies[boss] if boss >= 0 else 0)
			shown.note = Keeping.sort(keeping, rarity, "Boss" if boss >= 0 else "Elite" if elite else "Enemy") if mine else ""
			shown.kept = DealtCard.kept_as(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.note_color = Palette.QUIET
			shown.color = Palette.GOLD if boss >= 0 else foe.color if elite else Palette.ICE
			shown.picture = null
			if mine:
				shown.draw_window = _draw_dead.bind(Bestiary.picture(foe.scene_path()), foe.color)
			shown.held = "" if not mine else "Not yet slain" if slain == 0 else "%d slain" % slain
			# How rare the rarest of his kind ever slain was.
			shown.rank = rarity if mine else 0
		Cards.Kind.RISES:
			var place: int = key
			var tint: Color = Growth.RISES[place][5]
			shown.suit = DealtCard.Suit.RISE
			shown.title = Growth.RISES[place][0] if mine else ""
			# What the best card of it he has chosen gave.
			shown.body = StatMod.scaled(str(Growth.RISES[place][1]), Growth.tier_times(Growth.kept_as(place + rarity * Growth.TIER_STEP, keeping))) if mine else ""
			shown.note = Keeping.named(keeping, String(Growth.TIERS[0][0])) if mine else ""
			shown.note_color = Palette.QUIET
			shown.tag = Keeping.named(keeping, String(Growth.TIERS[rarity][0])) if mine and rarity > 0 else ""
			shown.tag_color = Growth.TIERS[rarity][2]
			shown.kept = DealtCard.kept_as(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.color = tint
			shown.picture = RuneArt.picture(LevelView.RISE_PICTURES[place], tint) if mine else null
			shown.rank = rarity if mine else 0
	shown.queue_redraw()


## The line under the card the mark is on, and its colour: what a click does, or how he comes by it.
static func says(cards: Cards, kind: int, key: Variant) -> Array:
	var saga := cards.saga
	match kind:
		Cards.Kind.UPGRADES:
			# With the button under it there is room for one short line, and the card says what a rank gives itself:
			# only what all his ranks give together is said here.
			if not cards.offer(kind, key).is_empty():
				var all := StatMod.times(Boons.gives(key), saga.boons.ranks[key]) if saga.boons.ranks[key] >= 2 else ""
				return ["You have %s" % all if all != "" else "", Palette.SOUL]
			return ["%s\n%s" % [gives_text(saga, key), soul_line(saga, key)], Palette.SOUL]
		Cards.Kind.MAINS, Cards.Kind.SUPPORTS:
			if not saga.known.has(key):
				return [BOUGHT, Palette.SOUL]
			# The button under it has room for one short line above it.
			if not cards.offer(kind, key).is_empty():
				return ["Best held: %s" % KEPT_WORDS[saga.best_of(Saga.BEST_RUNE + key)], Palette.SOUL]
			return ["%s\n%s" % [rune_line(RuneLibrary.find(key), saga), best_words(saga, Saga.BEST_RUNE + key)], Palette.SOUL]
		Cards.Kind.ARTIFACTS:
			return [best_words(saga, Saga.BEST_ARTIFACT + key) if cards.has(kind, key) else BOUGHT, Palette.SOUL]
		Cards.Kind.SIDES:
			var grown: Array = Growth.EVOLVED[Growth.SIDE.find(key)]
			return ["%s\n%s: %s" % [best_words(saga, Saga.SIDE + key), grown[0], str(grown[2]).to_lower()] if cards.has(kind, key) else "Not yet held. A level can offer a secondary weapon.", Palette.QUIET]
		Cards.Kind.RISES:
			return ["Best held: %s." % Keeping.sort(saga.shown_kept(Saga.RISE + str(key)), saga.rarest_of(Saga.RISE + str(key)), "Card").to_lower() if cards.has(kind, key) else "Not yet chosen. A level offers three of these.", Palette.QUIET]
	if not cards.has(kind, key):
		return ["Not yet met. You will know it when you see it.", Palette.QUIET]
	# What the best of his kind he has slain was, and what a harder one is to him.
	var slain := saga.best_of(Saga.BEST_ENEMY + key)
	if saga.kills_of(key) == 0:
		return ["Slay one, and next hunt a plain one can come: %s." % dead_words(Keeping.PLAIN), Palette.QUIET]
	return ["Best slain: %s.%s" % [KEPT_WORDS[slain], "" if slain == Keeping.MINT else " Next hunt a %s one can come: %s." % [KEPT_WORDS[Keeping.above(slain)], dead_words(Keeping.above(slain))]], Palette.QUIET]


## Which keeping of a card is the best he has held, in words.
static func best_words(saga: Saga, key: String) -> String:
	var kept := saga.best_of(key)
	var rarity := saga.rarest_of(key)
	return "%sBest held: %s.%s" % ["Rarest held: %s. " % Keeping.RARE_WORDS[rarity].to_lower() if rarity > 0 else "", KEPT_WORDS[kept], "" if kept == Keeping.MINT else " Next hunt it can come %s." % KEPT_WORDS[Keeping.above(kept)]]


## What a click on this rune does, or what stands between him and it.
static func rune_line(rune: Rune, bag: Saga) -> String:
	if bag.known.has(rune.id):
		if not rune.is_skill():
			return "You know it: a hunt can turn it up"
		return "Your main rune: every hunt begins with it" if rune.id == bag.main_rune else "Click to make it your main rune"
	var price := Saga.rune_price(rune)
	return "Click to buy it for %d souls" % price if bag.souls >= price else "%d more souls buy it" % (price - bag.souls)


## How far a boon is and what a rank gives, and what he has of it once that is more than one rank.
static func gives_text(saga: Saga, boon: int) -> String:
	var rank: int = saga.boons.ranks[boon]
	var gives := Boons.gives(boon)
	if rank >= 2 and StatMod.times(gives, rank) != "":
		gives += ", you have %s" % StatMod.times(gives, rank)
	return "%d of %d   %s" % [rank, Boons.most(boon), gives]


## What stands between him and the next rank.
static func soul_line(saga: Saga, boon: int) -> String:
	var price := saga.boons.cost(boon)
	if price == 0:
		return "You have it in full"
	if saga.souls >= price:
		return "Click to buy it for %d %s" % [price, "soul" if price == 1 else "souls"]
	var short := price - saga.souls
	return "%d more %s it" % [short, "soul buys" if short == 1 else "souls buy"]


## What one of the dead kept so has over a worn one: "+50% health, +25% damage, 2x exp".
static func dead_words(kept: int) -> String:
	return "+%d%% health, +%d%% damage, %sx exp" % [roundi((Keeping.DEAD_HEALTH[kept] - 1.0) * 100.0), roundi((Keeping.DEAD_DAMAGE[kept] - 1.0) * 100.0), String.num(Keeping.DEAD_PAYS[kept])]


## The picture of a card he does not have, in its window: only its shadow, so he wonders what it is.
static func _draw_shadow(canvas: CanvasItem, hole: Rect2, art: Texture2D) -> void:
	var side := minf(hole.size.x, hole.size.y) * 0.8
	canvas.draw_texture_rect(art, Rect2(hole.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false, Palette.INK)


## One of the dead in a card's window: as he stands, as large as it allows.
static func _draw_dead(canvas: CanvasItem, hole: Rect2, pieces: Array[Array], tint: Color) -> void:
	if pieces.is_empty():
		return
	var frame: Vector2 = (pieces[0][1] as Rect2).size
	var room := hole.size - Vector2(12, 12)
	var drawn := frame * minf(room.x / frame.x, room.y / frame.y)
	var into := Rect2(hole.get_center() - drawn / 2.0, drawn)
	for piece: Array in pieces:
		canvas.draw_texture_rect_region(piece[0], into, piece[1], tint)
