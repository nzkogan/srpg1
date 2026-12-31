extends SceneTree
## The level curve (docs/design/LEVEL_CURVE_DESIGN.md): no cap and no reset, EXP for winning a map, enemies at the map's level.
##   godot --headless --path game --script res://tests/test_level_curve.gd

const PLAIN := ["1", "2", "3", "paralogue"]
var _failures := 0
var _checks := 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	await process_frame
	var p: Node = root.get_node("Progression")
	var g: Node = root.get_node("GameState")
	var c: Node = root.get_node("Canon")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3

	# no cap, and a class change never resets the level
	g.reset()
	p.ensure("u_jost")
	p.grant_exp("u_jost", 100 * 40, rng)
	check(p.level("u_jost") == 45, "40 levels of EXP take Jost from 5 to 45 (%d)" % p.level("u_jost"))
	g.gold = 99999
	check(p.promote("u_jost", "cls_warrior")["ok"] and p.level("u_jost") == 45, "certifying leaves the level alone")
	p.grant_exp("u_jost", 500, rng)
	check(p.level("u_jost") == 50, "and there is nothing in the way past 45")

	# EXP for winning: more for those behind, nothing for those far ahead
	var par: int = p.victory_exp(30, 30)
	check(par > 100 and p.victory_exp(27, 30) > par and p.victory_exp(32, 30) < par and p.victory_exp(40, 30) == 0, "a win pays by how far behind the map a unit is")
	check(p.victory_exp(1, 45) == int(p.param("win_exp_max")) and p.victory_exp(30, 30, false) < par, "it is capped, and the bench earns less")
	g.reset()
	for uid in ["u_jost", "u_sigrun", "u_tancred"]:
		p.ensure(uid)
	var rose: Dictionary = p.award_victory(9, ["u_jost"], rng)
	check(rose.has("u_jost") and rose.has("u_sigrun") and p.level("u_jost") > p.level("u_sigrun") and not g.progression.has("u_maren"), "the whole company learns, whoever fought most, and nobody who hasn't joined (%s)" % [rose])
	check(p.award_victory(0, ["u_jost"], rng).is_empty(), "a map without a level (a memory, a try-out) pays nothing")

	# someone who comes back catches up
	g.progression["u_sigrun"]["level"] = 30
	g.progression["u_tancred"]["level"] = 30
	p.catch_up("u_jost")
	check(p.level("u_jost") == 30 - int(p.param("catchup_gap")), "catch-up brings a returner to just under the squad (%d)" % p.level("u_jost"))

	# enemies grow by their own profile, and canon's row is left alone
	var row: Dictionary = c.find_by("enemy_archetypes", "enemy_id", "ea_war_captain")
	var up: Dictionary = p.enemy_at_level(row, 40, "wpn_lance_high")
	check(up["level"] == 40 and up["hp"] > row["hp"] and up["str"] > row["str"] and up["def"] > row["def"] and up["weapon_id"] == "wpn_lance_high" and row["level"] == 20, "a captain at 40 is a bigger captain")
	var down: Dictionary = p.enemy_at_level(row, 1)
	check(down["hp"] >= 1 and p.STATS.all(func(s): return down[s] <= row[s] and down[s] >= 0), "and a smaller one below their own level")

	# every campaign map has a level, it never drops along a road, and its enemies fit it
	for ch in c.get_table("chapters"):
		if ch.get("map_id") == null or not PLAIN.has(str(ch["act"])):
			continue
		var lv: int = p.map_level(ch["map_id"])
		check(lv >= 1, "%s has a level" % ch["map_id"])
		if ch["act"] == "3":
			check(lv >= 30, "%s is an Act 3 map: level 30 or more (%d)" % [ch["map_id"], lv])
	check(p.map_level("map_h34_war3") >= 40 and p.map_level("map_h34_war3") <= 45, "the last battle is for a company at 40 to 45")
	check(p.map_level("map_e32_sanctified") >= 40 and p.map_level("map_e32_perverse") >= 40, "so are the Enlightened One's endings")
	for map_id in ["map_d10", "map_rf20", "map_h34_war3"]:
		var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
		root.add_child(m)
		await process_frame
		var party: int = p.map_level(map_id)
		check(m.enemies.all(func(e): return absi(int(e.archetype["level"]) - party) <= 6 and e.hp == int(e.archetype["hp"])), "%s: everyone on it is within 6 levels of %d" % [map_id, party])
		m.queue_free()
		await process_frame
	# Act 3 leans on who is there, not on waves
	for d in ["map_h31", "map_h33_mercy", "map_h34_war3", "map_e31", "map_e32_sanctified", "map_e32_perverse", "map_k21", "map_k22"]:
		check(not c.get_table("encounter_spawns").any(func(s): return s["map_id"] == d and s["kind"] == "den"), "%s sends no reinforcements" % d)

	# winning a map pays it once
	g.reset()
	var won: Node = load("res://scenes/map_d05.tscn").instantiate()
	root.add_child(won)
	await process_frame
	var was: int = p.level("u_tancred")
	won.map_won = true
	check(p.level("u_tancred") > was and won._reward_text.contains("Levels: "), "winning raises the company and says so (%s)" % won._reward_text)
	var after: int = p.level("u_tancred")
	won._settle_rewards()
	check(p.level("u_tancred") == after, "and only once a map")
	won.queue_free()
	await process_frame
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
