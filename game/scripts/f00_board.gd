extends RefCounted
## Pure tactical state, terrain elevation mapping, Dijkstra movement/pathing,
## Lv45 combat & locked legendary gear, 15 wounded garrison enemies + Cleric boss,
## and F0 rout/shatter/seize rules driven by Canon JSON + map_f00.txt.

const MAP_PATH := "res://data/maps/map_f00.txt"
const IMPASSABLE := 90
const WET := true

const STATUE_POS := Vector2i(9, 1)
const SEIZE_POS := Vector2i(9, 2)

# Elevations matching blender/build_f00_blockout.py (1 unit = 1 tile)
const Z_COURT := 0.15
const Z_WATER := -0.08
const Z_SPAN := 0.24
const Z_WALL_TOP := 1.65

const Z_TIER1_GARDEN := 0.38
const Z_WALL1_TOP := 1.42
const Z_TIER2_WALK := 1.05
const Z_TIER2_GARDEN := 1.14
const Z_WALL2_TOP := 2.22
const Z_TIER3_WALK := 1.82
const Z_TIER3_GARDEN := 1.90
const Z_WALL3_TOP := 3.00
const Z_TEMPLE_FLOOR := 2.58
const Z_TEMPLE_BACK_TOP := 5.20

var grid: Array[String] = []
var width := 0
var height := 0

var terrain_by_symbol: Dictionary = {}
var units: Array = [] # prologue_roster rows
var unit_positions: Dictionary = {} # punit_id -> Vector2i
var unit_hp: Dictionary = {} # punit_id -> int
var acted_this_turn: Dictionary = {} # punit_id -> true

var enemies: Array = [] # prologue_enemies rows
var enemy_positions: Dictionary = {} # enemy_id -> Vector2i
var enemy_hp: Dictionary = {} # enemy_id -> int
var enemy_alive: Dictionary = {} # enemy_id -> bool

var turn := 0
var wall_destroyed := false
var statue_hp := 340
var statue_max_hp := 340
var statue_destroyed := false
var seized := false

func load_data() -> bool:
	grid = _load_grid(MAP_PATH)
	if grid.is_empty():
		return false
	height = grid.size()
	width = grid[0].length()

	terrain_by_symbol.clear()
	for row in Canon.get_table("terrain_costs"):
		terrain_by_symbol[row["symbol"]] = row

	# prologue_roster also holds the F1/F2 flashback rosters; the diorama is F0 only.
	units = Canon.get_table("prologue_roster").filter(
		func(r): return r.get("flashback_id", "fb_f0") == "fb_f0").duplicate(true)
	unit_positions.clear()
	unit_hp.clear()
	for u in units:
		var pid: String = u.get("punit_id", "")
		var pos := Vector2i(int(u.get("deploy_col", -1)), int(u.get("deploy_row", -1)))
		if pid != "" and pos.x >= 0 and pos.y >= 0:
			unit_positions[pid] = pos
			unit_hp[pid] = int(u.get("hp", 40))

	enemies = Canon.get_table("prologue_enemies").duplicate(true)
	enemy_positions.clear()
	enemy_hp.clear()
	enemy_alive.clear()
	for e in enemies:
		var eid: String = e.get("enemy_id", "")
		var pos := Vector2i(int(e.get("col", -1)), int(e.get("row", -1)))
		if eid != "" and pos.x >= 0 and pos.y >= 0:
			enemy_positions[eid] = pos
			enemy_hp[eid] = int(e.get("hp", 15))
			enemy_alive[eid] = true

	for row in Canon.get_table("prologue_structures"):
		if row.get("structure_id") == "str_statue":
			statue_max_hp = int(row.get("hp", 340))
			statue_hp = statue_max_hp

	return true

func _load_grid(path: String) -> Array[String]:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("F00Board: failed to open %s" % path)
		return []
	var rows: Array[String] = []
	while not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("#") or line.strip_edges().is_empty():
			continue
		rows.append(line)
	return rows

func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height

func raw_symbol(pos: Vector2i) -> String:
	return grid[pos.y][pos.x]

func effective_symbol(pos: Vector2i) -> String:
	var sym := grid[pos.y][pos.x]
	if sym == "W" and wall_destroyed:
		return "."
	if sym == "S" and statue_destroyed:
		return "."
	return sym

func terrain_name(pos: Vector2i) -> String:
	var sym := effective_symbol(pos)
	var row: Dictionary = terrain_by_symbol.get(sym, {})
	return String(row.get("name", sym))

