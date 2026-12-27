class_name BareMenu
extends MenuList
## Which skill to fight a bare run with. It is the only thing he chooses.

signal closed
signal chosen(rune: StringName)

## The skill chosen last in this run of the game, to start on it next time. Below 0 for the one in the file.
static var last := -1


func _ready() -> void:
	row_height = 34.0
	font_size = 20
	Bare.load_now()
	add_note("balance.cfg cannot be read. Playing with the shipped numbers." if Bare.unreadable else "Your changes from balance.cfg are on." if Bare.is_tuned() else "Bare run: one skill, three stages. Clear each room to go on. Nothing is saved.")
	for i: int in Bare.SKILLS.size():
		var id: StringName = Bare.SKILLS[i][0]
		add_item("%s:  %s" % [Bare.SKILLS[i][1], Bare.SKILLS[i][2]], func() -> void:
			last = i
			chosen.emit(id))
	add_item("Back", closed.emit)


func focus_first() -> void:
	wrap_ends()
	_quiet = true
	var at := last
	for i: int in Bare.SKILLS.size():
		if last < 0 and Bare.SKILLS[i][0] == Bare.skill:
			at = i
	(get_child(1 + maxi(at, 0)) as Button).grab_focus()
	_quiet = false
