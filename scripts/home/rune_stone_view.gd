class_name RuneStoneView
extends StationView
## Feeds spare runes to another, which gains levels.

const COLUMNS := 7
const TILES_AT := Vector2(480, 190)
const STEP := Vector2(102, 116)
const TARGET := Rect2(130, 200, 200, 200)

var _tiles: Array[RuneTile] = []
## The rune to raise, or null.
var _target: Rune
var _food: Array[Rune] = []
var _feed := Button.new()


func _init() -> void:
	super()
	_title = "Rune stone"
	_feed.position = Vector2(80, 540)
	_feed.size = Vector2(300, 60)
	_feed.add_theme_font_size_override("font_size", 20)
	style_card(_feed, Station.RUNE)
	_feed.pressed.connect(_feed_target)
	add_child(_feed)


func open() -> void:
	_target = null
	_food.clear()
	super()


## The first click chooses the rune to raise, and more clicks choose what it eats.
func _click(tile: ItemTile, _button: MouseButton, _shift: bool) -> void:
	var rune := tile.item as Rune
	if rune == _target:
		_target = null
		_food.clear()
	elif _target == null:
		_target = rune
	elif _food.has(rune):
		_food.erase(rune)
	elif inventory.slots.has(rune) and not inventory.is_last_skill(rune, _food):
		_food.append(rune)
	Sound.play(&"socket")
	_refresh()


func _refresh() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var focused_rune := (focused as RuneTile).item if focused is RuneTile and _tiles.has(focused) else _target
	for tile: RuneTile in _tiles:
		tile.queue_free()
	_tiles.clear()
	var runes := inventory.runes()
	for i: int in runes.size():
		var tile := RuneTile.make(runes[i], TILES_AT + STEP * Vector2(i % COLUMNS, i / COLUMNS))
		tile.worn = not inventory.slots.has(runes[i])
		tile.is_target = runes[i] == _target
		tile.is_food = _food.has(runes[i])
		tile.is_last_skill = not tile.is_food and not tile.is_target and inventory.is_last_skill(runes[i], _food)
		tile.worth = Inventory.rune_worth(runes[i]) if _target != null and not tile.worn and not tile.is_target and not tile.is_last_skill else 0
		tile.clicked.connect(_click)
		add_child(tile)
		_tiles.append(tile)
	_line = "Choose the rune to make stronger." if _target == null else "Choose the runes to feed it. They are used up. Click %s again to change it." % _target.title
	_feed.visible = _target != null
	_feed.disabled = _food.is_empty()
	_feed.text = "Feed it runes" if _food.is_empty() else "Feed it: level %d to %d" % [_target.level, _target.level + _gain()]
	queue_redraw()
	if focused == _feed and _feed.visible and not _feed.disabled:
		return
	# The tiles are new, so the keyboard needs to find its place again.
	for tile: RuneTile in _tiles:
		if tile.item == focused_rune:
			tile.grab_focus()
			return
	if not _tiles.is_empty():
		_tiles[0].grab_focus()


func _gain() -> int:
	return _food.reduce(func(sum: int, rune: Rune) -> int: return sum + Inventory.rune_worth(rune), 0)


func _feed_target() -> void:
	inventory.feed_rune(_target, _food)
	_food.clear()
	Sound.play(&"power_up")
	_refresh()


func _draw() -> void:
	super()
	draw_rect(TARGET.grow(14.0), PANEL)
	draw_rect(TARGET.grow(14.0), Station.RUNE if _target != null else BORDER.darkened(0.4), false, 3.0)
	if _target != null:
		ItemArt.draw_rune(self, TARGET, _target)
		var middle := TARGET.get_center().x
		var level := "Level %d" % _target.level
		TitleCard.draw_text(self, _target.title, Vector2(middle - TitleCard.width_of(_target.title, 24) / 2.0, TARGET.end.y + 56), 24, _target.color, 4)
		TitleCard.draw_text(self, level, Vector2(middle - TitleCard.width_of(level, 18) / 2.0, TARGET.end.y + 86), 18, QUIET, 4)
