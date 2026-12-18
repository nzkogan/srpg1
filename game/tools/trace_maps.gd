extends SceneTree
## Plays every battle map with the auto-player on fixed seeds and writes a turn-by-turn trace of what happened (unit
## and enemy positions and HP, the message and status lines, the end state). Two runs on the same code give the same
## trace, so a refactor that changes no rules leaves the trace unchanged:
##   godot --headless --path game --script res://tools/trace_maps.gd -- --out=/tmp/trace [--seeds=3] [map_d01 ...]
## Writes <out>/<map_id>.txt per map and <out>/summary.txt (one line per map and seed).

const Autoplay := preload("res://tools/autoplay.gd")

class Tracer extends "res://tools/autoplay.gd":
	## Lookup tables loaded from canon (constant through a map) and drawing-only state.
	const SKIP := ["rules", "view", "weapons_by_id", "terrain_by_symbol", "enemy_archetypes_by_id", "map_row",
		"tile_rects", "unit_tokens", "mine_markers", "image_figure", "info_text", "status_text"]
	var lines: PackedStringArray = []

	func snap(tag: String) -> void:
		lines.append("-- %s turn %d won=%s lost=%s" % [tag, m.turn, m.map_won, m.map_lost])
		var pids: Array = m.unit_positions.keys()
		pids.sort()
		for p in pids:
			lines.append("  u %s %s hp=%s" % [p, m.unit_positions[p], m.unit_hp.get(p, "?")])
		for e in m.enemies:
			lines.append("  e %s %s hp=%s def=%s" % [e.inst_id, e.pos, e.hp, e.defeated])
		lines.append("  info: " + m.info_label.text.replace("\n", " | "))
		lines.append("  status: " + m.status_label.text.replace("\n", " | "))

	## Every script variable of the map (and of any rules or view object it holds), with nodes and other objects left
	## out, so state that moves between scripts during a refactor still lines up by name.
	static func state_dump(map: Node) -> PackedStringArray:
		var vars := {}
		var objs: Array = [map]
		for extra in ["rules", "view"]:
			var o = map.get(extra)
			if o is Object:
				objs.append(o)
		for o in objs:
			for prop in o.get_property_list():
				if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
					var v = o.get(prop["name"])
					if v is Object or prop["name"] in SKIP:
						continue
					vars[prop["name"]] = clean(v)
		var names: Array = vars.keys()
		names.sort()
		var out: PackedStringArray = []
		for n in names:
			out.append("  var %s = %s" % [n, var_to_str(vars[n]).replace("\n", " ")])
		return out

	static func clean(v):
		if v is Dictionary:
			var d := {}
			for k in v:
				if not (v[k] is Object) and not (k is String and k == "token"):
					d[k] = clean(v[k])
			return d
		if v is Array:
			return v.filter(func(x): return not (x is Object)).map(func(x): return clean(x))
		return v

	func run(map: Node, seed: int, max_turns: int) -> Dictionary:
		m = map
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		m.rng_override = rng
		if m.turn == 0:
			m._next_turn()
		snap("start")
		while not m.map_won and not m.map_lost and m.turn <= max_turns:
			_player_phase()
			snap("player")
			if m.map_won or m.map_lost:
				break
			m._next_turn()
			snap("enemy")
		for l in m.enemy_log:
			lines.append("  log: " + str(l))
		lines.append_array(state_dump(m))
		return {"won": m.map_won, "lost": m.map_lost, "turns": m.turn}

func _initialize() -> void:
	await process_frame
	var out := "/tmp/trace"
	var seeds := 3
	var max_turns := 40
	var maps: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--seeds="):
			seeds = int(a.trim_prefix("--seeds="))
		elif a.begins_with("--turns="):
			max_turns = int(a.trim_prefix("--turns="))
		else:
			maps.append(a)
	if maps.is_empty():
		for f in DirAccess.get_files_at("res://scenes"):
			if f.begins_with("map_") and f.ends_with(".tscn") and f != "map_gallery.tscn":
				maps.append(f.trim_suffix(".tscn"))
	maps.sort()
	DirAccess.make_dir_recursive_absolute(out)
	var summary: PackedStringArray = []
	for map_id in maps:
		var text: PackedStringArray = []
		for s in seeds:
			root.get_node("GameState").reset()
			var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
			root.add_child(m)
			await process_frame
			var t := Tracer.new()
			var r: Dictionary = t.run(m, s + 1, max_turns)
			text.append("==== %s seed %d" % [map_id, s + 1])
			text.append_array(t.lines)
			text.append("  state: " + JSON.stringify(root.get_node("GameState").to_dict()))
			summary.append("%s seed %d: won=%s lost=%s turns=%d" % [map_id, s + 1, r["won"], r["lost"], r["turns"]])
			m.queue_free()
			await process_frame
		var f := FileAccess.open("%s/%s.txt" % [out, map_id], FileAccess.WRITE)
		f.store_string("\n".join(text) + "\n")
		f.close()
	var sf := FileAccess.open(out + "/summary.txt", FileAccess.WRITE)
	sf.store_string("\n".join(summary) + "\n")
	sf.close()
	print("traced %d maps x %d seeds into %s" % [maps.size(), seeds, out])
	quit()
