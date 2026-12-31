extends SceneTree
## Ozun, the late recruit (Nick, 2026-12-31, ledger Q452 to Q462): rides with an axe, joins in chapter 20, leaves for good after chapter 31 on
## the Enlightened One's road, stays on the Hierophant's, and has no support talks to show while they are unwritten.
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_ozun.gd
## Exits 0 if every check passes, 1 otherwise.

const ROAD := ["map_rf20", "map_k21", "map_k22", "map_e31", "map_h31", "map_h33_mercy", "map_h34_war1", "map_h34_war2", "map_h34_war3"]

var _failures: int = 0
var _checks: int = 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var p: Node = root.get_node("Progression")
	var d: Node = root.get_node("Defections")
	var eq: Node = root.get_node("Equipment")
	var sup: Node = root.get_node("Supports")
	gs.reset()
	for f in DirAccess.get_files_at("res://scenes"):
		if f.begins_with("map_") and f.ends_with(".tscn"):
			var has: bool = FileAccess.get_file_as_string("res://scenes/" + f).contains("\"u_ozun\"")
			check(has == ROAD.has(f.trim_suffix(".tscn")), "%s: fielded only from chapter 20 to 31 and on the Hierophant's road" % f)

	# someone who comes late is not left behind
	for uid in ["u_avatar", "u_hedron", "u_rinsa"]:
		p.ensure(uid)
		p._apply_expected_levels(uid, 27 - p.level(uid))
	var m: Node = load("res://scenes/map_rf20.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var row: Dictionary = m.defender_row_for("u_ozun")
	check(not row.is_empty() and row["movement_type"] == "riding" and row["weapon_art"] == "axe", "he rides, with an axe")
	check(p.level("u_ozun") >= p.squad_median("u_ozun") - 3 and p.level("u_ozun") > 15, "he arrives within three levels of the company (%d, median %d)" % [p.level("u_ozun"), p.squad_median("u_ozun")])
	check(not eq.can_wield("u_ozun", "wpn_faith_basic") and not p.promotion_options("u_ozun").any(func(o): return str(o.get("class_id")) in ["cls_templar", "cls_ferryman"]), "no holy magic")
	m.queue_free()
	await process_frame

	# no support talks yet: nothing earned, nothing listed
	check(sup.chains_for("u_ozun").is_empty(), "he has no support chains")
	sup.begin_map()
	for i in 5:
		sup.record_turn_end({"u_ozun": Vector2i(1, 1), "u_avatar": Vector2i(1, 2)}, "both")
	check(sup.snapshot_map_points().is_empty(), "standing beside someone earns nothing")
	var v: Node = load("res://scenes/support_viewer.tscn").instantiate()
	root.add_child(v)
	await process_frame
	check(not v.unit_ids.has("u_ozun") and v.unit_ids.size() == 18, "the support screen doesn't list him")
	v.queue_free()
	await process_frame

	# the Hierophant's road: he stays
	d.on_map_won("map_h31", true)
	check(not d.is_gone("u_ozun"), "he stays on the Hierophant's road")
	# the Enlightened One's: he goes, weapons and all, for good
	var sc: Node = root.get_node("Scenes")
	check(sc.pending("ch_e31", "post-battle") == ["sc_e31_vow", "sc_e31_ozun"], "the vow, then his leaving")
	var lines: Array = d.on_map_won("map_e31", true)
	check(d.is_gone("u_ozun") and lines.is_empty(), "he goes, and the win screen leaves it to the scene: %s" % [lines])
	check(sc.pending("ch_e31", "post-battle") == ["sc_e31_vow", "sc_e31_ozun"], "both scenes still play once he is off the roster")
	var said: Array = sc.script("sc_e31_ozun").filter(func(l): return l["speaker_id"] == "u_ozun").map(func(l): return l["text"])
	check(said == ["I have failed, I must go."], "his line is Nick's, word for word: %s" % [said])
	for l in sc.script("sc_e31_vow"):
		check(l["speaker_id"] == "" and l["name"] == "" or l["speaker_id"] != "" and l["text"].begins_with("TK: "), "nothing in the vow is spoken yet but TK: %s" % l["text"])
	check(not gs.inventories.has("u_ozun"), "he takes his weapons")
	for r in root.get_node("Canon").get_table("maps"):
		check(not d.lieutenants_for(r["map_id"]).any(func(l): return l["unit_id"] == "u_ozun"), "nobody meets him as an enemy on %s" % r["map_id"])
	# if he fell, or never came, the vow plays without him
	gs.reset()
	check(sc.pending("ch_e31", "post-battle") == ["sc_e31_vow"], "without him, only the vow")
	print("%d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
