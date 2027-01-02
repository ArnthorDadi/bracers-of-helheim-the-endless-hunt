class_name DealtCard
extends ChoiceCard
## One thing he may choose, as a collectable card he could hold: a name, a picture in its window, what it is and
## what it does. Level up and the hoard (artifacts and runes) deal these side by side.
##
## Under the mouse it tilts towards him like a card turned in the light; marked by the keys it sways a little by
## itself. How rare it is shows in the ground behind its picture (`rank`): epic has a night sky, legendary has
## cosmos foil and sparks on it (dealt_card.gdshader). The word for it is printed too.
##
## What kind of thing it is shows in which game its card seems to come from (`suit`), each of another time, the oldest
## first. An artifact is an old woodcut card: stained, ruled twice, its name on a scroll under an arched window, its
## words set in the middle. A rise is a sports card: white stock, a panel in its colour, its name on a slanted ribbon,
## what it does in a ruled box. A rune is from a game of spells: a black border, a frame of stone, a plate for its
## name, one for its kind and a box for its words. A side weapon is new, on cold white stock: its picture run
## nearly to the edge and cut on a slant, its corners round, its name large in capitals over a rule of ink.
## The rarer, the more paper, whatever the game: sheets fanned out under it and gems on it, one for each step above
## common.
##
## It is dealt face down (`enter`): it spins in, slaps down, and turns over. A rare one shines and trembles through its
## back first, and bursts when it turns, more the rarer it is, with a sound to match. `settle` ends all that at once.
##
## It is walked, taken and refused as every ChoiceCard. `low`, `cost`, `mark` and `sold` are not printed on it.

## What kind of thing a card shows.
enum Suit { RISE, RUNE, ARTIFACT, WEAPON }
## How a card was kept: badly, as cards are, or in a clear case with its grade on a label.
enum Kept { BADLY, PLAINLY, CASED }

const FACE := Vector2(232, 340)
## Cards turned one after another climb this scale, in semitones.
const SCALE: Array[int] = [0, 2, 4, 7, 9, 12]
## The better a card, the cleaner it is cut: a common one this many times as rough as its game cuts, the best this.
const ROUGHEST := 1.7
const CLEANEST := 0.15
## The print reaches this far above the card, for the label of a case.
const LABEL := 46.0
## What a case's label says of the card in it.
const GRADER := "Graded in Hel"
const GRADE := "GEM MINT"
const GRADE_OF := "10"
## The sheets under it fan out this fast, and further while it is marked.
const FAN := 7.0
const FAN_MARKED := 0.4
const SHADER: Shader = preload("res://shaders/dealt_card.gdshader")
## The face is drawn at this many times its size, so its words stay sharp when it leans.
const FINE := 2
## Room around the card for what leans out of it, its shadow and its mark.
const ROOM := 66.0
const MARGIN := 18.0
## Each game's window, by Suit: how far from the card's sides and top, and its share of the card's height.
const WINDOW_SIDE: Array[float] = [22.0, 18.0, 26.0, 10.0]
const WINDOW_TOP: Array[float] = [38.0, 46.0, 26.0, 10.0]
const WINDOW_TALL: Array[float] = [0.42, 0.41, 0.44, 0.52]
## Each game's rim, whether a line of ink runs inside it, and how far the scissors slipped cutting it.
const RIMS: Array[float] = [5.0, 9.0, 8.0, 5.0]
const LINED: Array[float] = [0.0, 0.0, 1.0, 0.0]
const ROUGH: Array[float] = [1.0, 0.8, 1.5, 0.8]
const PICTURE := 112.0
## How far a marked card rises.
const RISE := 8.0
## It follows the mouse this fast, and sways this far without one.
const TURN := 11.0
const SWAY := 0.42
## The foil stirs this much on its own, so that it lives while nothing touches it.
const STIR := 0.12
## Its way in: the flight, the bounce as it lands, the turn, and how long a rank trembles before it turns.
const FLY := 0.3
const BOUNCE := 0.22
const TURN_OVER := 0.24
## How long a card that has just become his lies on its back before it turns over.
const REVEAL_HOLD := 0.7
## How long it takes to turn away onto its back first. Until half of this its old face is still seen.
const TURN_AWAY := 0.22
## The most of a second one frame moves a card that is coming in.
const LONGEST_STEP := 0.034
## A card that becomes his bursts as one of this rank at the least, whatever it is: it is a thing to be glad of.
const REVEAL_BURST := 2
const CHARGE: Array[float] = [0.0, 0.0, 0.4, 0.72]
## What a rank throws about when it is shown: sparks, how far its rays reach, how hard the screen shakes.
const SPARKS: Array[int] = [7, 18, 38, 90]
const RAYS: Array[float] = [0.0, 90.0, 210.0, 400.0]
const JOLT: Array[float] = [0.0, 1.5, 5.0, 11.0]
const SHOWN: Array[StringName] = [&"", &"card_rare", &"card_epic", &"card_legendary"]
## A card of high rank keeps a little of its shine.
const EMBERS: Array[float] = [0.0, 0.0, 0.22, 0.4]
const RAYS_FADE := 1.5

