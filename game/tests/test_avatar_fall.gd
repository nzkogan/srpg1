extends SceneTree
## The Avatar's death is game over (story ledger Q177): when the Avatar falls the map is lost at once, even
## with other units still standing; any other unit's fall leaves the map in play.
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_avatar_fall.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	await process_frame
	await _run()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _load(map_id: String) -> Node:
	root.get_node("GameState").reset()
	var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
	root.add_child(m)
	await process_frame
	return m

func _run() -> void:
	var m: Node = await _load("map_d01")
	check(m.unit_positions.has("u_avatar"), "the Avatar deploys on map_d01")
	var other := ""
	for pid in m.unit_positions:
		if pid != "u_avatar":
			other = pid
			break
	check(other != "", "map_d01 deploys someone besides the Avatar")
	m._kill_unit(other)
	check(not m.map_lost, "another unit's fall does not end the map")
	m._kill_unit("u_avatar")
	check(m.map_lost, "the Avatar's fall ends the map")
	check(not m.unit_positions.is_empty(), "the map is lost with other units still standing")
	check(str(m.status_text).contains("Avatar"), "the status line says the Avatar has fallen")
	m.queue_free()
	await process_frame