func terrain_cost(pos: Vector2i, movement_type: String) -> int:
	var sym := effective_symbol(pos)
	var terrain: Variant = terrain_by_symbol.get(sym)
	if terrain == null:
		return IMPASSABLE
	var base_key := "move_%s" % movement_type
	var cost := int(terrain.get(base_key, IMPASSABLE))
	if WET:
		var wet_key := "move_%s_wet" % movement_type
		var wet_cost = terrain.get(wet_key)
		if wet_cost != null:
			cost = int(wet_cost)
	return cost

func get_tile_surface_y(col: int, row: int) -> float:
	var sym := grid[row][col]
	if sym == "." or (sym == "W" and wall_destroyed):
		return Z_COURT
	if sym == "W":
		return Z_WALL_TOP
	if sym == "c":
		return Z_WATER
	if sym == "a":
		return Z_SPAN
	if sym == "g":
		if row == 11:
			return Z_TIER1_GARDEN
		if row == 8:
			return Z_TIER2_GARDEN
		if row == 5:
			return Z_TIER3_GARDEN
	if sym == "t":
		if row == 10:
			return 0.5 * (Z_TIER1_GARDEN + Z_TIER2_WALK)
		if row == 9:
			return Z_TIER2_WALK
		if row == 7:
			return 0.5 * (Z_TIER2_GARDEN + Z_TIER3_WALK)
		if row == 6:
			return Z_TIER3_WALK
		if row == 4:
			return 0.5 * (Z_TIER3_GARDEN + Z_TEMPLE_FLOOR)
	if sym == "x":
		if row == 10:
			return Z_WALL1_TOP
		if row == 7:
			return Z_WALL2_TOP
		if row == 4:
			return Z_WALL3_TOP
		if row == 0:
			return Z_TEMPLE_BACK_TOP
	if sym == "S":
		return Z_TEMPLE_FLOOR + (0.0 if statue_destroyed else 0.47)
	if sym in ["T", "*"]:
		return Z_TEMPLE_FLOOR + (0.05 if sym == "*" else 0.0)
	return Z_COURT

func get_tile_pitch_rad(col: int, row: int) -> float:
	if grid[row][col] != "t":
		return 0.0
	if row == 10:
		return atan2(Z_TIER2_WALK - Z_TIER1_GARDEN, 1.0)
	if row == 7:
		return atan2(Z_TIER3_WALK - Z_TIER2_GARDEN, 1.0)
	if row == 4:
		return atan2(Z_TEMPLE_FLOOR - Z_TIER3_GARDEN, 1.0)
	return 0.0

func tile_world_center(pos: Vector2i, y_offset: float = 0.0) -> Vector3:
	return Vector3(pos.x + 0.5, get_tile_surface_y(pos.x, pos.y) + y_offset, pos.y + 0.5)

func unit_at(pos: Vector2i) -> Dictionary:
	for u in units:
		var pid: String = u.get("punit_id", "")
		if unit_positions.get(pid, Vector2i(-99, -99)) == pos:
			return u
	return {}

func enemy_at(pos: Vector2i) -> Dictionary:
	for e in enemies:
		var eid: String = e.get("enemy_id", "")
		if not enemy_alive.get(eid, false):
			continue
		if enemy_positions.get(eid, Vector2i(-99, -99)) == pos:
			return e
	return {}

func living_enemy_count() -> int:
	var c := 0
	for eid in enemy_alive:
		if enemy_alive[eid]:
			c += 1
	return c

func is_routed() -> bool:
	return living_enemy_count() == 0

func is_occupied_by_other(pos: Vector2i, moving_pid: String) -> bool:
	var ally := unit_at(pos)
	if not ally.is_empty() and ally.get("punit_id", "") != moving_pid:
		return true
	return not enemy_at(pos).is_empty()

func is_adjacent_to_statue(pos: Vector2i) -> bool:
	return abs(pos.x - STATUE_POS.x) + abs(pos.y - STATUE_POS.y) == 1