## 0 common, 1 rare, 2 epic, 3 legendary: the places of Growth.TIERS.
var rank := 0:
	set(value):
		if rank != value:
			# Its sheets fan out anew.
			_fan = 0.0
		rank = value
		_print()
var suit := Suit.RISE:
	set(value):
		suit = value
		_print()
var kept := Kept.PLAINLY:
	set(value):
		kept = value
		_print()
## What it costs, as a number, at the right end of its foot line after the picture of `price_coin` (RuneArt's soul or
## an older coin). Empty for one that is not for sale.
var price := ""
var price_coin := &"soul"
## The cost calls for the eye: how much larger than itself it is drawn, and how far it leans, in radians.
var price_swell := 0.0:
	set(value):
		if not is_equal_approx(price_swell, value):
			price_swell = value
			_print()
var price_lean := 0.0
## It lies with its back up and shows nothing of what it is: a thing not yet found, in a collection.
var face_down := false
## Marked by a screen that walks its cards itself and never gives them the focus.
var lit := false
## Steps back while another is marked.
var aside := false
## Draws what is in the window in place of `picture`: called with the window's canvas and its rect.
var draw_window := Callable()
## Struck by light, 1 at the most. It fades by itself.
var struck := 0.0

## It struck the table or was shown, and the screen should shake this many pixels.
signal jolted(far: float)
## Unlocked, it has turned away so far that its face is no longer seen: now is the time to give it its new one.
signal backed

## Seconds since it was dealt; -1 when it lies where it belongs.
var _since := -1.0
var _wait := 0.0
var _turns_at := -1.0
## How long it trembles on its back before it turns, whatever its rank: only when it is revealed where it lies.
var _held := 0.0
var _least_burst := 0
var _order := 0
var _from := Vector2.ZERO
var _landed := true
var _charging := false
var _bounce := 0.0
var _shaken := 0.0
var _charge := 0.0
## Each is [place, speed, life left, whole life, size, colour].
var _sparks: Array[Array] = []
var _rays := 0.0
var _ring := 1.0
var _burst_rank := 0
## Its own dice, so a card never changes how a hunt rolls.
var _dice := RandomNumberGenerator.new()
var _light := Control.new()
var _sparkle := Control.new()
var _paper := Control.new()
var _paint := ShaderMaterial.new()
var _view := SubViewport.new()
var _words_on := Control.new()
var _art := Control.new()
var _tilt := Vector2.ZERO
var _lift := 0.0
var _fan := 0.0
var _dim := 0.0
var _age := 0.0


## How a card kept so (Keeping) is drawn.
static func kept_as(kept_so: int) -> Kept:
	return Kept.CASED if kept_so == Keeping.MINT else Kept.BADLY if kept_so == Keeping.WORN else Kept.PLAINLY


func _init(face := FACE) -> void:
	super()
	custom_minimum_size = face
	size = face
	_paint.shader = SHADER
	_view.size = Vector2i(face) * FINE
	_view.size_2d_override = Vector2i(face)
	_view.size_2d_override_stretch = true
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_words_on.size = face
	_words_on.draw.connect(_draw_words)
	_art.clip_contents = true
	# The pictures are small and square-edged: they stay so.
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.draw.connect(_draw_art)
	_view.add_child(_art)
	# Over the picture: a ribbon or a scroll may lie on the window's edge.
	_view.add_child(_words_on)
	var glowing := CanvasItemMaterial.new()
	glowing.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for lights: Control in [_light, _sparkle]:
		lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lights.material = glowing
	_light.draw.connect(_draw_light)
	_sparkle.draw.connect(_draw_sparks)
	# Over the cards beside it.
	_sparkle.z_index = 1
	add_child(_light)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.material = _paint
	_paper.draw.connect(func() -> void: _paper.draw_rect(Rect2(Vector2.ZERO, size).grow(ROOM), Palette.TEXT))
	add_child(_paper)
	add_child(_sparkle)
	resized.connect(_lay_out)
	_lay_out()


func _ready() -> void:
	_paint.set_shader_parameter(&"face", _view.get_texture())
	_print()


func is_marked() -> bool:
	return lit or has_focus()


## Deals it: after `wait` it comes from `from`, spinning, and slaps down. Face down, it turns over at `turns_at`; with
## none it comes face up. `order` is its place among those dealt: each sounds a step higher.
func enter(wait: float, from: Vector2, order: int, turns_at := -1.0) -> void:
	_since = 0.0
	_wait = wait
	_from = from
	_order = order
	_turns_at = turns_at
	_held = 0.0
	_least_burst = 0
	_landed = false
	_charging = false
	_charge = 0.0
	_shaken = 0.0
	_sparks.clear()
	_rays = 0.0
	_ring = 1.0
	_place_paper()


## It has just become his, where it lies: it turns away onto its back, lies there for `REVEAL_HOLD`, trembling, and
## turns on the same way round to show what it is, in a burst of light. Whoever dresses it gives it its new face
## when it says `backed`.
func unlock() -> void:
	enter(-FLY, Vector2.ZERO, 0, TURN_AWAY + REVEAL_HOLD)
	Sound.play(&"card_flip")
	_held = REVEAL_HOLD
	_least_burst = REVEAL_BURST
	_landed = true
	_place_paper()


