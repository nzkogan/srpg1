extends SceneTree
## Headless checks for a 'retrieve' map (docs/design/RETRIEVE_DESIGN.md): the Dove Colony is won by taking the silkroot and
## getting the Avatar and Ricberta out, or by bringing down the Karkadann.
var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)

func _map(without: String = "") -> Node:
	var m: Node = load("res://scenes/map_p_karkadann.tscn").instantiate()
	var ids: Array[String] = []
	ids.assign(Array(m.deploy_unit_ids).filter(func(u): return u != without))
	m.deploy_unit_ids = ids
	root.add_child(m)
	await process_frame
	m.enemy_phase_enabled = false
	m._next_turn()
	return m

## Puts a unit beside a tile and walks it on.
func _step_onto(m: Node, pid: String, tile: Vector2i) -> void:
	for i in m.units.size():
		if m.units[i]["punit_id"] == pid:
			m.unit_positions[pid] = tile + Vector2i(-1, 0)
			m.moved_this_turn.erase(pid)
			m._select_unit(i)
	m._try_move_to(tile)

func _beast(m: Node) -> Dictionary:
	return m.enemies.filter(func(e): return e.kind == "boss")[0]

func _free_map(m: Node) -> void:
	m.queue_free()
	await process_frame
	root.get_node("GameState").reset()

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.reset()

	# ---- the root and the way out
	var m: Node = await _map()
	check(m.unit_positions.has("u_avatar") and m.unit_positions.has("u_ricberta"), "the Avatar and Ricberta are both there")
	check(m.view.visit_markers.has(m.retrieve_pos) and m.status_label.text.contains("Take the silkroot"), "the root is marked, and the status line says what to do")
	_step_onto(m, "u_jost", m.escape_pos)
	check(m.unit_positions.has("u_jost") and not m.map_won, "before the root is taken the way out does nothing")
	var beast: Dictionary = _beast(m)
	var post: Vector2i = beast.pos
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	m._enemy_act(beast, rng)
	check(beast.pos == post, "the Karkadann keeps its post")
	_step_onto(m, "u_jost", m.retrieve_pos)
	check(m.retrieved and not m.map_won and not m.view.visit_markers.has(m.retrieve_pos), "anyone can take the root; that alone doesn't win")
	check(m.status_label.text.contains("Get out: Avatar and Ricberta"), "the status line says who must get out")
	_step_onto(m, "u_avatar", m.escape_pos)
	check(not m.unit_positions.has("u_avatar") and not m.map_won, "the Avatar is out; Ricberta isn't")

	# ---- a battle saved half way out resumes half way out
	gs.battle = gs.restore(JSON.parse_string(JSON.stringify(m.capture_state())))
	m.queue_free()
	await process_frame
	m = load("res://scenes/map_p_karkadann.tscn").instantiate()
	root.add_child(m)
	await process_frame
	beast = _beast(m)
	check(m.retrieved and m.escaped_ids == ["u_avatar"] and not m.unit_positions.has("u_avatar") and m.view.visit_markers.is_empty(), "a resumed battle remembers the root and who is out")
	_step_onto(m, "u_ricberta", m.escape_pos)
	check(m.map_won and not beast.defeated and m.status_text.contains("silkroot"), "both are out: won, and the Karkadann lives")
	check(gs.named_slain.is_empty(), "nobody has slain a Named")
	await _free_map(m)

	# ---- the beast gives chase
	m = await _map()
	beast = _beast(m)
	post = beast.pos
	_step_onto(m, "u_jost", m.retrieve_pos)
	m.unit_positions["u_jost"] = Vector2i(0, 11)
	m._enemy_act(beast, rng)
	check(beast.pos != post, "once the root is taken the Karkadann leaves its post")
	await _free_map(m)

	# ---- slaying it, with or without the root
	m = await _map()
	m._defeat_enemy(_beast(m))
	check(m.map_won and not m.retrieved and m.status_text.begins_with("The Karkadann falls"), "slaying it wins (%s)" % m.status_text)
	check(gs.named_slain.has("nmd_karkadann"), "...and is remembered")
	await _free_map(m)

	# ---- Ricberta isn't there, or falls
	m = await _map("u_ricberta")
	_step_onto(m, "u_jost", m.retrieve_pos)
	_step_onto(m, "u_avatar", m.escape_pos)
	check(m.map_won, "without Ricberta, the Avatar getting out is enough")
	await _free_map(m)
	m = await _map()
	_step_onto(m, "u_jost", m.retrieve_pos)
	_step_onto(m, "u_avatar", m.escape_pos)
	check(not m.map_won, "the Avatar waits for Ricberta")
	m._kill_unit("u_ricberta")
	check(m.map_won and not m.map_lost, "...unless she falls")
	await _free_map(m)
	m = await _map()
	_step_onto(m, "u_jost", m.retrieve_pos)
	_step_onto(m, "u_ricberta", m.escape_pos)
	m._kill_unit("u_avatar")
	check(m.map_lost and not m.map_won, "the Avatar's death still loses it")
	await _free_map(m)

	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
