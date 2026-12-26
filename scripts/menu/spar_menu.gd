class_name SparMenu
extends MenuList
## Who to spar against: every kind of enemy and every boss.

signal closed
signal chosen(kind: String)

## The kind chosen last in this run of the game, to start on it next time.
static var last := 0


func _ready() -> void:
	# Small rows, so thirteen of them fit below the title.
	row_height = 25.0
	font_size = 18
	add_theme_constant_override("separation", 2)
	add_note("Sparring: choose who to fight. Your saved gear, and nothing is saved.")
	for i: int in Sparring.KINDS.size():
		var kind: Array = Sparring.KINDS[i]
		var boss := (kind[2] as Array).is_empty()
		add_item("%s      boss" % kind[0] if boss else kind[0] as String, func() -> void:
			last = i
			chosen.emit(kind[0]))
	add_item("Back", closed.emit)


## Starts on the kind fought last.
func focus_first() -> void:
	wrap_ends()
	_quiet = true
	(get_child(1 + last) as Button).grab_focus()
	_quiet = false
