class_name Run
extends RefCounted
## One hunt: a set number of stages, each deeper than the last. A fall ends it, and so does clearing the last.


static func title(stage: int) -> String:
	return "Stage %d of %d" % [mini(stage, StageNumbers.length), StageNumbers.length]
