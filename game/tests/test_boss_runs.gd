extends SceneTree
## Headless checks for a boss who runs (encounter_spawns.runs_within): on the grain road the boss of Jost's gang tries to
## escape, drops a member card if caught, and is remembered if not (story ledger, Q373).
var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("  FAIL: ", what)

func _map() -> Node:
	var m: Node = load("res://scenes/map_d03.tscn").instantiate()
	root.add_child(m)
	await process_frame
	return m

func _boss(m: Node) -> Dictionary:
	for e in m.enemies:
		if e.kind == "boss":
			return e
	return {}

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1

	gs.reset()
	var m: Node = await _map()
	var b := _boss(m)
	var home: Vector2i = b.pos
	m._enemy_act(b, rng)
	check(b.pos == home, "with nobody near, the boss holds the bridge")
	m.unit_positions["u_avatar"] = home + Vector2i(0, 4)
	m._enemy_act(b, rng)
	check(b.pos != home and m.enemy_log[-1] == "The Ford captain runs for it.", "with the Avatar 4 tiles off, the boss runs")
	m.unit_positions["u_avatar"] = Vector2i(0, 13)
	var turns := 1
	while not b.defeated and turns < 10:
		m._enemy_act(b, rng)
		turns += 1
	check(turns == 4 and b.get("got_away", false), "the boss doesn't stop, and is gone in 4 turns (%d)" % turns)
	check(m.enemy_log[-1] == "The Ford captain gets away." and m.enemy_log[-2] == "The Ford captain runs for it.", "and the enemy turn says so (%s)" % m.enemy_log[-1])
	check(not gs.has_flag("flag_d03_boss"), "nothing is settled until the map is won")
	m.map_won = true
	check(gs.get_flag("flag_d03_boss") == "escaped" and m._reward_text.contains("got away"), "escaped is remembered (%s)" % m._reward_text)
	m.queue_free()
	await process_frame

	gs.reset()
	m = await _map()
	b = _boss(m)
	b.hp -= 1
	m._enemy_act(b, rng)
	check(b.pos != home and not b.defeated, "a turn into the run, the boss can still be caught")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(m.capture_state()))
	m._restore_enemies(snap)
	b = _boss(m)
	var before: Vector2i = b.pos
	m._enemy_act(b, rng)
	check(b.pos != before and b.has("keepsake") and b.has("outcome_flag"), "a suspended battle remembers the run")
	m._defeat_enemy(b)
	check(m._take_material_notes().has("The Ford captain drops a member card."), "caught, the boss drops the card")
	m.map_won = true
	check(gs.get_flag("flag_d03_boss") == "caught" and m._reward_text.contains("You keep the member card."), "caught is remembered (%s)" % m._reward_text)
	m.queue_free()
	await process_frame

	gs.reset()
	m = await _map()
	m.map_won = true
	check(gs.get_flag("flag_d03_boss") == "escaped", "won with the boss still on the field: the boss is gone too")

	print("%d checks, %d failed" % [checks, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)
