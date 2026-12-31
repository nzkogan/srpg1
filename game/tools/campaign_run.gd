extends SceneTree
## Plays a whole campaign with one company that keeps its levels, gold and weapons from map to map, and prints the level it
## really has at each chapter. This is what sets maps.party_level: autoplay_run.gd plays one map, this one plays the road to it.
##   godot --headless --path game --script res://tools/campaign_run.gd -- [--route=diadem|assembly] [--end=war|sanctified|idol]
##     [--runs=5] [--no-paralogues] [--stop=d03] [--csv]
## The company certifies as soon as it can pay, takes a paragon class once a unit has the deed for it, and buys the best weapon
## the forges will make within the order limit. A lost map is tried again from the start (up to TRIES times), then counted as won
## so the road goes on. Nobody stays dead: a person would restart. Maps that need the shop are passed over, and so are chapters
## with no map. Every map is played with its own scene's roster.

const Autoplay := preload("res://tools/autoplay.gd")
const TRIES := 3
const PURCHASE := ["map_b15", "map_r16"]

const DIADEM := ["d01", "d02", "d03", "p_karkadann", "d05", "p_poemen", "p_simurgh", "d07", "p_pambo", "p_shadhavar", "d10", "p_buried_works", "x11",
	"p_anzu", "p_huma", "v21", "v22"]
const ASSEMBLY := ["a01", "a02", "a03", "p_karkadann", "p_poemen", "p_simurgh", "a07", "p_pambo", "p_shadhavar", "a09", "a10", "p_buried_works", "x11",
	"p_anzu", "p_huma", "m21", "m22"]
const SHARED := ["c21", "b15", "r16", "ct19", "tp19", "rf20", "k21", "k22"]
const ENDS := {"war": ["h31", "h33_mercy", "h34_war1", "h34_war2", "h34_war3"], "sanctified": ["e31", "e32", "e33", "e34", "e35", "e32_sanctified"], "idol": ["e31", "e32", "e33", "e34", "e35", "e32_perverse"]}

var P: Node
var E: Node
var G: Node
var F: Node

func _initialize() -> void:
	await process_frame
	P = root.get_node("Progression"); E = root.get_node("Equipment"); G = root.get_node("GameState"); F = root.get_node("Forge")
	var route := "diadem"
	var end := "war"
	var runs := 5
	var paralogues := true
	var csv := false
	var stop := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--route="): route = a.trim_prefix("--route=")
		elif a.begins_with("--end="): end = a.trim_prefix("--end=")
		elif a.begins_with("--runs="): runs = int(a.trim_prefix("--runs="))
		elif a == "--no-paralogues": paralogues = false
		elif a == "--csv": csv = true
		elif a.begins_with("--stop="): stop = a.trim_prefix("--stop=")
	var road: Array = (DIADEM if route == "diadem" else ASSEMBLY) + SHARED + ENDS[end]
	if not paralogues:
		road = road.filter(func(x): return not x.begins_with("p_"))
	if road.has(stop):
		road = road.slice(0, road.find(stop) + 1)
	var rows := {}
	for r in runs:
		G.reset()
		for short in road:
			var map_id := "map_%s" % short
			if PURCHASE.has(map_id):
				continue
			var row: Dictionary = await _chapter(map_id, r * 100)
			if not rows.has(map_id):
				rows[map_id] = []
			rows[map_id].append(row)
	var sep := "," if csv else " | "
	print(sep.join(["map", "level in", "low-high", "first try", "tries", "turns", "HP lost", "fallen", "certified", "paragon", "gold"]))
	for map_id in rows:
		var rs: Array = rows[map_id]
		var won: Array = rs.filter(func(x): return x["won"])
		print(sep.join([map_id, "%.1f" % _avg(rs, "level"), "%.0f-%.0f" % [_avg(rs, "low"), _avg(rs, "high")],
			"%d/%d" % [rs.filter(func(x): return x["first"]).size(), rs.size()], "%.1f" % _avg(rs, "tries"),
			"%.1f" % _avg(won, "turns") if not won.is_empty() else "-", "%.0f%%" % _avg(rs, "hp_lost"), "%.1f" % _avg(rs, "fallen"),
			"%.0f" % _avg(rs, "certified"), "%.0f" % _avg(rs, "paragon"), "%.0f" % _avg(rs, "gold")]))
	var ends: Array = _levels(G.progression.keys().filter(func(u): return not root.get_node("Defections").is_gone(u)))
	print("company after the last map (last run): median %d, all %s" % [ends[ends.size() / 2], str(ends)])
	quit()

