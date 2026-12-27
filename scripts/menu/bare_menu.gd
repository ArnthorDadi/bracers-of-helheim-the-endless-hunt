class_name BareMenu
extends MenuList
## Which skill to fight a bare run with. It is the only thing he chooses.

signal closed
signal chosen(rune: StringName)

## The skill chosen last in this run of the game, to start on it next time.
static var last := 0


func _ready() -> void:
	row_height = 34.0
	font_size = 20
	Bare.load_once()
	add_note("Your changes from the dev menu are on: %d numbers." % Bare.changed().size() if Bare.is_tuned() else "Bare run: one skill, three stages, no upgrades. Nothing is saved.")
	for i: int in Bare.SKILLS.size():
		var id: StringName = Bare.SKILLS[i][0]
		add_item("%s:  %s" % [Bare.SKILLS[i][1], Bare.SKILLS[i][2]], func() -> void:
			last = i
			chosen.emit(id))
	add_item("Back", closed.emit)


func focus_first() -> void:
	wrap_ends()
	_quiet = true
	(get_child(1 + last) as Button).grab_focus()
	_quiet = false
