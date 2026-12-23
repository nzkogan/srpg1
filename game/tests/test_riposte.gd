extends SceneTree
## Chi Riposte (Nick, 2026-12-22, story ledger Q294): the Avatar's stance. +10% damage taken, +20% dealt in answer, until the
## next player turn; it takes the action.
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_riposte.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _index_of(m: Node, pid: String) -> int:
	for i in m.units.size():
		if m.units[i].get("punit_id", "") == pid:
			return i
	return -1

func _has_entry(m: Node) -> bool:
	return m.action_entries().any(func(e): return e["label"] == "Chi Riposte")

func _initialize() -> void:
	await process_frame
	var combat = load("res://scripts/combat.gd")
	var a := {"str": 25, "def": 0, "weapon_art": "sword"}
	var d := {"str": 25, "def": 5, "weapon_art": "sword"}
	var w := {"art": "sword", "might": 0}
	check(combat.damage(a, d, w, false) == 20, "a plain blow does 20")
	check(combat.damage(a, d.merged({"take_pct": 10}), w, false) == 22, "10% more taken: 22")
	check(combat.damage(a.merged({"deal_pct": 20}), d, w, false) == 24, "20% more dealt: 24")
	check(combat.damage(a.merged({"take_pct": 10}), d.merged({"deal_pct": 20}), w, false) == 20, "the other way round changes nothing")

	root.get_node("GameState").reset()
	var m: Node = load("res://scenes/map_d01.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var av := _index_of(m, "u_avatar")
	var other := 0 if av != 0 else 1
	check(av >= 0 and m.status_text.contains("[K] riposte"), "d01 deploys the Avatar and lists the key")
	m._select_unit(other)
	check(not _has_entry(m) and not m.take_riposte(), "nobody else has it")
	m._select_unit(av)
	check(_has_entry(m), "the Avatar's menu offers it")
	check(not m._combatant_for_unit("u_avatar").has("deal_pct"), "nothing changes before the stance")
	m._press(KEY_K)
	check(m.riposte_stance.has("u_avatar") and m.attacked_this_turn.has("u_avatar"), "[K] takes the stance and the action")
	check(m.info_text.contains("+10% damage taken") and m.info_text.contains("+20% damage in answer"), "the message gives both numbers (%s)" % m.info_text)
	var c: Dictionary = m._combatant_for_unit("u_avatar")
	check(c["take_pct"] == 10 and c["deal_pct"] == 20, "the Avatar fights with both")
	check(not _has_entry(m) and not m.take_riposte(), "not twice in a turn")
	var snap: Dictionary = m.capture_state()
	m.riposte_stance.clear()
	m._restore_progress(snap)
	check(m.riposte_stance.has("u_avatar"), "a suspended battle keeps the stance")
	m._next_turn()
	check(m.map_lost or (m.riposte_stance.is_empty() and not m._combatant_for_unit("u_avatar").has("take_pct")), "it ends when your next turn starts")
	m.queue_free()
	await process_frame
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