## Whether it lies still, face up.
func is_settled() -> bool:
	return _since < 0.0


## All of its way in at once. It still bursts if it had not been shown.
func settle() -> void:
	if is_settled():
		return
	var unseen := _turns_at >= 0.0 and _since < _turns_at + TURN_OVER / 2.0
	_since = -1.0
	_landed = true
	_charging = false
	_shaken = 0.0
	if unseen:
		burst(rank)


## Its look is what it would come to lying there a while: fanned, dimmed and glowing as it will be, at once.
func settle_look() -> void:
	_fan = float(is_shown())
	_dim = float(aside or not is_open())
	_charge = EMBERS[rank] if is_settled() and not _charging else _charge


## Takes the look another card has come to, so that a copy of it is the same from its first frame.
func look_as(other: DealtCard) -> void:
	_age = other._age
	_fan = other._fan
	_dim = other._dim
	_charge = other._charge


## Seconds from being dealt until it lies face up.
static func time_of(wait: float, turns_at: float) -> float:
	return (turns_at + TURN_OVER) if turns_at >= 0.0 else wait + FLY


## It trembles and shines, `near` 0 to 1, with what it is about to show.
func tremble(near: float, of_rank: int) -> void:
	if near > 0.0 and not _charging:
		_charging = true
		_burst_rank = of_rank
		Sound.play(&"card_charge", 0.0, 0.75 / maxf(0.2, CHARGE[of_rank]))
	_charge = near
	_shaken = near * near


## It is shown: light, sparks and a sound by its rank.
func burst(of_rank: int) -> void:
	_charging = false
	_shaken = 0.0
	_burst_rank = of_rank
	struck = 1.0
	_bounce = BOUNCE
	_rays = 1.0
	_ring = 0.0
	for i: int in SPARKS[of_rank]:
		var way := Vector2.from_angle(_dice.randf() * TAU)
		var life := _dice.randf_range(0.35, 0.75 + 0.25 * of_rank)
		# From its edge outwards, so its face stays clear.
		_sparks.append([size / 2.0 + way * size * 0.42, way * _dice.randf_range(90.0, 230.0 + 130.0 * of_rank) + Vector2(0.0, -60.0), life, life, _dice.randf_range(1.5, 3.0 + 0.6 * of_rank), _hue_of(of_rank, _dice.randf())])
	if SHOWN[of_rank] != &"":
		Sound.play(SHOWN[of_rank])
	jolted.emit(JOLT[of_rank])


func _step_up() -> float:
	return pow(2.0, SCALE[mini(_order * 2, SCALE.size() - 1)] / 12.0)


static func _hue_of(of_rank: int, die: float) -> Color:
	if of_rank == 3:
		return Color.from_hsv(die, 0.45, 1.0)
	return Paper.EDGE if of_rank == 0 else (Growth.TIERS[of_rank][2] as Color).lerp(Palette.TEXT, die * 0.5)


## One frame of its way in, and where its paper is for it.
func _come_in(delta: float) -> void:
	var before := _since
	# A frame that took long, as the one he bought it in can, does not skip its beginning.
	_since += minf(delta, LONGEST_STEP)
	if _least_burst > 0 and before < TURN_AWAY * 0.55 and _since >= TURN_AWAY * 0.55:
		backed.emit()
	if before <= _wait and _since > _wait:
		Sound.play(&"card_deal", 0.0, _step_up())
	if not _landed and _since >= _wait + FLY:
		_landed = true
		_bounce = BOUNCE
		Sound.play(&"card_slap", 0.0, 0.9 + 0.08 * _order)
		jolted.emit(2.0)
	if _turns_at < 0.0:
		if _landed:
			_since = -1.0
		return
	var hold := maxf(CHARGE[rank], _held)
	if hold > 0.0 and _since >= _turns_at - hold and _since < _turns_at:
		tremble((_since - _turns_at + hold) / hold, maxi(rank, _least_burst))
	if before < _turns_at and _since >= _turns_at:
		Sound.play(&"card_flip", 0.0, _step_up())
	var shown_at := _turns_at + TURN_OVER / 2.0
	if before < shown_at and _since >= shown_at:
		if rank == 0:
			Sound.play(&"pickup", -3.0, _step_up())
		burst(maxi(rank, _least_burst))
	if _since >= _turns_at + TURN_OVER:
		_since = -1.0


