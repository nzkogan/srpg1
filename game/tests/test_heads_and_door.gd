extends SceneTree
## Headless checks for heads and a door (docs/design/HEADS_AND_DOOR_DESIGN.md): at His Lake each giant head speaks once, the door opens
## after the last, and only then can Pintra be reached. Also that the chapter's scenes play in order on either road.
var fails := 0
var checks := 0
const MAP := "res://scenes/map_p_pambo.tscn"

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)

func _map() -> Node:
	var m: Node = load(MAP).instantiate()
	root.add_child(m)
	await process_frame
	m.enemy_phase_enabled = false
	m._next_turn()
	return m

## Puts a unit on a free tile below a tile and walks it on.
func _step_onto(m: Node, pid: String, tile: Vector2i, from := Vector2i(0, 1)) -> void:
	for i in m.units.size():
		if m.units[i]["punit_id"] == pid:
			m.unit_positions[pid] = tile + from
			m.moved_this_turn.erase(pid)
			m._select_unit(i)
	m._try_move_to(tile)

func _clear_enemies(m: Node) -> void:
	for e in m.enemies:
		m._defeat_enemy(e)

func _free_map(m: Node) -> void:
	m.queue_free()
	await process_frame
	root.get_node("GameState").reset()

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var scenes: Node = root.get_node("Scenes")
	gs.reset()

	# ---- closed
	var m: Node = await _map()
	check(m.head_tiles.size() == 7 and not m.door_open() and m.view.head_markers.size() == 7 and m.view.door_markers.size() == 2, "seven silent heads and a closed door")
	check(m.status_text.contains("7 left") and m.status_text.contains("Pintra"), "the status line says what to do")
	for kind in ["infantry", "armor", "riding", "flying"]:
		var reach: Dictionary = m._compute_reachable(Vector2i(8, 12), 999, kind)
		check(kind == "flying" or not reach.has(m.seize_pos), "%s can't get to Pintra while the door is shut" % kind)
		check(m.head_tiles.all(func(t): return reach.has(t)), "%s can reach every head" % kind)
	_step_onto(m, "u_avatar", m.seize_pos, Vector2i(-1, 0))
	check(not m.map_won, "whoever gets in some other way (on wings) hasn't won while the door is shut")

	# ---- a guard keeps everyone off its head
	var guards: Array = m.enemies.filter(func(e): return e.kind == "boss")
	check(guards.size() == 3 and guards.all(func(e): return m.head_tiles.has(e.pos)), "three heads have a guard standing before them")
	_step_onto(m, "u_jost", guards[0].pos)
	check(m.heads_spoken.is_empty(), "nobody can use a head while its guard stands there")
	_clear_enemies(m)
	check(not m.map_won, "beating every ghost isn't a win")

	# ---- they speak, in the charges' order whichever head is first
	_step_onto(m, "u_jost", m.head_tiles[6])
	check(m.info_text.contains("1 of 7") and m.info_text.contains("Conspiracy against the church") and not m.view.visit_markers.has(m.head_tiles[6]), "the first head used gives the first charge (%s)" % m.info_text)
	check(not m.attacked_this_turn.has("u_jost"), "hearing it doesn't use up the action")
	_step_onto(m, "u_ricberta", m.head_tiles[6])
	check(m.heads_spoken.size() == 1, "each speaks once")
	for i in [0, 1, 2]:
		_step_onto(m, "u_hedron", m.head_tiles[i])
	check(m.heads_spoken.size() == 4 and m.info_text.contains("Feeding the condemned") and not m.door_open(), "four have spoken, and the door is still shut")

	# ---- a battle saved half way resumes half way
	gs.battle = gs.restore(JSON.parse_string(JSON.stringify(m.capture_state())))
	m.queue_free()
	await process_frame
	m = load(MAP).instantiate()
	root.add_child(m)
	await process_frame
	m.enemy_phase_enabled = false
	check(m.heads_spoken.size() == 4 and m.view.visit_markers.size() == 3 and not m.door_open(), "a resumed battle remembers which heads have spoken")
	for i in [3, 4, 5]:
		_step_onto(m, "u_hedron", m.head_tiles[i])
	check(m.door_open() and m.info_text.contains("Evading a lawful death") and m.info_text.contains("The door opens") and m.view.door_markers.is_empty(), "the last head opens the door (%s)" % m.info_text)
	check(m.status_text.contains("reach Pintra") and m._compute_reachable(Vector2i(8, 12), 999, "infantry").has(m.seize_pos), "now there is a way to Pintra")
	gs.battle = gs.restore(JSON.parse_string(JSON.stringify(m.capture_state())))
	m.queue_free()
	await process_frame
	m = load(MAP).instantiate()
	root.add_child(m)
	await process_frame
	check(m.door_open() and m._effective_symbol(m.door_tiles[0]) == "." and m.view.door_markers.is_empty(), "a battle saved with the door open resumes with it open")
	_step_onto(m, "u_ricberta", m.seize_pos, Vector2i(-1, 0))
	check(m.map_won and m.status_text.contains("Ricberta reaches Pintra"), "reaching him wins (%s)" % m.status_text)
	await _free_map(m)

	# ---- whoever falls in the trial wakes up on the island (Nick, Q567); the Avatar's fall still loses the battle
	var ep: Node = root.get_node("Epilogue")
	m = await _map()
	var carried: int = root.get_node("Equipment").inventory("u_jost").size()
	m._kill_unit("u_jost")
	check(not m.unit_positions.has("u_jost") and not ep.is_pending("u_jost"), "a fall in the trial takes them off the map but isn't recorded")
	check(ep.fall_line("u_jost", "Jost", m.map_id).contains("back after the battle") and ep.fall_line("u_jost", "Jost", "map_d05") == "Jost falls.", "and the battle says so, here only")
	_clear_enemies(m)
	for t in m.head_tiles:
		_step_onto(m, "u_ricberta", t)
	_step_onto(m, "u_ricberta", m.seize_pos, Vector2i(-1, 0))
	check(m.map_won and not ep.is_dead("u_jost") and not root.get_node("Defections").is_gone("u_jost") and root.get_node("Equipment").inventory("u_jost").size() == carried, "after the win Jost is in the company again, pack and all")
	await _free_map(m)
	m = await _map()
	m._kill_unit("u_avatar")
	check(m.map_lost, "if the Avatar falls, the battle is lost")
	await _free_map(m)

	# ---- every other seize map is as it was
	m = load("res://scenes/map_d02.tscn").instantiate()
	root.add_child(m)
	await process_frame
	check(m.door_open() and m.status_text.contains("take the marked tile") and m.view.head_markers.is_empty(), "a map with no heads has no door to wait for")
	await _free_map(m)

	# ---- the scenes, by road
	gs.won_maps["map_d07"] = true
	check(scenes.pending("ch_p_pambo", "pre-battle") == ["sc_p_pambo"], "on the Diadem's road: Nick's talk with Pambo")
	check(scenes.pending("ch_p_pambo", "post-battle") == ["sc_p_pambo_pintra", "sc_p_pambo_after", "sc_p_pambo_evening", "sc_p_pambo_villagers"], "...then Pintra, the goodbye, the last evening and the villagers")
	var evening: Array = scenes.script("sc_p_pambo_evening")
	check(evening.any(func(l): return l["name"] == "Jost") and evening.back()["name"] == "Hedron", "Jost opens the last evening and Hedron closes it")
	check(scenes.script("sc_p_pambo_villagers").back()["text"].ends_with("find their way to Pambo."), "the chapter closes on the cats")
	root.get_node("Epilogue").note_fall("u_jost", "map_d05", {"type": "unknown"})
	root.get_node("Epilogue").commit()
	evening = scenes.script("sc_p_pambo_evening")
	check(not evening.any(func(l): return l["name"] == "Jost") and evening.any(func(l): return "TK" in l["text"]) and evening.back()["name"] == "Hedron", "if Jost has died: a gap for Nick, and Hedron still speaks")
	gs.reset()
	gs.won_maps["map_a07"] = true
	check(scenes.pending("ch_p_pambo", "pre-battle") == ["sc_p_pambo_assembly"] and scenes.pending("ch_p_pambo", "post-battle").has("sc_p_pambo_evening_assembly") and not scenes.pending("ch_p_pambo", "post-battle").has("sc_p_pambo_evening"), "on the Assembly's road: its own versions")
	gs.reset()

	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
