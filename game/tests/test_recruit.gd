extends SceneTree
## Headless checks for recruits (encounter_spawns.recruit_unit_id): Jost starts with the bandits on the grain road and
## changes sides when the Avatar talks to him mid-battle (story ledger, Q368).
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

func _jost(m: Node) -> Dictionary:
	for e in m.enemies:
		if e.has("recruit"):
			return e
	return {}

func _select(m: Node, pid: String) -> void:
	for i in m.units.size():
		if m.units[i]["punit_id"] == pid:
			m._select_unit(i)

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var ep: Node = root.get_node("Epilogue")
	gs.reset()
	var m: Node = await _map()
	var j := _jost(m)
	check(j.get("recruit") == "u_jost" and j.get("recruit_by") == "u_avatar", "Jost stands with the bandits, and listens to the Avatar")
	check(m._enemy_label(j) == "Jost" and m._enemy_label(m.enemies[0]) == "Rinko" and m._enemy_label(m.enemies[1]).begins_with("the "), "Jost and Rinko are called by name, the rest are not")
	check(not m._capture_gate(j)["ok"], "Jost can't be taken captive")
	var spot: Vector2i = j.pos + Vector2i(1, 0)

	m.unit_positions["u_sigrun"] = spot
	_select(m, "u_sigrun")
	m._begin_talk()
	check(m.info_label.text.contains("Jost: will only talk to the Avatar") or m.info_label.text.contains("Jost: will only talk to Avatar"), "the menu says who can (%s)" % m.info_label.text)
	var hp: int = m.unit_hp["u_sigrun"]
	var at: Vector2i = j.pos
	m._enemy_act(j, RandomNumberGenerator.new())
	check(m.unit_hp["u_sigrun"] == hp and j.pos == at and m.enemy_log[-1] == "Jost hesitates.", "Jost hesitates: no move, no attack")
	m._talk_toward(Vector2i(-1, 0))
	check(not j.defeated and not m.attacked_this_turn.has("u_sigrun"), "Sigrun can't talk Jost round, and it costs nothing to try")

	m.unit_positions["u_sigrun"] = Vector2i(9, 13)
	m.unit_positions["u_avatar"] = spot
	j.hp = 11
	var gold: int = gs.gold
	_select(m, "u_avatar")
	m._begin_talk()
	check(m.info_label.text.contains("Jost: will listen"), "the Avatar is told Jost will listen")
	m._talk_toward(Vector2i(-1, 0))
	check(m.info_label.text.contains("you hesitate; you know this is wrong") and m.info_label.text.contains("Jost: \"The boss is a coward") and m.info_label.text.contains("Jost joins the company"), "Jost joins (%s)" % m.info_label.text)
	check(j.defeated and m.unit_positions.get("u_jost") == j.pos and m.unit_hp["u_jost"] == 11, "on the same tile, with the HP left")
	check(m.attacked_this_turn.has("u_avatar") and not m.attacked_this_turn.has("u_jost") and gs.gold == gold, "it takes the Avatar's action; Jost can act at once")
	check(m.view.unit_tokens.has("u_jost"), "Jost's token is on the company's side")
	for i in 3:
		await process_frame
	var seen: Rect2 = m.info_label.get_global_rect()
	check(seen.size.y > 0 and Rect2(0, 0, 1152, 648).encloses(seen), "the words are inside the window (%s)" % seen)
	_select(m, "u_jost")
	check(not m.current_reachable.is_empty() and not m._weapon_for_unit(m.units[m.selected_unit_index]).is_empty(), "Jost can move and is armed")

	var snap = JSON.parse_string(JSON.stringify(m.capture_state()))
	m.queue_free()
	await process_frame
	gs.battle = snap
	var back: Node = await _map()
	check(back.units.any(func(u): return u["punit_id"] == "u_jost") and back.unit_positions.get("u_jost") == j.pos and back.unit_hp.get("u_jost") == 11, "a suspended battle resumes with Jost on our side")
	check(back.view.unit_tokens.has("u_jost") and _jost(back).defeated, "and not on theirs")
	back.map_won = true
	check(not ep.is_dead("u_jost"), "Jost lives")
	var scenes: Node = root.get_node("Scenes")
	check(gs.get_flag("flag_d03_jost") == "talked" and scenes.pending("ch_d03", "post-battle") == ["sc_d03_post", "sc_d03_jost"], "talked to, Jost has no camp scene, and the Tigers are named (ledger Q505)")
	back.queue_free()
	await process_frame

	gs.reset()
	var k: Node = await _map()
	_jost(k).defeated = true
	k.map_won = true
	check(ep.is_dead("u_jost"), "killed instead of talked to, Jost is dead for good")
	check(gs.get_flag("flag_d03_jost") == "fell" and scenes.pending("ch_d03", "post-battle") == ["sc_d03_post", "sc_d03_jost"], "and doesn't turn up at camp")
	k.queue_free()
	await process_frame
	check(gs.won_maps.has("map_d03"), "the map is won")
	var again: Node = await _map()
	check(_jost(again).is_empty(), "and a replay doesn't bring Jost back")
	again.queue_free()
	await process_frame

	gs.reset()
	var l: Node = await _map()
	l.map_won = true
	check(not ep.is_dead("u_jost") and root.get_node("Defections").joined("u_jost"), "left alive and never talked to, Jost still joins afterwards")
	check(gs.get_flag("flag_d03_jost") == "volunteers" and scenes.pending("ch_d03", "post-battle") == ["sc_d03_post", "sc_d03_camp"], "and volunteers at camp, after the wagons are counted (ledger Q499)")
	check(not l._reward_text.contains("Jost got away"), "the win says nothing of Jost getting away")
	l.queue_free()
	print("%d checks, %d failed" % [checks, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)
