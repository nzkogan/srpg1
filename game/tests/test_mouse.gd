extends SceneTree
## Headless checks that the mouse reaches the game: real clicks are pushed through the window, the way a player's are, so
## anything drawn on top that swallows them fails here. (The other tests call the game's functions directly.)
## Covers the world map, moving / selecting / attacking on the battle maps, and the 3D prologue.
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_mouse.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0
var screen: SubViewport

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	screen = SubViewport.new()            # a headless window has no real size, so the scenes run in a screen of their own
	screen.size = Vector2i(1152, 648)
	screen.handle_input_locally = true
	root.add_child(screen)
	await process_frame
	await _overworld()
	for id in ["map_f00", "map_d01", "map_d02", "map_d03"]:
		await _battle(id)
	await _statue()
	await _attack()
	await _diorama()
	await _scene_choice()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	screen.push_input(motion)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		screen.push_input(ev)
	await process_frame

func _free(n: Node) -> void:
	n.queue_free()
	await process_frame

func _map(id: String) -> Node:
	root.get_node("GameState").reset()
	var m: Node = load("res://scenes/%s.tscn" % id).instantiate()
	m.enemy_phase_enabled = false
	screen.add_child(m)
	await process_frame
	if m.turn == 0:
		m._next_turn()
	await process_frame
	return m

func _px(m: Node, tile: Vector2i) -> Vector2:
	var cell := float(m.view.CELL_SIZE)
	return m.view.get_global_transform_with_canvas() * ((Vector2(tile) + Vector2(0.5, 0.5)) * cell)

func _overworld() -> void:
	root.get_node("GameState").reset()
	var ow: Node = load("res://scenes/overworld.tscn").instantiate()
	ow.launch_enabled = false
	screen.add_child(ow)
	await process_frame
	var played: Array = []
	ow.chapter_launched.connect(func(id): played.append(id))
	await _click(ow.locations[ow.party_location]["pos"])
	check(played == ["ch_f00"], "clicking the place you stand on plays it (%s)" % str(played))
	await _free(ow)
	root.get_node("GameState").won_maps["map_f00"] = true
	ow = load("res://scenes/overworld.tscn").instantiate()
	ow.launch_enabled = false
	screen.add_child(ow)
	await process_frame
	await _click(ow.locations["loc_weighbridge"]["pos"])
	check(ow.is_walking() or ow.party_location == "loc_weighbridge", "clicking another place walks there")
	await _free(ow)

func _battle(id: String) -> void:
	var m: Node = await _map(id)
	var pid: String = m.units[0]["punit_id"]
	var other: int = 1
	await _click(_px(m, m.unit_positions[m.units[other]["punit_id"]]))
	check(m.selected_unit_index == other and not m.moved_this_turn.has(pid), "%s: clicking one of your units selects them" % id)
	await _click(_px(m, m.unit_positions[pid]))
	check(m.selected_unit_index == 0 and m.moved_this_turn.is_empty(), "%s: and back again, with nobody moved" % id)
	await _click(_px(m, m.unit_positions[pid]))
	check(m.moved_this_turn.is_empty(), "%s: clicking the selected unit doesn't spend their move" % id)
	var taken: Array = m.unit_positions.values()
	for e in m.enemies:
		taken.append(e.pos)
	for t in m.current_reachable:
		if not taken.has(t) and t != m.seize_pos:
			await _click(_px(m, t))
			check(m.unit_positions.get(pid) == t, "%s: clicking a blue tile moves the unit there" % id)
			break
	await _free(m)

func _statue() -> void:
	var m: Node = await _map("map_f00")
	var statue := _px(m, Vector2i(9, 1))
	await _click(statue)
	check(m.statue_hp == m.statue_max_hp, "the statue can't be struck from across the map")
	m.unit_positions["pu_sargath"] = Vector2i(8, 1)
	m._select_unit(0)
	await _click(statue)
	check(m.statue_hp == m.statue_max_hp - 14, "clicking it from the next tile strikes it (%d)" % m.statue_hp)
	await _free(m)

func _attack() -> void:
	var m: Node = await _map("map_f00")
	var foe: Dictionary = m.enemies[0]
	m.unit_positions["pu_sargath"] = foe.pos + Vector2i(1, 0)
	m._select_unit(0)
	await _click(_px(m, foe.pos))
	check(not m.attacked_this_turn.has("pu_sargath"), "the first click on an enemy only shows the forecast")
	await _click(_px(m, foe.pos))
	check(m.attacked_this_turn.has("pu_sargath"), "the second attacks")
	await _free(m)

func _diorama() -> void:
	var d: Node = load("res://scenes/f00_diorama.tscn").instantiate()
	screen.add_child(d)
	await process_frame
	await process_frame
	var b = d.board
	check(d._map_is_clear(), "3D: no tile starts under an info panel")
	for i in b.units.size():
		d._select_unit((i + 1) % b.units.size())
		await _click(_body(d, b.unit_positions[b.units[i]["punit_id"]]))
		check(d.selected_unit_index == i, "3D: clicking %s's body selects them" % b.units[i]["name"])
	d._next_turn()
	d._select_unit(0)
	await _click(_body(d, b.unit_positions["pu_sargath"]))
	check(d.moved_this_turn.is_empty(), "3D: clicking the selected unit doesn't move them")
	var hits := 0
	for eid in b.enemy_positions:
		if d._pick_tile_under_mouse(_body(d, b.enemy_positions[eid])) == b.enemy_positions[eid]:
			hits += 1
	check(hits == b.enemies.size(), "3D: every enemy's body picks that enemy (%d of %d)" % [hits, b.enemies.size()])
	await _click(_body(d, b.enemy_positions["pe_quay_1"]))
	check(b.acted_this_turn.has("pu_sargath"), "3D: clicking an enemy's body attacks them")
	d._select_unit(3)
	var before: Vector2i = b.unit_positions["pu_bel_iddin"]
	await _click(d.camera.unproject_position(b.tile_world_center(before + Vector2i(0, -1)) + Vector3(0.34, 0, 0)))
	check(b.unit_positions["pu_bel_iddin"] == before + Vector2i(0, -1), "3D: clicking the ground moves the unit")
	await _free(d)

func _body(d: Node, tile: Vector2i) -> Vector2:
	return d.camera.unproject_position(d.board.tile_world_center(tile, 0.62))

## Kest's price (the one choice in a scene): real clicks on the two buttons.
func _scene_choice() -> void:
	var gs: Node = root.get_node("GameState")
	var sc: Node = root.get_node("Scenes")
	for i in 2:
		gs.reset()
		gs.gold = 500
		sc.stage(["sc_d02_post"], "res://scenes/overworld.tscn")
		var s: Node = load("res://scenes/scene_screen.tscn").instantiate()
		screen.add_child(s)
		await process_frame
		for k in sc.script("sc_d02_post").size():
			await _click(Vector2(500, 200))
		await process_frame
		check(s._choices.visible, "scene: clicking through reaches the choice")
		await _click(Vector2(500, 200))
		check(not gs.has_flag("flag_kest_terms"), "scene: a click beside the buttons doesn't answer")
		await _click(s._choices.get_child(i).get_global_rect().get_center())
		check(gs.get_flag("flag_kest_terms") == ["paid", "refused"][i] and gs.gold == [300, 500][i], "scene: clicking button %d answers" % (i + 1))
		await _free(s)
	gs.reset()
