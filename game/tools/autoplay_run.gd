extends SceneTree
## Runs the auto-player over maps and prints how each went, over several seeds.
##   godot --headless --path game --script res://tools/autoplay_run.gd -- map_d01 map_d02 [--seeds=10] [--turns=40] [--without=u_dietmar] [--sneak]
##     [--level=20] [--sword=wpn_rapier]
## Each map uses its scene's own deploy roster at base stats (a first-time player's party). --level raises them all to that level
## (expected growth, certified at 15 into their first open class) with a Steel weapon each; --sword gives sword users that instead.

const Autoplay := preload("res://tools/autoplay.gd")

func _initialize() -> void:
	await process_frame
	var maps: Array = []
	var seeds := 10
	var max_turns := 40
	var without: Array = []
	var sneak := false
	var level := 0
	var sword := "wpn_sword_mid"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.trim_prefix("--seeds="))
		elif a.begins_with("--without="):
			without = a.trim_prefix("--without=").split(",")
		elif a.begins_with("--level="):
			level = int(a.trim_prefix("--level="))
		elif a.begins_with("--sword="):
			sword = a.trim_prefix("--sword=")
		elif a == "--sneak":
			sneak = true
		elif a.begins_with("--turns="):
			max_turns = int(a.trim_prefix("--turns="))
		else:
			maps.append(a)
	for map_id in maps:
		var wins := 0
		var turns := 0
		var fallen := 0
		var hp_lost := 0
		var notes: Dictionary = {}
		var across: Dictionary = {}         # cargo units delivered -> how many wins
		var runners := {"caught": 0, "got away": 0}      # a boss who runs (encounter_spawns.runs_within)
		for s in seeds:
			root.get_node("GameState").reset()
			var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
			if not without.is_empty():
				var ids: Array[String] = []
				ids.assign(Array(m.deploy_unit_ids).filter(func(u): return not without.has(u)))
				m.deploy_unit_ids = ids
			if level > 0:
				for uid in m.deploy_unit_ids:
					_raise(uid, level, sword)
			root.add_child(m)
			await process_frame
			var ap := Autoplay.new()
			ap.sneak = sneak
			var r: Dictionary = ap.play(m, s + 1, max_turns)
			if r["won"]:
				wins += 1
				turns += int(r["turns"])
				across[m.delivered.size()] = int(across.get(m.delivered.size(), 0)) + 1
			for e in m.enemies.filter(func(x): return x.has("runs_within")):
				runners["caught" if e.defeated and not e.get("got_away", false) else "got away"] += 1
			fallen += r["fallen"].size()
			hp_lost += int(r["hp_lost_pct"])
			for p in r["fallen"]:
				notes[p] = int(notes.get(p, 0)) + 1
			m.queue_free()
			await process_frame
		print("%s: won %d/%d, avg turns to win %s, avg HP lost %d%%, units lost %d (%s)" % [map_id, wins, seeds,
			("%.1f" % (float(turns) / wins)) if wins > 0 else "-", hp_lost / seeds, fallen, ", ".join(notes.keys().map(func(k): return "%s x%d" % [k, notes[k]]))])
		if across.keys() != [0] and not across.is_empty():
			print("  cargo delivered: %s" % ", ".join(across.keys().map(func(k): return "%d in %d wins" % [k, across[k]])))
		if runners["caught"] + runners["got away"] > 0:
			print("  the boss who runs: caught %d, got away %d" % [runners["caught"], runners["got away"]])
	quit()

func _raise(uid: String, level: int, sword: String) -> void:
	var p: Node = root.get_node("Progression")
	var eq: Node = root.get_node("Equipment")
	var gs: Node = root.get_node("GameState")
	p.ensure(uid)
	if not p.is_promoted(uid) and level >= int(p.param("promote_min_level")):
		p._apply_expected_levels(uid, int(p.param("promote_min_level")) - p.level(uid))
		for o in p.promotion_options(uid):
			if not o["locked"]:
				gs.gold = 100000
				p.promote(uid, o["class_id"])
				break
	p._apply_expected_levels(uid, level - p.level(uid))
	var art := str(p.class_row(uid).get("art_primary"))
	eq.convoy_add(sword if art == "sword" else "wpn_%s_mid" % art)
	if eq.take(uid, gs.convoy.size() - 1):
		eq.equip(uid, eq.inventory(uid).size() - 1)