func manhattan(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

func is_magic_weapon(wtype: String) -> bool:
	return wtype in ["reason", "faith"]

func can_unit_attack_enemy(unit: Dictionary, enemy: Dictionary, from_pos: Vector2i) -> bool:
	var eid: String = enemy.get("enemy_id", "")
	if not enemy_alive.get(eid, false):
		return false
	var wtype: String = unit.get("weapon_type", "none")
	if wtype == "none":
		return false
	var min_r := int(unit.get("weapon_min_range", 1))
	var max_r := int(unit.get("weapon_max_range", 1))
	var e_pos: Vector2i = enemy_positions.get(eid, Vector2i(-99, -99))
	var dist := manhattan(from_pos, e_pos)
	return dist >= min_r and dist <= max_r

func forecast_combat(unit: Dictionary, enemy: Dictionary, from_pos: Vector2i) -> Dictionary:
	var wtype: String = unit.get("weapon_type", "none")
	var magic := is_magic_weapon(wtype)
	var u_atk := (int(unit.get("mag", 10)) if magic else int(unit.get("str", 10))) + int(unit.get("weapon_mt", 10))
	var e_def := int(enemy.get("res", 5)) if magic else int(enemy.get("def", 5))
	var u_dmg: int = max(1, u_atk - e_def)
	var u_hits := 2 if (int(unit.get("spd", 20)) - int(enemy.get("spd", 6)) >= 4) else 1

	var e_cur_hp := int(enemy_hp.get(enemy.get("enemy_id", ""), 0))
	var kills_in_1 := u_dmg >= e_cur_hp
	var kills := (u_dmg * u_hits) >= e_cur_hp

	var eid: String = enemy.get("enemy_id", "")
	var e_pos: Vector2i = enemy_positions.get(eid, Vector2i(-99, -99))
	var dist := manhattan(from_pos, e_pos)
	var can_counter := (not kills_in_1) and dist >= int(enemy.get("min_range", 1)) and dist <= int(enemy.get("max_range", 1))
	var e_dmg := 0
	if can_counter:
		var e_magic := is_magic_weapon(String(enemy.get("weapon_type", "lance")))
		var u_def := int(unit.get("res", 15)) if e_magic else int(unit.get("def", 15))
		e_dmg = max(0, int(enemy.get("atk", 10)) - u_def)

	return {
		"u_dmg": u_dmg,
		"u_hits": u_hits,
		"u_hit_pct": min(100, int(unit.get("weapon_hit", 95))),
		"e_dmg": e_dmg,
		"can_counter": can_counter,
		"kills": kills,
		"kills_in_1": kills_in_1,
	}

func can_unit_attack_statue(unit: Dictionary) -> Dictionary:
	var pid: String = unit.get("punit_id", "")
	if statue_destroyed:
		return {"ok": false, "reason": "The patron's image is already rubble."}
	var dmg := int(unit.get("dmg_vs_statue", 0))
	if dmg <= 0:
		return {"ok": false, "reason": "%s cannot attack (%s)." % [unit.get("name"), unit.get("what_they_do")]}
	if acted_this_turn.has(pid):
		return {"ok": false, "reason": "%s has already acted this turn." % unit.get("name")}
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if not is_adjacent_to_statue(pos):
		return {"ok": false, "reason": "Move %s orthogonally adjacent to the statue at (9,1) to strike." % unit.get("name")}
	return {"ok": true, "dmg": dmg}

func can_seize(unit: Dictionary) -> bool:
	if seized or not statue_destroyed or not is_routed():
		return false
	if unit.get("punit_id", "") != "pu_sargath":
		return false
	return unit_positions.get("pu_sargath", Vector2i(-1, -1)) == SEIZE_POS

## Returns { "costs": Dictionary[Vector2i, int], "parents": Dictionary[Vector2i, Vector2i], "stoppable": Dictionary[Vector2i, bool] }
func compute_reachability(unit: Dictionary) -> Dictionary:
	var pid: String = unit.get("punit_id", "")
	var start: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if not in_bounds(start):
		return {"costs": {}, "parents": {}, "stoppable": {}}

	var move_budget := int(unit.get("move", 0))
	var movement_type: String = unit.get("movement_type", "infantry")

	var cost_so_far := {start: 0}
	var parents := {}
	var stoppable := {start: true}
	var frontier: Array[Vector2i] = [start]

	while not frontier.is_empty():
		var min_idx := 0
		for i in range(1, frontier.size()):
			if cost_so_far[frontier[i]] < cost_so_far[frontier[min_idx]]:
				min_idx = i
		var current: Vector2i = frontier[min_idx]
		frontier.remove_at(min_idx)
		var current_cost: int = cost_so_far[current]

		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := current + d
			if not in_bounds(n):
				continue
			# Living enemies block movement through their tile (chokepoints hold!)
			if not enemy_at(n).is_empty():
				continue
			var step_cost := terrain_cost(n, movement_type)
			if step_cost >= IMPASSABLE:
				continue
			var new_cost := current_cost + step_cost
			if new_cost > move_budget:
				continue
			if not cost_so_far.has(n) or new_cost < cost_so_far[n]:
				cost_so_far[n] = new_cost
				parents[n] = current
				stoppable[n] = not is_occupied_by_other(n, pid)
				frontier.append(n)

	return {"costs": cost_so_far, "parents": parents, "stoppable": stoppable}

func reconstruct_path(parents: Dictionary, start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var cur := goal
	while cur != start and parents.has(cur):
		path.append(cur)
		cur = parents[cur]
	if cur == start:
		path.append(start)
		path.reverse()
	return path