func _avg(rs: Array, key: String) -> float:
	var t := 0.0
	for r in rs:
		t += float(r[key])
	return t / maxi(1, rs.size())

func _levels(ids: Array) -> Array:
	var out: Array = ids.map(func(u): return P.level(u))
	out.sort()
	return out

## One chapter: get ready, play it (again if lost), keep what was earned. The numbers are the first try's, except tries.
func _chapter(map_id: String, seed0: int) -> Dictionary:
	var before: Dictionary = {}
	var first := {}
	for t in TRIES:
		var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
		if t == 0:
			var here: Array = Array(m.deploy_unit_ids).filter(func(u): return not root.get_node("Defections").is_gone(u))
			for uid in here:
				P.ensure(uid)
			_quartermaster(here)
			before = G.to_dict()
		else:
			G.from_dict(before)
		var ids: Array = Array(m.deploy_unit_ids).filter(func(u): return not root.get_node("Defections").is_gone(u))
		var lv := _levels(ids)
		root.add_child(m)
		await process_frame
		var r: Dictionary = Autoplay.new().play(m, seed0 + t + 1, 40)
		m.queue_free()
		await process_frame
		if t == 0:
			first = {"level": lv[lv.size() / 2], "low": lv[0], "high": lv[-1], "first": r["won"], "won": r["won"], "turns": r["turns"],
				"hp_lost": r["hp_lost_pct"], "fallen": r["fallen"].size(), "gold": G.gold,
				"certified": ids.filter(func(u): return P.is_promoted(u)).size(), "paragon": ids.filter(func(u): return P.is_paragon(u)).size()}
		first["tries"] = t + 1
		if r["won"]:
			first["won"] = true
			break
	G.won_maps[map_id] = true
	G.epilogue = {}
	G.battle = {}
	return first

## Certify, promote and buy, for the people about to fight.
func _quartermaster(ids: Array) -> void:
	E.ensure_ready()
	for uid in ids:
		if not P.is_promoted(uid):
			for o in P.promotion_options(uid):
				if not o["locked"] and P.can_promote(uid, o["class_id"])["ok"]:
					P.promote(uid, o["class_id"])
					break
		if P.is_promoted(uid) and not P.is_paragon(uid):
			for o in P.paragon_options(uid):
				if not o["locked"] and P.can_paragon(uid, o["class_id"])["ok"]:
					P.take_paragon(uid, o["class_id"])
					break
	var orders: int = F.open_order_limit()
	var by_level := ids.duplicate()
	by_level.sort_custom(func(a, b): return P.level(a) > P.level(b))
	for uid in by_level:
		var art := str(P.class_row(uid).get("art_primary"))
		if not P.ARTS.has(art):
			continue
		var best := {}
		for i in E.inventory(uid).size():
			var e: Dictionary = E.inventory(uid)[i]
			if int(e["uses"]) >= 8 and (best.is_empty() or int(E.weapon_row(e["weapon_id"])["might"]) > int(E.weapon_row(best["weapon_id"])["might"])):
				best = e
		var tier := "none" if best.is_empty() else str(E.weapon_row(best["weapon_id"]).get("tier"))
		var want := ["high", "mid"] if tier in ["none", "worn", "basic"] else (["high"] if tier == "mid" else [])
		var got := false
		for w in want:
			var wid := "wpn_%s_%s" % [art, w]
			if orders > 0 and (w != "high" or F.requisition_tier() >= 3) and E.can_wield(uid, wid) and G.gold >= _cost(w):
				G.gold -= _cost(w)
				orders -= 1
				_hand(uid, wid)
				got = true
				break
		if not got and best.is_empty():
			G.gold = maxi(0, G.gold - _cost("basic"))     # never sent out empty-handed
			_hand(uid, "wpn_%s_basic" % art)
		elif not got:
			for i in E.inventory(uid).size():
				if E.inventory(uid)[i] == best:
					E.equip(uid, i)
					break

func _cost(tier: String) -> int:
	return int(P.param("standard_cost_%s" % tier))

func _hand(uid: String, weapon_id: String) -> void:
	var inv: Array = E.inventory(uid)
	while inv.size() >= 4:
		var worst := 0
		for i in inv.size():
			if int(inv[i]["uses"]) < int(inv[worst]["uses"]):
				worst = i
		inv.remove_at(worst)
	E.convoy_add(weapon_id)
	if E.take(uid, G.convoy.size() - 1):
		E.equip(uid, E.inventory(uid).size() - 1)
