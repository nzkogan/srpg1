extends SceneTree
## Headless checks for the scene pipeline (canon scenes tab): which scenes are available, shown once, how a
## card reads, the scene screen, and the two places scenes are staged -- before a chapter's map and on the way
## out of a won one.
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_scenes.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0
var _p: Node
var _gs: Node
var _s: Node

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	_p = root.get_node("Progression")
	_gs = root.get_node("GameState")
	_s = root.get_node("Scenes")
	await process_frame
	await _run()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _key(k: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	return ev

func _run() -> void:
	# ---- canon
	var types := {}
	for r in _s.rows():
		types[r["type"]] = int(types.get(r["type"], 0)) + 1
	check(_s.rows().size() == 53 and types == {"post-battle": 38, "pre-battle": 14, "narrative": 1}, "53 scenes: 38 after the battle, 14 before (Alexia's among them), 1 narrative (%s)" % str(types))
	# Brandt, Tyra and Orion (story ledger Q300, Q303): only once Brandt has joined, and only while he lives
	check(_s.pending("ch_m21", "post-battle").is_empty(), "no reunion before Brandt has joined")
	root.get_node("Progression").ensure("u_brandt")
	check(_s.pending("ch_m21", "pre-battle") == ["sc_m21_pre"] and _s.pending("ch_m21", "post-battle") == ["sc_m21_reunion", "sc_m21_goodbye"], "with him, a line before the battle, then the reunion and the goodbye after")
	var reunion: Array = _s.script("sc_m21_reunion")
	check(reunion.size() == 19 and reunion.all(func(l): return l["name"] == "" or l["speaker_id"] != ""), "every speaker in it is known (%d lines)" % reunion.size())
	check(reunion.back()["text"] == "I can't give you ten years back, but I can give you everything I have.", "and it ends on Brandt's promise")
	var goodbye: Array = _s.script("sc_m21_goodbye")
	check(goodbye.all(func(l): return l["name"] == "" or l["speaker_id"] != "") and goodbye.back()["text"] == "Don't die you dunce.", "the goodbye's speakers are known, and Tyra has the last word")
	root.get_node("Epilogue").note_fall("u_brandt", "map_a01", {"type": "unknown"})
	root.get_node("Epilogue").commit()
	check(_s.pending("ch_m21", "post-battle").is_empty(), "if he has fallen, it never plays")
	root.get_node("GameState").reset()

	# ---- the Dove Colony (story ledger Q417 to Q424): Buko only with Ricberta, Jost's words only with Jost
	_gs.reset()
	check(_s.pending("ch_p_karkadann", "pre-battle") == ["sc_p_karkadann_pre"], "without Ricberta or Jost, only the clearing")
	_p.state("u_ricberta")
	_p.state("u_jost")
	check(_s.pending("ch_p_karkadann", "pre-battle") == ["sc_p_karkadann_buko", "sc_p_karkadann_pre", "sc_p_karkadann_jost"], "with both: Buko, the clearing, then Jost")
	check(_s.pending("ch_p_karkadann", "post-battle") == ["sc_p_karkadann", "sc_p_karkadann_home"], "afterwards: the clearing, then home with the silkroot")
	_gs.named_slain.append("nmd_karkadann")
	check(_s.pending("ch_p_karkadann", "post-battle") == ["sc_p_karkadann_bird", "sc_p_karkadann_home"], "if the Karkadann was slain: the shining bird instead, then home")

	# ---- the fallen don't speak (Ricberta in Kest's scene, story ledger Q469)
	_gs.reset()
	_p.state("u_ricberta")
	var ricbertas := func(lines: Array): return lines.filter(func(l): return l["speaker_id"] == "u_ricberta").size()
	var kest_all: Array = _s.script("sc_d02_post")
	check(ricbertas.call(kest_all) == 1 and "Ricberta" in _s.speakers(_s.row("sc_d02_post")), "alive, Ricberta answers Kest")
	root.get_node("Epilogue").note_fall("u_ricberta", "map_d02", {"type": "unknown"})
	root.get_node("Epilogue").commit()
	var kest_without: Array = _s.script("sc_d02_post")
	check(ricbertas.call(kest_without) == 0 and kest_without.size() == kest_all.size() - 1, "fallen, only Ricberta's line is left out")
	check(not "Ricberta" in _s.speakers(_s.row("sc_d02_post")) and _s.pending("ch_d02", "post-battle") == ["sc_d02_post"], "the card doesn't name Ricberta, and Kest's scene still plays")

	# ---- conditions
	_gs.reset()
	check(not _s.available(_s.row("sc_h33_mercy_subterfuge")) and _s.pending("ch_h33_mercy", "pre-battle").is_empty(), "a scene that reads the verdict waits for one")
	_gs.set_flag("flag_hierophant_verdict", "mercy")
	check(_s.available(_s.row("sc_h33_mercy_subterfuge")) and _s.pending("ch_h33_mercy", "pre-battle") == ["sc_h33_mercy_subterfuge"], "...and shows once there is one")
	check(not _s.available(_s.row("sc_x11_writ")), "a scene that features Ricberta or Emmerich waits until one has joined")
	_p.state("u_emmerich")
	check(_s.available(_s.row("sc_x11_writ")), "...either will do")
	check(not _s.available(_s.row("sc_e31_ledger")), "the Ledger scene needs Maren or Kest")
	_p.state("u_kest")
	check(_s.available(_s.row("sc_e31_ledger")), "...flag_deaths is the epilogue record, always there")
	check(_s.available(_s.rows().filter(func(r): return r["chapter_id"] == "ch_d07")[0]), "a plain scene has no conditions")

	# ---- Alexia's one fixed scene
	_gs.reset()
	var alexia: Dictionary = _s.row("sc_alexia_fixed")
	check(alexia["chapter_id"] == "ch_rf20" and alexia["type"] == "pre-battle" and _s.speakers(alexia) == "Avatar, Alexia", "Alexia's scene: the eve of the Reunion, the avatar and Alexia (%s)" % _s.speakers(alexia))
	check(not _s.available(alexia) and _s.pending("ch_rf20", "pre-battle").is_empty(), "it waits until she has been with the company")
	_gs.defections["def_anselm"] = {"state": "gone"}
	_gs.defections["def_maren"] = {"state": "gone"}
	check(_s.available(alexia) and _s.pending("ch_rf20", "pre-battle") == ["sc_alexia_fixed"], "...with both defections resolved she is with it, and the scene is waiting")
	_gs.guests["gst_alexia"] = "departed"
	check(_s.available(alexia), "(and a guest who has gone still counts as met)")
	_gs.reset()
	_gs.defections["def_anselm"] = {"state": "gone"}
	check(not _s.available(alexia), "one defection alone does not bring her")
	_gs.reset()

	# ---- shown once
	_gs.reset()
	var d07: Array = _s.pending("ch_d07", "post-battle")
	check(d07.size() == 1 and _s.pending("ch_d07", "pre-battle").is_empty() and _s.pending("ch_nope", "post-battle").is_empty(), "a chapter's scene is waiting after its battle, not before, and no other chapter has it")
	_s.mark_seen(d07[0])
	check(_s.pending("ch_d07", "post-battle").is_empty() and _s.seen(d07[0]), "once shown it is not shown again")
	var d: Dictionary = _gs.to_dict()
	check(d["scenes_seen"] == {d07[0]: true} and _gs.validate(d) == "", "what has been seen is saved")
	_gs.reset()
	check(_gs.scenes_seen.is_empty(), "a new run sees them all again")

	# ---- the card
	check(_s.speakers(_s.row("sc_h31_capture")) == "Avatar, Methodios" and _s.speakers(_s.row("sc_x11_writ")) == "Avatar, the church surveyor", "speakers by name, units and npcs alike")
	var c: Dictionary = _s.card(_s.rows().filter(func(r): return r["chapter_id"] == "ch_k22")[0]["scene_id"])
	check(c["title"] == "What Feeds the Colossus -- after the battle" and c["note"].contains("no script yet") and c["text"] != "", "a card: chapter and when, the summary, and that it has no script yet (%s)" % c["title"])
	check(_s.card("sc_e31_ledger")["title"].ends_with("before the battle"), "a pre-battle card says so")
	check(not _s.has_script({"scene_id": "sc_x11_writ"}) and _s.has_script({"scene_id": "sc_d01_pre"}), "a scene with a dialogue file has a script")

	# ---- scripts (game/dialogue/<scene_id>.txt)
	var lines: Array = _s.script("sc_d01_pre")
	check(lines.size() >= 5 and lines[0]["name"] == "" and lines[0]["speaker_id"] == "", "a script opens with narration (no speaker): %s" % (str(lines[0]) if not lines.is_empty() else "none"))
	var avatar_lines: Array = lines.filter(func(l): return l["name"] == "Avatar")
	check(not avatar_lines.is_empty() and avatar_lines[0]["speaker_id"] == "u_avatar" and avatar_lines[0]["text"].begins_with("Who signed off"), "a speaker's name is matched to their id (for the portrait)")
	check(lines.all(func(l): return not l["text"].begins_with("#")), "notes are not lines")
	check(_s.script("sc_x11_writ").is_empty() and _s.script("sc_nope").is_empty(), "no file, no script")
	var memory: Array = _s.script("sc_f00_post")
	check(memory.any(func(l): return l["speaker_id"] == "pu_nashar"), "a memory's own people speak (the prologue roster)")
	for sid in ["sc_f00_pre", "sc_f00_post", "sc_d01_pre", "sc_d01_post", "sc_d02_pre", "sc_d02_ricberta", "sc_d02_post", "sc_d02_camp", "sc_d03_minix", "sc_d03_pre", "sc_d03_post", "sc_p_karkadann_buko", "sc_p_karkadann_pre", "sc_p_karkadann_jost", "sc_p_karkadann_home", "sc_p_karkadann", "sc_p_karkadann_bird"]:
		var r: Dictionary = _s.row(sid)
		var named: Array = _s.script(sid).filter(func(l): return l["name"] != "")
		check(not r.is_empty() and named.all(func(l): return l["speaker_id"] != ""), "%s: every speaker in the script is one of the scene's speakers" % sid)
	var flat: String = " ".join(_s.script("sc_f00_post").map(func(l): return l["text"]))
	check(not flat.contains("Belial"), "the prologue's script never shows the name")

	# ---- the screen plays a script line by line
	_gs.reset()
	_s.stage(["sc_d01_post"], "res://scenes/overworld.tscn")
	var ls: Node = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(ls)
	await process_frame
	var n: int = _s.script("sc_d01_post").size()
	check(ls._name.text == "" and ls._footer.text.contains("line 1 of %d" % n), "the first line is narration: no name (%s)" % ls._footer.text)
	ls.advance()
	check(ls._name.text == "Hedron" and ls._portrait.speaker_id == "u_hedron" and ls._portrait.visible, "the next is Hedron's, with Hedron's portrait")
	for i in n - 2:
		check(not ls.advance(), "line %d" % (i + 3))
	check(ls.advance() and _s.queue.is_empty(), "past the last line the screen is done")
	ls.queue_free()
	await process_frame

	await _kest_choice()

	# ---- the screen
	var ids: Array = ["sc_h31_capture", "sc_x11_writ"]
	var path: String = _s.stage(ids, "res://scenes/map_d07.tscn")
	check(path == "res://scenes/scene_screen.tscn" and _s.queue == ids and _s.next_path == "res://scenes/map_d07.tscn", "staging sets the queue and where to go next")
	var sc: Node = load(path).instantiate()
	root.add_child(sc)
	await process_frame
	check(_s.seen("sc_h31_capture") and not _s.seen("sc_x11_writ") and sc._title.text.contains("after the battle") and sc._speakers.text.contains("Methodios"), "the first card is shown, and counted as seen")
	check(not sc.advance() and _s.seen("sc_x11_writ") and sc._footer.text.contains("Scene 2 of 2"), "Enter shows the next")
	check(sc.advance() and _s.queue.is_empty() and _s.next_path == "res://scenes/overworld.tscn", "...and then the screen is done, and the hand-off is cleared")
	sc.queue_free()
	await process_frame
	_gs.reset()
	_s.stage(["sc_h31_capture", "sc_x11_writ", "sc_e32_perverse"], "res://scenes/overworld.tscn")
	sc = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(sc)
	await process_frame
	sc._unhandled_input(_key(KEY_ESCAPE))
	check(_s.seen("sc_h31_capture") and _s.seen("sc_x11_writ") and _s.seen("sc_e32_perverse"), "Escape skips the rest, which still count as seen")
	sc.queue_free()
	await process_frame

	# ---- before a chapter's map
	_gs.reset()
	_gs.set_flag("flag_hierophant_verdict", "execution")
	var ow: Node2D = load("res://scenes/overworld.tscn").instantiate()
	ow.animate = false
	root.add_child(ow)
	await process_frame
	var war1: Dictionary = {}
	for lid in ow.locations:
		for e in ow.locations[lid]["chapters"]:
			if e.chapter["chapter_id"] == "ch_h34_war1":
				war1 = e
	var map_path: String = ow.scene_for(war1)
	var staged: String = ow.launch_path(war1)
	check(staged == "res://scenes/scene_screen.tscn" and _s.queue == ["sc_h34_war1"] and _s.next_path == map_path, "a chapter with a scene before its battle goes to the scene first, then the map")
	_s.mark_seen("sc_h34_war1")
	check(ow.launch_path(war1) == map_path, "...once")
	var plain: Dictionary = {}
	for lid in ow.locations:
		for e in ow.locations[lid]["chapters"]:
			if e.chapter["chapter_id"] == "ch_d07":
				plain = e
	check(ow.launch_path(plain) == ow.scene_for(plain) and ow.launch_path(plain) != "res://scenes/scene_screen.tscn", "a chapter whose scene comes after goes straight to its map")
	ow.queue_free()
	await process_frame

	# ---- on the way out of a won map
	_gs.reset()
	var m: Node = load("res://scenes/map_d07.tscn").instantiate()
	m.enemy_phase_enabled = false
	root.add_child(m)
	await process_frame
	check(m._way_out() == "res://scenes/overworld.tscn", "before the win, out is the overworld")
	m.map_won = true
	await process_frame
	check(m._way_out() == "res://scenes/scene_screen.tscn" and _s.queue.size() == 1 and _s.next_path == "res://scenes/overworld.tscn", "a won map leads out through its post-battle scene")
	_s.mark_seen(_s.queue[0])
	check(m._way_out() == "res://scenes/overworld.tscn", "...and plainly once it has been seen")
	m.queue_free()
	await process_frame
	_gs.reset()
	var f: Node = load("res://scenes/map_f01.tscn").instantiate()
	f.enemy_phase_enabled = false
	root.add_child(f)
	await process_frame
	f.map_won = true
	await process_frame
	check(f._way_out() == "res://scenes/overworld.tscn", "a memory has no scenes")
	f.queue_free()
	await process_frame

## Kest's scene, up to the choice.
func _at_choice(gold: int, before: Array = []) -> Node:
	_gs.reset()
	_gs.gold = gold
	_gs.won_maps["map_d02"] = true
	_s.stage(before + ["sc_d02_post"], "res://scenes/overworld.tscn")
	var k: Node = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(k)
	await process_frame
	for i in 40:
		if k._choosing.is_empty():
			k.advance()
	return k

## Pay Kest or don't (story ledger Q471, Q472): the one choice in a scene.
func _kest_choice() -> void:
	var joined := func(): return root.get_node("Defections").joined("u_kest")
	var k: Node = await _at_choice(500)
	check(k._choices.visible and k._choices.get_child_count() == 2 and k._name.text == "Kest", "after Kest's last line, two buttons")
	check(not k.advance() and k._index == 0 and _gs.gold == 500, "a click elsewhere doesn't answer")
	k._unhandled_input(_key(KEY_ENTER))
	k._unhandled_input(_key(KEY_ESCAPE))
	check(not k._choosing.is_empty() and not _gs.has_flag("flag_kest_terms"), "nor does Enter with nothing picked, nor Escape")
	k._unhandled_input(_key(KEY_1))
	check(_gs.gold == 300 and _gs.get_flag("flag_kest_terms") == "paid" and joined.call(), "paying takes 200 gold, and Kest is in")
	check(_s.queue.is_empty() and not _s.seen("sc_d02_camp") and not _s.pending("ch_d02", "post-battle").has("sc_d02_camp"), "no camp scene, then or later")
	check(not _s.choose("sc_d02_post", 0) and _gs.gold == 300, "it can't be paid twice")
	k.queue_free()

	k = await _at_choice(500)
	k._unhandled_input(_key(KEY_RIGHT))
	k._unhandled_input(_key(KEY_RIGHT))
	k._unhandled_input(_key(KEY_ENTER))
	check(_gs.gold == 500 and _gs.get_flag("flag_kest_terms") == "refused" and joined.call(), "refusing (arrows and Enter) costs nothing, and Kest is in")
	check(k._ids == ["sc_d02_post", "sc_d02_camp"] and k._index == 1 and _s.seen("sc_d02_camp") and not k._choices.visible, "and the camp scene plays next")
	for i in _s.script("sc_d02_camp").size():
		k.advance()
	check(k._index == 2 and _s.queue.is_empty(), "then on to the world map")
	var names := func(): return _s.script("sc_d02_camp").map(func(l): return l["name"])
	check(names.call().slice(-2) == ["Hedron", "Kest"], "Hedron catches Kest, who has the last word (Q473, Q476)")
	_gs.epilogue = {"deaths": {"u_hedron": {}}}
	check(names.call().slice(-2) == ["Hedron", "Kest"] and _s.speakers(_s.row("sc_d02_camp")).contains("Hedron"), "retired from battle, he is still there (Nick, 2027-01-01)")
	_gs.epilogue = {"deaths": {"u_kest": {}}}
	check(not names.call().has("Kest"), "someone who has died has no lines")
	_gs.epilogue = {}
	var saved: Dictionary = _gs.to_dict()
	_gs.reset()
	_gs.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(_gs.get_flag("flag_kest_terms") == "refused", "the answer is in the save")
	k.queue_free()

	k = await _at_choice(199)
	check(k._choices.get_child(0).disabled and not k._choices.get_child(1).disabled, "with 199 gold the pay button is off")
	k._unhandled_input(_key(KEY_1))
	check(_gs.gold == 199 and not _gs.has_flag("flag_kest_terms"), "its number does nothing")
	k._unhandled_input(_key(KEY_LEFT))
	k._unhandled_input(_key(KEY_ENTER))
	check(_gs.get_flag("flag_kest_terms") == "refused" and k._index == 1, "but refusing goes on")
	k.queue_free()

	_gs.reset()
	_gs.gold = 200
	_s.stage(["sc_d02_ricberta", "sc_d02_post"], "res://scenes/overworld.tscn")
	k = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(k)
	await process_frame
	k._unhandled_input(_key(KEY_ESCAPE))
	check(k._index == 1 and not k._choosing.is_empty() and k._choices.get_child_count() == 2, "Escape skips to the choice, not past it")
	k._unhandled_input(_key(KEY_1))
	check(_gs.gold == 0 and _gs.get_flag("flag_kest_terms") == "paid", "exactly 200 is enough")
	k.queue_free()
	await process_frame
	_gs.reset()
