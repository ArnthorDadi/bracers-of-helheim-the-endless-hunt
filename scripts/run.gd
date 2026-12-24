class_name Run
extends RefCounted
## One hunt: a set number of maps, each deeper than the last. A fall ends it, and so does clearing the last.

## Maps in a hunt. The last one holds the end of it.
const LENGTH := 10


static func is_last(stage: int) -> bool:
	return stage >= LENGTH


static func title(stage: int) -> String:
	return "Stage %d of %d" % [mini(stage, LENGTH), LENGTH]
