extends SceneTree
## Headless checks for the template maps, the painter and the map gallery: every template loads with its palette and
## is painted, the plain tile colours stay underneath for tools, a breach repaints, and a gallery try-out holds the
## campaign aside and gives it back untouched (no autosave meanwhile, no suspending a template).
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_map_templates.gd
## Exits 0 if every check passes, 1 otherwise.

var _failures: int = 0
var _checks: int = 0
var _gs: Node
var _save: Node

const TEMPLATES := ["map_t_castle", "map_t_cave", "map_t_forest", "map_t_gorge", "map_t_kasbah", "map_t_medina", "map_t_port", "map_t_town"]

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	_gs = root.get_node("GameState")
	_save = root.get_node("SaveGame")
	await process_frame
	await _run()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _load_map(map_id: String) -> Node:
	var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
	m.enemy_phase_enabled = false
	root.add_child(m)
	await process_frame
	return m

func _run() -> void:
	_gs.reset()
	var Gallery = load("res://scripts/map_gallery.gd")
	var rows: Array = Gallery.template_rows()
	check(rows.map(func(r): return r["map_id"]) == TEMPLATES, "the gallery lists the eight templates: %s" % str(rows.map(func(r): return r["map_id"])))

	# ---- every template loads, painted in its palette, with the logical tiles kept underneath
	var seen := {}
	for r in rows:
		var m: Node = await _load_map(str(r["map_id"]))
		check(m.grid.size() == 14 and m.grid[0].length() == 20, "%s is 20x14" % r["map_id"])
		check(m.painter != null and m.painter.palette == str(r["palette"]), "%s is painted in its palette (%s)" % [r["map_id"], r["palette"]])
		seen[str(r["palette"])] = true
		check(m.units.size() > 0 and m.enemies.size() > 0, "%s deploys a party and enemies" % r["map_id"])
		var any_visible := false
		for pos in m.tile_rects:
			if m.tile_rects[pos].visible:
				any_visible = true
		check(not any_visible, "%s: the plain tile rects are hidden under the paint" % r["map_id"])
		for pos in m.tile_rects:
			var sym: String = m.grid[pos.y][pos.x]
			if m.tile_rects[pos].color == Color.MAGENTA:
				check(false, "%s: symbol '%s' has no LEGEND colour" % [r["map_id"], sym])
				break
		m.queue_free()
		await process_frame
	check(seen.has("balkan") and seen.has("maghreb") and seen.has("cave"), "all three palettes are in use: %s" % str(seen.keys()))

	# ---- a campaign map gets its palette from canon too
	var f00: Node = await _load_map("map_f00")
	check(f00.painter.palette == "maghreb", "the prologue (Ur-Nashet) is painted in the maghreb palette")
	f00.queue_free()
	await process_frame

	# ---- the gallery: preview, hold, release
	_gs.reset()
	_gs.gold = 1234
	var g: Control = load("res://scenes/map_gallery.tscn").instantiate()
	g.leave_on_launch = false
	root.add_child(g)
	await process_frame
	check(g.templates.size() == 8 and g._preview != null, "the gallery opens with a painted preview")
	g.select(5)
	check(g._preview != null and g._preview.palette == str(rows[5]["palette"]), "choosing another template repaints the preview")
	var path: String = g.launch()
	check(path == "res://scenes/%s.tscn" % rows[5]["map_id"], "Enter plays the highlighted template (%s)" % path)
	check(not _save.held.is_empty(), "the playthrough is held aside for the try-out")
	_gs.gold = 0
	_gs.won_maps["map_t_medina"] = true
	check(_save.autosave().get("ok", false) and not _save.held.is_empty(), "autosave leaves the real save alone during a try-out")
	check(_save.release(), "the overworld puts the playthrough back")
	check(_gs.gold == 1234 and not _gs.won_maps.has("map_t_medina"), "nothing from the try-out reaches the campaign")
	check(not _save.release(), "and only once")
	g.queue_free()
	await process_frame

	# ---- a template can't be suspended
	var t: Node = await _load_map("map_t_forest")
	t._next_turn()
	t.suspend(false)
	check(_gs.battle.is_empty(), "suspending a template map is refused")

	# ---- a breach repaints the ground (the painter reads the live tile)
	check(t.painter._sym(0, 0) == t._effective_symbol(Vector2i(0, 0)), "the painter reads the map's live tiles")
	t.queue_free()
	await process_frame
