extends SceneTree
## Reads the log of his hunts and says how each stage went. Nothing is changed.
##   godot --headless --script tools/run_report.gd                      the log beside the save
##   godot --headless --script tools/run_report.gd -- path/to/runs.jsonl


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else RunLog.beside("user://save.json")
	var rows := RunLog.read(path)
	print("%s: %d lines" % [ProjectSettings.globalize_path(path), rows.size()])
	print(RunLog.table(rows))
	quit()
