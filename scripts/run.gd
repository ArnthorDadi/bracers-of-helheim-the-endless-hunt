class_name Run
extends RefCounted
## One hunt: a set number of maps, each deeper than the last. A fall ends it, and so does clearing the last.

## Maps in a hunt. The last one holds the end of it.
const LENGTH := 10
## Below the last map, where the one who owns the hunt waits. Only those who have won before find the way down.
const DEPTHS := LENGTH + 1


static func is_last(stage: int) -> bool:
	return stage >= LENGTH


static func is_depths(stage: int) -> bool:
	return stage > LENGTH


static func title(stage: int) -> String:
	if is_depths(stage):
		return "Helheim"
	return "Stage %d of %d" % [mini(stage, LENGTH), LENGTH]