func _place_paper() -> void:
	var moves := Settings.screen_effects
	var at := Vector2(0.0, -RISE * _lift)
	var grown := 1.0
	var turned := 0.0
	var lean := 0.0
	var seen := true
	if not is_settled():
		var flown := clampf((_since - _wait) / FLY, 0.0, 1.0)
		seen = _since > _wait
		# Fast in, and slapped down: it falls onto the table from close to the eye.
		var left := pow(1.0 - flown, 2.2)
		at += _from * left + Vector2(0.0, -90.0 * sin(flown * PI))
		grown += 0.55 * sin(flown * PI) + left * -0.45
		lean = left * (0.9 if _from.x < 0.0 else -0.9) * moves
		if _turns_at >= 0.0:
			var over := clampf((_since - _turns_at) / TURN_OVER, 0.0, 1.0)
			turned = PI * (1.0 - smoothstep(0.0, 1.0, over))
			# One that is unlocked lay face up: it turns away first, and then on the same way round to its face.
			if _least_burst > 0:
				turned = PI * (smoothstep(0.0, 1.0, clampf(_since / TURN_AWAY, 0.0, 1.0)) + smoothstep(0.0, 1.0, over))
			grown += 0.16 * sin(over * PI)
			# Face down it spins flat and only rocks: it must not show what it is.
			lean += signf(lean) * TAU * left * moves
			turned += 1.1 * sin(flown * TAU) * moves * float(not _landed)
		else:
			turned += TAU * left * moves
	if _bounce > 0.0:
		# Pressed flat, then up past its size and back.
		var spring := 1.0 - _bounce / BOUNCE
		grown += sin(spring * TAU) * (1.0 - spring) * -(0.07 + 0.03 * _burst_rank)
	if _shaken > 0.0:
		at += Vector2(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0)) * 5.0 * _shaken * moves
		lean += _dice.randf_range(-0.03, 0.03) * _shaken * moves
		grown += 0.07 * _shaken
	_paper.visible = seen
	_paper.position = at
	_paper.pivot_offset = size / 2.0
	_paper.scale = Vector2.ONE * grown
	_paper.rotation = lean
	_paint.set_shader_parameter(&"spin", PI if face_down and is_settled() else turned)


## Rays behind it and a ring running out, as it is shown.
func _draw_light() -> void:
	var middle := size / 2.0
	if _rays > 0.0 and RAYS[_burst_rank] > 0.0:
		var strength := _rays * _rays * 0.5
		var reach := size.y * 0.5 + RAYS[_burst_rank] * (1.0 - pow(1.0 - minf(1.0, (1.0 - _rays) * 6.0), 2.0))
		var count := 10 + 4 * _burst_rank
		for i: int in count:
			var angle := i * TAU / count + _age * 0.5
			var half := TAU / count * 0.24
			var tint := Palette.faded(_hue_of(_burst_rank, float(i) / count), strength)
			var none := Palette.faded(tint, 0.0)
			_light.draw_polygon([middle, middle + Vector2.from_angle(angle - half) * reach, middle + Vector2.from_angle(angle + half) * reach], [tint, none, none])
	if _ring < 1.0:
		var out := 1.0 - pow(1.0 - _ring, 3.0)
		_light.draw_arc(middle, size.y * 0.35 + (70.0 + 80.0 * _burst_rank) * out, 0.0, TAU, 64, Palette.faded(Paper.EDGE if _burst_rank == 0 else Growth.TIERS[_burst_rank][2], (1.0 - _ring) * 0.8), 2.0 + 5.0 * (1.0 - _ring))


func _draw_sparks() -> void:
	for spark: Array in _sparks:
		var left: float = spark[2] / spark[3]
		var tint := Palette.faded(spark[5], left)
		var long: float = spark[4] * (1.0 + 1.6 * left)
		# A four-pointed glint.
		_sparkle.draw_line(spark[0] - Vector2(long, 0.0), spark[0] + Vector2(long, 0.0), tint, 1.6)
		_sparkle.draw_line(spark[0] - Vector2(0.0, long), spark[0] + Vector2(0.0, long), tint, 1.6)
		_sparkle.draw_circle(spark[0], spark[4] * 0.6 * left, tint)


func _live_light(delta: float) -> void:
	if _rays <= 0.0 and _ring >= 1.0 and _sparks.is_empty():
		return
	_rays = maxf(0.0, _rays - delta / RAYS_FADE)
	_ring = minf(1.0, _ring + delta / 0.45)
	for spark: Array in _sparks:
		spark[1] = spark[1] * exp(-2.2 * delta) + Vector2(0.0, 260.0) * delta
		spark[0] += spark[1] * delta
		spark[2] -= delta
	_sparks = _sparks.filter(func(spark: Array) -> bool: return spark[2] > 0.0)
	_light.queue_redraw()
	_sparkle.queue_redraw()


## Where the picture stands in the card.
func window() -> Rect2:
	return Rect2(WINDOW_SIDE[suit], WINDOW_TOP[suit], size.x - 2.0 * WINDOW_SIDE[suit], roundf(size.y * WINDOW_TALL[suit]))


## How far it leans now, -1 to 1 each way.
func tilt() -> Vector2:
	return _tilt


func _lay_out() -> void:
	var printed_on := size + Vector2(0.0, LABEL)
	_view.size = Vector2i(printed_on) * FINE
	_view.size_2d_override = Vector2i(printed_on)
	_words_on.position = Vector2(0.0, LABEL)
	_words_on.size = size
	_paint.set_shader_parameter(&"size", size)
	_paint.set_shader_parameter(&"label", LABEL)
	_paper.queue_redraw()
	_print()


