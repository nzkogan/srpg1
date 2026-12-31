extends SceneTree
## Units block the other side; Pass ignores that; zone of control stops people beside heavy armor (Nick, 2026-12-31;
## docs/design/BLOCKING_DESIGN.md).
## Run from the repo root:
##   godot --headless --path game --script res://tests/test_blocking.gd
## Exits 0 if every check passes, 1 otherwise.

const PASS := ["Ash Ascetic", "Assassin", "Cestus", "Grappler", "Jaguar knight", "Monk", "Thief", "Toa", "Trickster"]
const ZONE := ["Baron", "General", "Great shield", "Housecarl", "Immortal", "Pavisier", "Sentinel", "War monk"]

var _failures: int = 0
var _checks: int = 0

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _classes_with(skill: String) -> Array:
	var out: Array = root.get_node("Canon").get_table("classes").filter(func(c): return c.get("movement_skill") == skill).map(func(c): return c["name"])
	out.sort()
	return out

func _initialize() -> void:
	await process_frame
	check(_classes_with("pass") == PASS, "the classes with Pass: %s" % [_classes_with("pass")])
	check(_classes_with("zone") == ZONE, "the classes with zone of control: %s" % [_classes_with("zone")])

	root.get_node("GameState").reset()
	var m: Node = load("res://scenes/map_d01.tscn").instantiate()
	root.add_child(m)
	await process_frame
	# a corridor of plain ground, five wide and one tall, with everyone else out of the way
	m.grid.assign([".....", "#####"])
	var ground: Dictionary = {}
	for key in ["move_infantry", "move_armor", "move_riding", "move_flying"]:
		ground[key] = 1
	m.terrain_by_symbol = {".": ground, "#": {}}
	m.wet = false
	m.breached.clear()
	var unit: Dictionary = m.units[0]
	var pid := str(unit["punit_id"])
	m.unit_positions = {pid: Vector2i(0, 0)}
	m.moved_this_turn.clear()
	unit["move"] = 9
	unit["movement_skill"] = null
	var foe: Dictionary = m.enemies[0]
	for e in m.enemies:
		e.defeated = e != foe
	foe.erase("recruit")
	foe.kind = "mook"
	foe.archetype = foe.archetype.duplicate()
	foe.pos = Vector2i(3, 0)

	var at := func(x: int) -> Vector2i: return Vector2i(x, 0)
	# blocking
	var r: Dictionary = m.unit_reach(unit)
	check(r.has(at.call(2)) and not r.has(at.call(3)) and not r.has(at.call(4)), "an enemy blocks its tile and the way past: %s" % [r.keys()])
	var er: Dictionary = m.enemy_reach(foe, 9)
	check(er.has(at.call(1)) and not er.has(at.call(0)) and er.has(at.call(4)), "a player unit blocks the enemy: %s" % [er.keys()])
	foe["neutral"] = true
	check(m.unit_reach(unit).has(at.call(4)), "a bribed enemy blocks nobody")
	foe.erase("neutral")
	foe["recruit"] = "u_jost"
	check(not m.unit_reach(unit).has(at.call(4)), "someone waiting to be talked round still blocks")
	foe.erase("recruit")
	var friend: Dictionary = m.units[1]
	m.unit_positions[friend["punit_id"]] = at.call(1)
	check(m.unit_reach(unit).has(at.call(2)), "a unit walks through its own side")
	m.unit_positions.erase(friend["punit_id"])

	# Pass
	unit["movement_skill"] = "pass"
	check(m.has_pass(unit) and m.unit_reach(unit).has(at.call(4)), "Pass walks through an enemy")
	unit["movement_skill"] = null
	foe.archetype["movement_skill"] = "pass"
	m.unit_positions[pid] = at.call(1)
	check(m.enemy_reach(foe, 9).has(at.call(0)), "an enemy with Pass walks through a unit")
	m.unit_positions[pid] = at.call(0)

	# zone of control, on open ground two tall, the armor in the bottom row
	m.grid.assign([".....", "....."])
	foe.archetype["movement_skill"] = "zone"
	foe.pos = Vector2i(2, 1)
	r = m.unit_reach(unit)
	check(m.has_zone(foe.archetype) and r.has(at.call(2)) and not r.has(at.call(3)), "a walk stops on a tile beside enemy armor: %s" % [r.keys()])
	check(r.has(Vector2i(1, 1)) and not r.has(Vector2i(2, 1)), "...on every side of it, and its own tile is blocked")
	unit["movement_skill"] = "pass"
	check(m.unit_reach(unit).has(at.call(4)), "Pass ignores the zone")
	unit["movement_skill"] = null
	m.unit_positions[pid] = at.call(2)
	r = m.unit_reach(unit)
	check(r.has(at.call(4)) and r.has(at.call(0)), "a unit that starts beside the armor walks away freely")
	unit["movement_skill"] = "zone"
	foe.archetype["movement_skill"] = null
	m.unit_positions[pid] = at.call(2)
	foe.pos = at.call(0)
	er = m.enemy_reach(foe, 9)
	check(er.has(at.call(1)) and er.has(Vector2i(2, 1)) and not er.has(Vector2i(3, 1)), "the company's armor stops the enemy too: %s" % [er.keys()])
	er = m.enemy_reach(foe, 9, {pid: at.call(4)})
	check(er.has(Vector2i(3, 1)) and m.unit_positions[pid] == at.call(2), "asking about another tile answers for it and moves nobody")

	# the zone ends the walk, not the turn (Nick, 2026-12-31): whoever is stopped can still attack, on either side
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	m.rng_override = rng
	unit["movement_skill"] = null
	foe.archetype["movement_skill"] = "zone"
	foe.archetype["weapon_art"] = "sword"
	foe.archetype["weapon_id"] = null
	foe.hp = 500
	foe.max_hp = 500
	foe.pos = Vector2i(3, 1)
	m.unit_hp[pid] = 500
	m.unit_positions[pid] = at.call(0)
	m.attacked_this_turn.clear()
	m._select_unit(0)
	m._try_move_to(Vector2i(2, 1))
	check(m.unit_positions[pid] == Vector2i(2, 1) and not m.attacked_this_turn.has(pid), "a unit stopped by the zone still has its action")
	m._attack_enemy()
	check(m.attacked_this_turn.has(pid) and m.info_text.contains(str(unit["name"])), "...and attacks from there: %s" % m.info_text)
	unit["movement_skill"] = "zone"
	foe.archetype["movement_skill"] = null
	m.unit_positions[pid] = Vector2i(3, 1)
	foe.pos = at.call(0)
	m._enemy_phase()
	check(m._distance(foe.pos, Vector2i(3, 1)) == 1 and m._phase_targets.has(pid), "an enemy stopped by the company's armor still strikes: at %s" % foe.pos)

	# the range shown follows the board: a foe that falls opens the way at once
	unit["movement_skill"] = null
	m.moved_this_turn.clear()
	m.grid.assign([".....", "#####"])
	m.unit_positions[pid] = at.call(0)
	foe.pos = at.call(1)
	m._select_unit(0)
	check(m.current_reachable.size() == 1, "shut in by an enemy: nowhere to go")
	foe.defeated = true
	m._update_forecast()
	check(m.current_reachable.has(at.call(4)), "the enemy falls and the way is open")
	m.queue_free()
	await process_frame

	# the skill comes with the class a unit holds now
	var GS: Node = root.get_node("GameState")
	GS.reset()
	root.get_node("Progression").class_row("u_kest")
	m = load("res://scenes/map_d01.tscn").instantiate()
	root.add_child(m)
	await process_frame
	check(m._roster_row("u_kest").get("movement_skill") == null, "a Footpad has neither")
	GS.progression["u_kest"]["class_id"] = "cls_thief"
	check(m.has_pass(m._roster_row("u_kest")), "a Thief has Pass")
	GS.progression["u_kest"]["class_id"] = "cls_general"
	check(m.has_zone(m._roster_row("u_kest")), "a General has zone of control")
	m.queue_free()
	await process_frame
	# heavy armor on every map of the second half (chapter 19 on), there from the start (Nick, 2026-12-31)
	GS.reset()
	var seen := 0
	for ch in root.get_node("Canon").get_table("chapters"):
		if ch["map_id"] == null or int(ch["number"]) < 19 or ch["act"] not in ["2", "3"]:
			continue
		seen += 1
		m = load("res://scenes/%s.tscn" % ch["map_id"]).instantiate()
		root.add_child(m)
		await process_frame
		var tiles := {}
		for e in m.enemies:
			tiles[e.pos] = int(tiles.get(e.pos, 0)) + 1
		for p in m.unit_positions:
			tiles[m.unit_positions[p]] = 9
		var heavy: Array = m.enemies.filter(func(e): return m.has_zone(e.archetype))
		check(not heavy.is_empty() and heavy.all(func(e): return tiles[e.pos] == 1 and m._terrain_cost(e.pos, "armor") < m.IMPASSABLE),
			"%s starts with heavy armor on ground of its own" % ch["map_id"])
		check(m.dens.all(func(d): return not m.has_zone(m.enemy_archetypes_by_id[d.spawn_row["enemy_id"]])), "%s sends no armor in waves" % ch["map_id"])
		var says: String = "Take %s" % m._prize() if m.map_row["objective_verb"] == "retrieve" else m._goal_text()
		check(says != "" and m.status_text.contains(says), "%s says how it is won (%s)" % [ch["map_id"], says])
		# nobody can take the goal on turn 1 without a fight: it is held, or too far
		if m.seize_pos != Vector2i(-1, -1):
			var held: bool = m.enemies.any(func(e): return e.pos == m.seize_pos)
			check(held or m.units.all(func(u): return not m.unit_reach(u).has(m.seize_pos)), "%s: the goal is out of reach on turn 1" % ch["map_id"])
		m.queue_free()
		await process_frame
	check(seen == 17, "17 maps in the second half (%d)" % seen)     # chapters 32 to 35 included

	# the rapier: a sword anyone who uses swords can carry, for armor and nothing else
	var Combat = load("res://scripts/combat.gd")
	var C: Node = root.get_node("Canon")
	var rapier: Dictionary = C.find_by("weapons", "weapon_id", "wpn_rapier")
	var steel: Dictionary = C.find_by("weapons", "weapon_id", "wpn_sword_mid")
	var armor: Dictionary = C.find_by("enemy_archetypes", "enemy_id", "ea_general")
	var captain: Dictionary = C.find_by("enemy_archetypes", "enemy_id", "ea_war_captain")
	var rider: Dictionary = captain.merged({"movement_type": "riding"}, true)
	var me := {"str": 13, "weapon_art": "sword"}
	check(Combat.can_wield(["sword"], rapier) and rapier.get("req_arts") == null, "any sword user can wield it")
	check(Combat.damage(me, armor, rapier, false) > 2 * Combat.damage(me, armor, steel, false), "against armor it does over twice a Steel Sword's damage (%d, %d)" % [Combat.damage(me, armor, rapier, false), Combat.damage(me, armor, steel, false)])
	check(Combat.damage(me, captain, rapier, false) < Combat.damage(me, captain, steel, false), "against anyone else it does less")
	check(Combat.damage(me, rider, rapier, false) == Combat.damage(me, captain, rapier, false), "and riders are nobody special to it")
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
