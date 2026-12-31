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

	await _earth_air_water(canon)

	print("%d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

## Chapters 33 to 35: the right demons, an ordinary goal each, and across the arc every one of the 72 once.
func _earth_air_water(canon: Node) -> void:
	var all := {}
	for row in canon.get_table("encounter_spawns"):
		if row["map_id"] in ["map_e32", "map_e33", "map_e34", "map_e35", "map_e32_sanctified"]:
			var a = canon.find_by("enemy_archetypes", "enemy_id", row["enemy_id"])
			if a.get("patron_id") != null:
				all[a["patron_id"]] = int(all.get(a["patron_id"], 0)) + 1
	check(all.size() == 72 and all.values().all(func(n): return n == 1), "all 72 are on the road, once each (%d)" % all.size())
	for want in [["map_e33", "escape", "earth", 16, 16], ["map_e34", "retrieve", "air", 16, 16], ["map_e35", "defend", "water", 15, 18]]:
		var m: Node = await _open(want[0])
		var demons: Array = m.enemies.filter(func(e): return e.archetype.get("patron_id") != null)
		check(m.map_row["objective_verb"] == want[1] and demons.size() == want[3] and m.enemies.size() == want[4] and m.dens.is_empty(), "%s: who is there and the goal" % want[0])
		for e in demons:
			var p = canon.find_by("patrons", "patron_id", e.archetype["patron_id"])
			check(canon.find_by("signs", "sign_id", p["sign_id"])["element"] == want[2] and p["demon_rank"] != "King", "%s belongs to %s" % [e.archetype["name"], want[2]])
		m.queue_free()
		await process_frame

	# chapter 34: both who must get out can, on foot or on the wing
	var g: Node = await _open("map_e34")
	check(g._terrain_cost(g.escape_pos, "infantry") == 1 and g._terrain_cost(g.escape_pos, "flying") == 1, "a flier can leave with the prize")
	check(not g.enemies.any(func(e): return e.pos == g.retrieve_pos), "nobody stands on the prize")
	check(g.status_text.contains("Take the rune stone") and not g.status_text.contains("slay"), "the status line asks for the stone, nothing else: %s" % g.status_text)
	g._defeat_enemy(g.enemies.filter(func(e): return e.kind == "boss")[0])
	check(not g.map_won, "beating Malphas doesn't win it: the stone does (Q455)")
	g._retrieve_step("u_kest", "Kest", g.retrieve_pos)
	check(g.retrieved and not g.map_won and not g.status_text.contains("slay"), "taking it opens the way out")
	g._retrieve_step("u_avatar", "Avatar", g.escape_pos)
	check(not g.map_won, "the Avatar waits for Ricberta")
	g._retrieve_step("u_ricberta", "Ricberta", g.escape_pos)
	check(g.map_won, "both out with the stone wins it")
	g.queue_free()
	await process_frame
	g = await _open("map_e33")
	check(g._terrain_cost(g.escape_pos, "flying") >= g.IMPASSABLE, "an escape map's way out is unchanged")
	g.queue_free()
	await process_frame

	# chapter 35: his death is game over, the Avatar's is not (Q177, Q179)
	var him := "cargo_e35_enlightened"
	var m: Node = await _open("map_e35")
	check(m.unit_positions.has(him) and m._weapon_for_unit(m.defender_row_for(him)).is_empty(), "the Enlightened One is on the map and unarmed")
	check(m._goal_text() == "hold until turn 10 and keep the Enlightened One alive", "the status line says how: %s" % m._goal_text())
	check(not m.enemies.any(func(e): return e.kind == "boss"), "no boss whose fall would end it early")
	for e in m.enemies:
		var w: Dictionary = m._enemy_weapon(e)
		var far := int(w.get("range_max", 1))
		check(not m.enemy_reach(e, int(m.MOVEMENT_TYPE_DEFAULT_MOVE.get(e.archetype.get("movement_type", "infantry"), 5))).keys().any(
			func(t): return m._distance(t, m.unit_positions[him]) <= maxi(2, far)), "%s can't strike him on turn 1" % e.archetype["name"])
	m._kill_unit("u_avatar")
	check(not m.map_lost, "the Avatar can fall here and the battle goes on")
	m._kill_unit("u_kest")
	check(not m.map_lost, "so can anyone else")
	m._kill_unit(him)
	check(m.map_lost and str(m.status_text).contains("Enlightened One"), "his death loses it: %s" % m.status_text)
	m.queue_free()
	await process_frame
	m = await _open("map_e35")
	m.turn = 10
	m._check_defend_win()
	check(m.map_won, "it is won at turn 10")
	m.queue_free()
	await process_frame