## Prints the face anew: something on it changed.
func _print() -> void:
	_words_on.queue_redraw()
	_art.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_paint.set_shader_parameter(&"rank", rank)
	_paint.set_shader_parameter(&"suit", suit)
	_paint.set_shader_parameter(&"kept", Kept.CASED if is_cased() else Kept.PLAINLY if kept == Kept.CASED else kept)
	_paint.set_shader_parameter(&"tint", color)
	_paint.set_shader_parameter(&"page", _stock())
	_paint.set_shader_parameter(&"ink", Palette.INK)
	_paint.set_shader_parameter(&"mark", Palette.LIT)
	_paint.set_shader_parameter(&"edge", _rim() if rank == 0 else _rim().lerp(Growth.TIERS[rank][2], 0.75))
	_paint.set_shader_parameter(&"rim", RIMS[suit])
	_paint.set_shader_parameter(&"lined", LINED[suit])
	_paint.set_shader_parameter(&"rough", ROUGH[suit] * lerpf(ROUGHEST, CLEANEST, clampf((rank + int(kept == Kept.CASED)) / 3.0, 0.0, 1.0)))
	_paint.set_shader_parameter(&"gems", _gems())
	var hole := window()
	_art.position = hole.position + Vector2(0.0, LABEL)
	_art.size = hole.size
	_paint.set_shader_parameter(&"window", Vector4(hole.position.x, hole.position.y, hole.size.x, hole.size.y))
	_paint.set_shader_parameter(&"cut", float(absi(title.hash()) % 97))


## What its words stand on, by its game.
func page() -> Color:
	return page_of(suit)


static func page_of(of_suit: Suit) -> Color:
	match of_suit:
		Suit.RISE:
			return Paper.EDGE.lerp(Palette.TEXT, 0.6)
		Suit.ARTIFACT:
			return Paper.EDGE.lerp(Palette.LIT, 0.22).darkened(0.08)
		Suit.WEAPON:
			return Paper.EDGE.lerp(Palette.ICE, 0.45)
	return Paper.EDGE


## What its words are written in: ink, in every game.
static func words_of(_of_suit: Suit) -> Color:
	return Palette.INK


## A colour as it is printed on a card of this game: darkened until it can be read on its paper.
static func printed(tint: Color, of_suit: Suit) -> Color:
	return Palette.inked(tint, page_of(of_suit))


## The card itself, under its plates: a rune's is stone in the rune's colour.
func _stock() -> Color:
	return Palette.INK.lerp(color, 0.5) if suit == Suit.RUNE else page()


func _rim() -> Color:
	match suit:
		Suit.RUNE:
			return Palette.INK
	return page()


## The middle of its row of gems.
func _gems() -> Vector2:
	var half := 7.5 * maxi(0, rank - 1)
	match suit:
		Suit.RISE:
			return Vector2(size.x - 24.0 - half, 25.0)
		Suit.RUNE:
			return Vector2(size.x - 27.0 - half, window().end.y + 15.5)
		Suit.ARTIFACT:
			return Vector2(size.x / 2.0, window().position.y)
	return Vector2(size.x - 30.0 - half, 26.0)


## Whether it lies in a case with its grade: only a legendary card does, and not one kept badly. A lesser card kept
## as well is cut cleaner and no more.
func is_cased() -> bool:
	return rank == 3 and kept == Kept.CASED


## Whether its sheets may be seen: not while it lies face down.
func is_shown() -> bool:
	return not face_down and (is_settled() or _turns_at < 0.0 or _since >= _turns_at + TURN_OVER / 2.0)


