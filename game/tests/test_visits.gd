extends SceneTree
## Headless checks for visits (maps.visits): stopping at a family's door puts what they give in the convoy, once.
var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("  FAIL: ", what)

func _map() -> Node:
	var m: Node = load("res://scenes/map_d02.tscn").instantiate()
	root.add_child(m)
	await process_frame
	return m

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.reset()
	var door := Vector2i(14, 1)
	var m: Node = await _map()
	check(m._open_visits() == {door: "wpn_throwing_knives"} and m.view.visit_markers.has(door), "the family's door is open and marked")
	check(m.enemies.all(func(e): return not str(e.archetype["name"]).to_lower().contains("steward")), "nobody fights the steward")
	check(m.units.any(func(u): return u["punit_id"] == "u_ricberta"), "Ricberta is on the company's side")
	m.enemies.clear()
	m._next_turn()
	check(m.status_label.text.contains("A family to reach"), "the status line says so")
	var before: int = gs.convoy.size()
	m.unit_positions["u_sigrun"] = Vector2i(12, 1)
	for i in m.units.size():
		if m.units[i]["punit_id"] == "u_sigrun":
			m._select_unit(i)
	m._try_move_to(door)
	check(gs.convoy.size() == before + 1 and gs.convoy[-1]["weapon_id"] == "wpn_throwing_knives", "stopping there puts the knives in the convoy")
	var eq: Node = root.get_node("Equipment")
	check(eq.can_wield("u_sigrun", "wpn_throwing_knives") and not eq.can_wield("u_ricberta", "wpn_throwing_knives"), "a sword wielder can use them, and a lance wielder can't")
	check(root.get_node("Forge").catalogue("frg_standard_a").all(func(e): return e["weapon_id"] != "wpn_throwing_knives"), "no forge makes them")
	check(m.info_label.text.contains("The family gives Sigrun Throwing Knives"), "and says so (%s)" % m.info_label.text)
	check(m._open_visits().is_empty() and not m.view.visit_markers.has(door) and not m.map_won, "the door is done, and the battle goes on")
	check(not m.status_label.text.contains("A family to reach"), "the status line drops it")
	m.queue_free()
	await process_frame
	m = await _map()
	check(m._open_visits().is_empty() and m.view.visit_markers.is_empty(), "a second try at the map doesn't give it again")
	m.queue_free()
	await process_frame
	gs.reset()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
