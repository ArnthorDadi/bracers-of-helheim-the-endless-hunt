extends SceneTree
## godot --headless --script tests/run_tests.gd

var _failed := 0
var _passed := 0


func _initialize() -> void:
	_test_stat_order()
	_test_tagged_mods()
	_test_links()
	_test_supports()
	_test_ailments()
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(label: String, actual: Variant, expected: Variant) -> void:
	var same: bool = is_equal_approx(actual, expected) if expected is float else actual == expected
	if same:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL %s: expected %s, got %s" % [label, expected, actual])


func _mod(kind: StatMod.Kind, value: float, tag: StringName = &"") -> StatMod:
	return StatMod.make(&"damage", kind, value, tag)


func _bracer(layout: int, ids: Array) -> Bracer:
	var bracer := Bracer.new()
	bracer.layout = layout
	for i: int in ids.size():
		if ids[i] != &"":
			bracer.set_socket(i, RuneLibrary.find(ids[i]))
	return bracer


func _test_stat_order() -> void:
	var mods: Array[StatMod] = [
		_mod(StatMod.Kind.FLAT, 10.0), _mod(StatMod.Kind.INCREASED, 0.5), _mod(StatMod.Kind.INCREASED, 0.5),
		_mod(StatMod.Kind.MORE, 0.5), _mod(StatMod.Kind.MORE, 0.5)]
	_check("flat, then increased adds, then more multiplies", StatMod.total(10.0, &"damage", mods, []), 90.0)
	_check("other stats are untouched", StatMod.total(10.0, &"radius", mods, []), 10.0)


func _test_tagged_mods() -> void:
	var mods: Array[StatMod] = [_mod(StatMod.Kind.INCREASED, 0.5, &"physical")]
	_check("physical bonus helps physical", StatMod.total(10.0, &"damage", mods, [&"physical"]), 15.0)
	_check("physical bonus skips fire", StatMod.total(10.0, &"damage", mods, [&"fire"]), 10.0)


func _test_links() -> void:
	_check("pairs", _bracer(0, []).group_of(0), [0, 1] as Array[int])
	_check("unlinked socket is alone", _bracer(1, []).group_of(3), [3] as Array[int])
	_check("links pass through sockets", _bracer(2, []).group_of(0).size(), 4)
	var worn := _bracer(0, [&"mjolnir", &"", &"splinter", &""]).resolve([])
	_check("unlinked support does nothing", worn[0].projectiles, 1)
	_check("two skills share one support", _bracer(2, [&"jotunn", &"ember", &"nifl"]).resolve([])[1].supports.size(), 1)


func _test_supports() -> void:
	var spec := _bracer(2, [&"mjolnir", &"splinter", &"leap", &"ember"]).resolve([])[0]
	_check("splinter adds projectiles", spec.projectiles, 3)
	_check("leap adds chains", spec.chains, 2)
	_check("less damage multiplies", float(spec.parts[&"lightning"]), 22.0 * 0.7 * 0.85)
	_check("ember adds fire", float(spec.parts[&"fire"]), 22.0 * 0.7 * 0.85 * 0.4)
	var slam := _bracer(2, [&"jotunn", &"splinter", &"reach", &"haste"]).resolve([])[0]
	_check("splinter ignored on a slam", slam.ignored.size(), 1)
	_check("ignored support has no penalty", slam.hit_damage(), 34.0 * 0.85)
	_check("reach widens", slam.radius, 95.0 * 1.45)
	_check("haste shortens cooldown", slam.cooldown, 0.5)


func _test_ailments() -> void:
	var ailments := Ailments.new()
	_check("no shock before the hit", ailments.damage_taken(), 1.0)
	ailments.apply_hit({&"lightning": 20.0}, 100.0)
	_check("shock scales with hit size", ailments.damage_taken(), 1.2)
	ailments.apply_hit({&"lightning": 500.0}, 100.0)
	_check("shock is capped", ailments.damage_taken(), 1.5)
	ailments.tick(3.0)
	_check("shock ends", ailments.damage_taken(), 1.0)
	for i: int in 5:
		ailments.apply_hit({&"fire": 10.0}, 100.0)
	_check("burn stack limit", ailments.burn_stacks(), 3)
	_check("burn damage", ailments.tick(1.0), 15.0)
	_check("burn stops on time", ailments.tick(5.0), 15.0)
	ailments.apply_hit({&"ice": 1.0}, 100.0)
	_check("chill slows", ailments.speed_factor(), 0.7)