## Where he turns it: towards the mouse when that is on it, else a slow sway while it is marked.
func _leaning() -> Vector2:
	if not is_marked() or not is_settled():
		return Vector2.ZERO
	var mouse := get_local_mouse_position()
	if Rect2(Vector2.ZERO, size).has_point(mouse):
		return (mouse / size * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	return Vector2(sin(_age * 1.1), cos(_age * 0.8) * 0.6) * SWAY


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	super(delta)
	_age += delta
	var moves := Settings.screen_effects
	var follow := 1.0 - exp(-TURN * delta)
	_tilt = _tilt.lerp(_leaning() * moves, follow)
	_lift = lerpf(_lift, float(is_marked() and is_settled()), follow)
	_dim = lerpf(_dim, float(aside or not is_open()), follow)
	_fan = lerpf(_fan, float(is_shown()), 1.0 - exp(-FAN * delta)) if is_shown() else 0.0
	_paint.set_shader_parameter(&"fan", _fan * (1.0 + FAN_MARKED * _lift * moves))
	struck = maxf(0.0, struck - delta * FLASH_FADE)
	_paint.set_shader_parameter(&"tilt", _tilt)
	_paint.set_shader_parameter(&"shine", _tilt + Vector2(sin(_age * 0.7), cos(_age * 0.9)) * STIR * moves)
	_paint.set_shader_parameter(&"lift", _lift)
	_paint.set_shader_parameter(&"marked", _lift)
	_paint.set_shader_parameter(&"dim", _dim)
	_paint.set_shader_parameter(&"flash", maxf(struck, _flash))
	if not is_settled():
		_come_in(delta)
	_bounce = maxf(0.0, _bounce - delta)
	if not _charging:
		_charge = lerpf(_charge, EMBERS[rank] * (0.8 + 0.2 * sin(_age * 2.4)) if is_settled() else 0.0, 1.0 - exp(-4.0 * delta))
	_paint.set_shader_parameter(&"charge", _charge)
	_paint.set_shader_parameter(&"aura", Growth.TIERS[_burst_rank if _charging else rank][2])
	_place_paper()
	_live_light(delta)


## A change to anything it says comes here, as on every ChoiceCard: the words go onto the paper, not the button.
func _draw() -> void:
	_print()


func _draw_art() -> void:
	var hole := Rect2(Vector2.ZERO, _art.size)
	if draw_window.is_valid():
		draw_window.call(_art, hole)
	elif picture != null:
		var side := minf(PICTURE, hole.size.y - 20.0)
		_art.draw_texture_rect(picture, Rect2(hole.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false)


## The plates of its game and all it says.
func _draw_words() -> void:
	var kind := tag.to_upper() if tag != "" else note
	var kind_tint := tag_color if tag != "" else note_color
	match suit:
		Suit.RISE:
			_print_sports(kind)
		Suit.RUNE:
			_print_spell(kind, kind_tint)
		Suit.ARTIFACT:
			_print_woodcut(kind, kind_tint)
		Suit.WEAPON:
			_print_chrome(kind, kind_tint)
	if is_cased():
		_print_label()
	var box := _text_box()
	var pen := words_of(suit)
	var middle := suit == Suit.ARTIFACT
	var foot_words := locked if locked != "" else held
	var foot_top := box.end.y
	if foot_words != "" or price != "":
		var foot := _paragraph(foot_words if foot_words != "" else " ", TypeScale.SMALL, box.size.x, 2, middle and price == "")
		foot_top -= foot.get_size().y
		foot.draw(_words_on.get_canvas_item(), Vector2(box.position.x, foot_top), printed(Palette.WORSE if locked != "" else Palette.QUIET, suit))
		if price != "":
			var wide := RuneArt.count_room(TypeScale.SMALL) + TitleCard.width_of(price, TypeScale.SMALL)
			# Swollen and leaning about its own middle.
			var base := Vector2(box.end.x - wide, box.end.y - ThemeDB.fallback_font.get_descent(TypeScale.SMALL))
			var heart := base + Vector2(wide / 2.0, -TypeScale.SMALL * 0.35)
			var grown := 1.0 + price_swell
			_words_on.draw_set_transform(heart - (heart * grown).rotated(price_lean), price_lean, Vector2.ONE * grown)
			RuneArt.draw_count(_words_on, price_coin, price, base, TypeScale.SMALL, printed(Palette.QUIET if price_swell <= 0.0 else Palette.QUIET.lerp(Palette.INK, minf(1.0, price_swell * 3.0)), suit), 0)
			_words_on.draw_set_transform(Vector2.ZERO)
		foot_top -= _foot_gap()
		if suit == Suit.RISE:
			# Ruled off, as a line of a table.
			_words_on.draw_line(Vector2(box.position.x - 6.0, foot_top + 3.0), Vector2(box.end.x + 6.0, foot_top + 3.0), pen, 1.5)
	var line_tall := ThemeDB.fallback_font.get_height(TypeScale.BODY)
	var said := _paragraph(body, TypeScale.BODY, box.size.x, maxi(1, int((foot_top - box.position.y) / line_tall)), middle)
	said.draw(_words_on.get_canvas_item(), box.position, pen)


func _foot_gap() -> float:
	return 6.0 if suit == Suit.RISE else 0.0


## Where its body and its foot are written.
func _text_box() -> Rect2:
	var hole := window()
	match suit:
		Suit.RISE:
			return Rect2(20.0, hole.end.y + 38.0, size.x - 40.0, size.y - 20.0 - hole.end.y - 38.0)
		Suit.RUNE:
			return Rect2(22.0, hole.end.y + 34.0, size.x - 44.0, size.y - 20.0 - hole.end.y - 34.0)
		Suit.ARTIFACT:
			return Rect2(22.0, hole.end.y + 36.0, size.x - 44.0, size.y - 19.0 - hole.end.y - 36.0)
	return Rect2(16.0, hole.end.y + 42.0, size.x - 32.0, size.y - 16.0 - hole.end.y - 42.0)


## The label of its case, above the card: who graded it and what it is at the left, its grade at the right.
func _print_label() -> void:
	var font := _type(0.6, 0.0, 1.0)
	var paper := Rect2(-3.0, 5.0 - LABEL, size.x + 6.0, LABEL - 11.0)
	_words_on.draw_rect(paper, Paper.EDGE.lerp(Palette.TEXT, 0.7))
	_words_on.draw_rect(Rect2(paper.position, Vector2(paper.size.x, 5.0)), printed(Palette.DANGER, Suit.RISE))
	_words_on.draw_rect(paper, Palette.INK, false, 1.5)
	var grade_wide := _wide(font, GRADE_OF, TypeScale.LEAD)
	var right := paper.end.x - 8.0
	_words_on.draw_string(font, Vector2(right - grade_wide, paper.end.y - 5.0), GRADE_OF, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LEAD, Palette.INK)
	var small := TypeScale.SMALLEST
	var word_wide := _wide(font, GRADE, small)
	_words_on.draw_string(font, Vector2(right - grade_wide - 8.0 - word_wide, paper.end.y - 6.0), GRADE, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.INK)
	var room := paper.size.x - grade_wide - word_wide - 32.0
	_words_on.draw_string(font, Vector2(paper.position.x + 8.0, paper.position.y + 17.0), fit(GRADER.to_upper(), small, room), HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.INK)
	_words_on.draw_string(ThemeDB.fallback_font, Vector2(paper.position.x + 8.0, paper.end.y - 6.0), fit(title, small, room), HORIZONTAL_ALIGNMENT_LEFT, -1, small, Palette.INK)


## The largest of `sizes` the name fits `wide` in.
func _name_size(font: Font, words: String, wide: float, sizes: Array[int]) -> int:
	for one: int in sizes:
		if _wide(font, words, one) <= wide:
			return one
	return sizes[-1]


func _plate(rect: Rect2, fill: Color) -> void:
	_words_on.draw_rect(rect, fill)
	_words_on.draw_rect(rect, Palette.INK, false, 2.0)


## A sports card: a panel in its colour about the picture, its kind in a corner, its name on a ribbon laid aslant over
## the picture's foot, and a ruled box for what it does.
func _print_sports(kind: String) -> void:
	var font := _type(0.9, 0.18, 0.0)
	var hole := window()
	var team := Palette.INK.lerp(color, 0.62)
	var panel := Rect2(12.0, 12.0, size.x - 24.0, hole.end.y + 22.0 - 12.0)
	# About the window, not over it.
	for part: Rect2 in [Rect2(panel.position, Vector2(panel.size.x, hole.position.y - panel.position.y)), Rect2(panel.position.x, hole.end.y, panel.size.x, panel.end.y - hole.end.y),
			Rect2(panel.position.x, hole.position.y, hole.position.x - panel.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, panel.end.x - hole.end.x, hole.size.y)]:
		_words_on.draw_rect(part, team)
	_words_on.draw_rect(panel, Palette.INK, false, 2.0)
	# On a pale panel the page's colour would not be read: ink there.
	var kind_ink := page() if Palette.contrast(page(), team) >= Palette.contrast(Palette.INK, team) else Palette.INK
	_words_on.draw_string(font, Vector2(20.0, 31.0), fit(kind.to_upper(), TypeScale.SMALL, size.x - 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.SMALL, kind_ink)
	var top := hole.end.y - 12.0
	var ribbon: PackedVector2Array = [Vector2(6.0, top + 8.0), Vector2(size.x - 6.0, top), Vector2(size.x - 6.0, top + 28.0), Vector2(6.0, top + 36.0)]
	_words_on.draw_colored_polygon(ribbon, Palette.INK)
	_words_on.draw_polyline(ribbon + PackedVector2Array([ribbon[0]]), page(), 1.5)
	var wide := size.x - 44.0
	var name_size := _name_size(font, title, wide, [TypeScale.LEAD, TypeScale.LIST, TypeScale.BODY, TypeScale.SMALL])
	_words_on.draw_set_transform(Vector2(18.0, top + 26.0), atan2(-8.0, size.x - 12.0))
	_words_on.draw_string(font, Vector2.ZERO, fit(title, name_size, wide), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, page())
	_words_on.draw_set_transform(Vector2.ZERO)
	var box := _text_box().grow_individual(6.0, 6.0, 6.0, 4.0)
	_words_on.draw_rect(box, Palette.INK, false, 1.5)


## A card from a game of spells: a plate for its name, one for its kind, and a box of parchment for its words.
func _print_spell(kind: String, kind_tint: Color) -> void:
	var font := ThemeDB.fallback_font
	var hole := window()
	var plate := Rect2(15.0, 15.0, size.x - 30.0, 26.0)
	_plate(plate, Paper.EDGE)
	var wide := plate.size.x - 14.0
	var name_size := _name_size(font, title, wide, [TypeScale.LIST, TypeScale.BODY, TypeScale.SMALL])
	_words_on.draw_string(font, Vector2(plate.position.x + 7.0, plate.position.y + 19.0), fit(title, name_size, wide), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Palette.INK)
	_words_on.draw_rect(hole.grow(3.0), Palette.INK, false, 2.0)
	var line := Rect2(15.0, hole.end.y + 5.0, size.x - 30.0, 21.0)
	_plate(line, Paper.EDGE.darkened(0.1))
	_words_on.draw_string(font, Vector2(line.position.x + 7.0, line.position.y + 15.5), fit(kind, TypeScale.SMALL, line.size.x - 60.0), HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.SMALL, Palette.inked(kind_tint, Paper.EDGE.darkened(0.1)))
	_plate(_text_box().grow_individual(7.0, 5.0, 7.0, 5.0), Paper.EDGE)


## An old card: ruled a second time inside its rim with a lozenge in each corner, its name in spaced capitals on a
## scroll over the window's foot, its kind under that.
func _print_woodcut(kind: String, kind_tint: Color) -> void:
	var font := _type(0.2, 0.0, 2.0)
	var hole := window()
	var ruled := Rect2(Vector2.ZERO, size).grow(-14.0)
	_words_on.draw_rect(ruled, Palette.INK, false, 1.0)
	for corner: Vector2 in [ruled.position, Vector2(ruled.end.x, ruled.position.y), ruled.end, Vector2(ruled.position.x, ruled.end.y)]:
		_words_on.draw_colored_polygon([corner + Vector2(0, -5), corner + Vector2(5, 0), corner + Vector2(0, 5), corner + Vector2(-5, 0)], Palette.INK)
	var top := hole.end.y - 13.0
	var left := 17.0
	var right := size.x - 17.0
	# Its two ends are cut as a swallow's tail.
	var scroll: PackedVector2Array = [Vector2(left, top), Vector2(right, top), Vector2(right - 7.0, top + 13.0), Vector2(right, top + 26.0), Vector2(left, top + 26.0), Vector2(left + 7.0, top + 13.0)]
	_words_on.draw_colored_polygon(scroll, Paper.EDGE)
	_words_on.draw_polyline(scroll + PackedVector2Array([scroll[0]]), Palette.INK, 2.0)
	var wide := right - left - 26.0
	var shown := title.to_upper()
	var sizes: Array[int] = [TypeScale.LIST, TypeScale.BODY, TypeScale.SMALL, TypeScale.SMALLEST]
	var name_size := _name_size(font, shown, wide, sizes)
	# A long name is set closer before it is cut short.
	for closer: float in [1.0, 0.0]:
		if _wide(font, shown, name_size) <= wide:
			break
		font = _type(0.2, 0.0, closer)
		name_size = _name_size(font, shown, wide, sizes)
	_words_on.draw_string(font, Vector2(left + 13.0, top + 13.0 + name_size * 0.36), fit(shown, name_size, wide), HORIZONTAL_ALIGNMENT_CENTER, wide, name_size, Palette.INK)
	_words_on.draw_string(ThemeDB.fallback_font, Vector2(22.0, top + 44.0), fit(kind, TypeScale.SMALL, size.x - 44.0), HORIZONTAL_ALIGNMENT_CENTER, size.x - 44.0, TypeScale.SMALL, printed(kind_tint, suit))


## A new card, on the same paper as the old ones: its kind on a tab of ink over the picture, its name large in
## capitals, ruled under in ink with a bar of its colour.
func _print_chrome(kind: String, kind_tint: Color) -> void:
	var font := _type(0.7, 0.0, 1.0)
	var hole := window()
	var shown_kind := fit(kind.to_upper(), TypeScale.SMALL, size.x - 110.0)
	_words_on.draw_rect(Rect2(6.0, 16.0, _wide(font, shown_kind, TypeScale.SMALL) + 20.0, 21.0), Palette.INK)
	_words_on.draw_string(font, Vector2(16.0, 31.5), shown_kind, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.SMALL, page().lerp(kind_tint, 0.5))
	var wide := size.x - 32.0
	var shown := title.to_upper()
	var name_size := _name_size(font, shown, wide, [TypeScale.LEAD, TypeScale.LIST, TypeScale.BODY, TypeScale.SMALL])
	_words_on.draw_string(font, Vector2(16.0, hole.end.y + 26.0), fit(shown, name_size, wide), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Palette.INK)
	var under := hole.end.y + 34.0
	_words_on.draw_line(Vector2(16.0, under), Vector2(size.x - 16.0, under), Palette.INK, 1.5)
	_plate(Rect2(16.0, under - 3.0, 38.0, 6.0), printed(color, suit))


## The fallback font made heavier, slanted, or spaced out: each game sets its names its own way.
static func _type(heavy: float, slant: float, spaced: float) -> Font:
	var made := FontVariation.new()
	made.base_font = ThemeDB.fallback_font
	made.variation_embolden = heavy
	made.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-slant, 1.0), Vector2.ZERO)
	made.set_spacing(TextServer.SPACING_GLYPH, roundi(spaced))
	return made


## Whether all of its body is printed, not cut with "…".
func says_all() -> bool:
	var box := _text_box()
	var room := box.size.y
	var foot_words := locked if locked != "" else held
	if foot_words != "" or price != "":
		room -= _paragraph(foot_words if foot_words != "" else " ", TypeScale.SMALL, box.size.x, 2).get_size().y + _foot_gap()
	return _paragraph(body, TypeScale.BODY, box.size.x, 99).get_size().y <= room


func _paragraph(words: String, font_size: int, wide: float, most: int, middle := false) -> TextParagraph:
	var lines := TextParagraph.new()
	lines.alignment = HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT
	lines.width = wide
	lines.max_lines_visible = most
	lines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_string(words, ThemeDB.fallback_font, font_size)
	return lines
