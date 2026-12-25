class_name RunLog
extends RefCounted
## What his hunts were like, for tuning: a file of lines beside the save, one JSON object a line. A line for
## every stage he fought, every room without a fight, and every hunt's end. It never leaves the machine.

const VERSION := 1
## Bytes. Past this the older half of the lines is dropped.
const CAP := 1_000_000
## With fewer tries than this a stage is not called easy or hard.
const FEW := 6


## Where the log of the hunts saved at `save_path` lies. None where nothing is saved.
static func beside(save_path: String) -> String:
	return "" if save_path == "" else save_path.get_basename() + "_runs.jsonl"


static func append(path: String, row: Dictionary, cap := CAP) -> bool:
	if path == "":
		return false
	row["v"] = VERSION
	var file := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.seek_end()
	file.store_line(JSON.stringify(row))
	var length := file.get_length()
	file.close()
	if length > cap:
		_trim(path)
	return true


## The newer half stays.
static func _trim(path: String) -> void:
	var lines := FileAccess.get_file_as_string(path).split("\n", false)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	for i: int in range(lines.size() / 2, lines.size()):
		file.store_line(lines[i])
	file.close()


## Every line that is one of ours, oldest first. A line that cannot be read is passed over.
static func read(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if path == "" or not FileAccess.file_exists(path):
		return rows
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var row: Variant = JSON.parse_string(line)
		if row is Dictionary and (row as Dictionary).has("kind"):
			rows.append(row)
	return rows


static func median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var middle := sorted.size() / 2
	return sorted[middle] if sorted.size() % 2 == 1 else (sorted[middle - 1] + sorted[middle]) / 2.0


## One for each stage he fought on, in order: how many tries, how they ended, and what that says of it.
## `cleared` counts the tries where the boss fell, `died` those where he fell first, `quit` those left or abandoned.
static func stages(rows: Array[Dictionary]) -> Array[Dictionary]:
	var by_stage := {}
	for row: Dictionary in rows:
		if row["kind"] == "stage":
			var stage := int(row.get("stage", 0))
			if not by_stage.has(stage):
				by_stage[stage] = []
			(by_stage[stage] as Array).append(row)
	var numbers := by_stage.keys()
	numbers.sort()
	var out: Array[Dictionary] = []
	for stage: int in numbers:
		var tries: Array = by_stage[stage]
		var cleared := 0
		var died := 0
		var quit := 0
		var boss_times: Array[float] = []
		var lowest: Array[float] = []
		var hits: Array[float] = []
		var killers := {}
		for row: Dictionary in tries:
			var fell: bool = row.get("boss_fell", false)
			cleared += int(fell)
			lowest.append(float(row.get("lowest", 1.0)))
			hits.append(float(row.get("hits", 0)))
			if fell and float(row.get("boss_seconds", -1.0)) >= 0.0:
				boss_times.append(float(row["boss_seconds"]))
			if not fell and row.get("outcome", "") == "died":
				died += 1
				var killer := String(row.get("killer", ""))
				killers[killer] = int(killers.get(killer, 0)) + 1
			elif not fell:
				quit += 1
		var worst := ""
		for killer: String in killers:
			if worst == "" or int(killers[killer]) > int(killers[worst]):
				worst = killer
		var rate := float(cleared) / tries.size()
		var low := median(lowest)
		var verdict := "fair"
		if tries.size() < FEW:
			verdict = "too few"
		elif rate < 0.5:
			verdict = "hard"
		elif rate >= 0.9 and low >= 0.6:
			verdict = "easy"
		elif low < 0.25:
			verdict = "tight"
		out.append({"stage": stage, "tries": tries.size(), "cleared": cleared, "died": died, "quit": quit, "boss_seconds": median(boss_times),
			"lowest": low, "hits": median(hits), "killer": worst, "verdict": verdict})
	return out


## The same, and the hunts' ends, as words for a terminal.
static func table(rows: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	var ends := {"won": 0, "died": 0, "abandoned": 0}
	var reached: Array[float] = []
	for row: Dictionary in rows:
		if row["kind"] == "hunt":
			ends[row.get("outcome", "died")] = int(ends.get(row.get("outcome", "died"), 0)) + 1
			reached.append(float(row.get("stage", 1)))
	lines.append("Hunts ended: %d (won %d, died %d, abandoned %d), middle one ended on stage %d" % [reached.size(), ends["won"], ends["died"], ends["abandoned"], roundi(median(reached))])
	lines.append("")
	lines.append("stage  tries  boss fell  died  left  boss in  lowest health  hits  says     most deaths to")
	for one: Dictionary in stages(rows):
		lines.append("%5d  %5d  %8d%%  %4d  %4d  %6ds  %12d%%  %4d  %-7s  %s" % [one["stage"], one["tries"], roundi(100.0 * one["cleared"] / one["tries"]), one["died"], one["quit"],
			roundi(one["boss_seconds"]), roundi(one["lowest"] * 100.0), roundi(one["hits"]), one["verdict"], one["killer"]])
	lines.append("")
	lines.append("easy: the boss fell 9 times in 10 and his health seldom dropped under 60%. hard: the boss fell less than half the time.")
	lines.append("tight: he wins, with health under 25%% on the way. Nothing is said of a stage with fewer than %d tries." % FEW)
	return "\n".join(lines)
