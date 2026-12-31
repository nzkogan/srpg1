extends SceneTree
## The 72 demons: the 'beat_bosses' goal on the nine kings' map, and chapter 32's sixteen (Nick, 2026-12-31; docs/design/DEMONS_ARC_DESIGN.md).
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_demons_arc.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _open(map_id: String) -> Node:
	root.get_node("GameState").reset()
	var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
	root.add_child(m)
	await process_frame
	return m

func _initialize() -> void:
	await process_frame
	var canon: Node = root.get_node("Canon")
	var patrons: Node = root.get_node("Patrons")

	var m: Node = await _open("map_e32_sanctified")
	check(m.map_row["objective_verb"] == "beat_bosses", "the kings' map is won by beating every boss")
	check(m.enemies.size() == 9 and m._bosses_left() == 9 and m.dens.is_empty(), "nine kings, nobody else, no reinforcements")
	var kings: Array = m.enemies.map(func(e): return e.archetype["patron_id"])
	kings.sort()
	var want: Array = canon.get_table("patrons").filter(func(p): return p["demon_rank"] == "King").map(func(p): return p["patron_id"])
	want.sort()
	check(kings == want, "they are canon's nine kings: %s" % [kings])
	check(m._goal_text() == "bring down every boss (9 left)", "the status line says how: %s" % m._goal_text())
	for e in m.enemies:
		var b: Dictionary = patrons.birth_of_enemy(e.archetype, m._enemy_key(e))
		var p: Dictionary = patrons.patron_for(str(b["sign"]), int(b["day"]))
		check(p["patron_id"] == e.archetype["patron_id"] and patrons.side_of(patrons.lean_of_enemy(b)) == "demon", "%s has his own gifts and seal" % e.archetype["name"])
		check(m._enemy_label(e) == e.archetype["name"], "%s goes by name" % e.archetype["name"])
	# in any order, and however each one leaves: a blow, words, or bad ground
	for i in [8, 3, 5, 0, 7, 1]:
		m._defeat_enemy(m.enemies[i])
	check(not m.map_won and m._bosses_left() == 3, "six down is not enough")
	m.enemies[2].defeated = true          # talked down
	m._boss_resolved(m.enemies[2], "yields")
	check(not m.map_won, "nor seven")
	m._rout_off(m.enemies[4])
	check(not m.map_won, "nor eight")
	m.turn = 50
	m._check_defend_win()
	check(not m.map_won, "it can't be waited out")
	m._defeat_enemy(m.enemies[6])
	check(m.map_won, "the ninth wins it")
	m.queue_free()
	await process_frame

	# the ground can finish the last one
	m = await _open("map_e32_sanctified")
	for i in range(1, 9):
		m._defeat_enemy(m.enemies[i])
	m.enemies[0].hp = 1
	m.grid[m.enemies[0].pos.y] = "m".repeat(m.grid[0].length())
	m._apply_hazard_damage()
	check(m.map_won, "a king who dies of the ground counts")
	m.queue_free()
	await process_frame

	# a map with an ordinary goal is not changed by it
	m = await _open("map_e32")
	check(m.map_row["objective_verb"] == "seize" and m.enemies.size() == 16 and m.dens.is_empty(), "chapter 32: sixteen, all here from the start, an ordinary goal")
	var fire := {}
	for s in canon.get_table("signs"):
		if s.get("element") == "fire":
			fire[s["sign_id"]] = true
	var seen := {}
	for e in m.enemies:
		var p = canon.find_by("patrons", "patron_id", e.archetype["patron_id"])
		check(p != null and fire.has(p["sign_id"]) and p["demon_rank"] != "King", "%s is a fire demon and no king" % e.archetype["name"])
		seen[e.archetype["patron_id"]] = true
	check(seen.size() == 16, "no demon is there twice")
	var boss: Array = m.enemies.filter(func(e): return e.kind == "boss")
	check(boss.size() == 1 and boss[0].pos == m.seize_pos, "one stands on the goal")
	m._defeat_enemy(boss[0])
	check(not m.map_won, "beating him isn't the goal: taking the tile is")
	m.queue_free()
	await process_frame

	print("%d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
