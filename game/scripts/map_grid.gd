extends Node2D
## A battle: the rules and the turn. Loads a map_*.txt terrain grid, places a roster at deploy tiles, and plays it
## turn by turn -- movement range, combat through Combat.gd, the enemy phase, den reinforcements, hazards, the
## class actions (shove, talk, bribe, supply, skald, sapper, capture), objectives, rewards and mid-map saves. One
## script serves every battle map, configured per scene through the @export vars below.
##
## The drawing is map_view.gd, a child made in _ready (`view`). The rules tell the view what changed (a unit moved,
## an enemy fell, the ground changed) and write the message and status lines as text (`info_text`, `status_text`);
## they never make nodes or read pixels. A battle that never enters the tree has no view and still plays, which is
## how the headless tools and many tests drive it. Input stays here (it maps keys and clicked tiles onto rules
## calls); the view only says which tile is under the mouse and where the action menu goes.
##
## map_f00 keeps its own bespoke mechanics (wall/statue destruction, the Sargath-only seize) gated behind
## `_is_flashback()` / map_id checks -- they were never general systems. Objective handling branches on
## maps.objective_verb (seize, defend, survive, escape, escort, rout, retrieve, beat_bosses ...).
##
## Units block the other side's movement; Pass and zone of control bend that (see "blocking" below).
##
## Controls:
##   1-9, or a click on them = select a unit (shows their range from their current tile)
##   click a highlighted tile = move the selected unit there (once/turn)
##   click an enemy in range = show the forecast; click them again = attack
##   A   = selected unit attacks the statue, from a tile beside it (map_f00 only; so does a click on it)
##   F   = selected unit attacks the targeted enemy in weapon range (the
##         forecast panel shows damage / hit / crit / speed first; Tab or a
##         click on an enemy chooses the target)
##   C   = Capture (units with the Capture action): take the targeted enemy
##         alive once it is weakened -- it leaves the map, no kill, no drop
##   S   = Shove / Smite (Gunnar; Housecarls): then an arrow key (or a click) on
##         an adjacent unit pushes it straight back 1 tile (Smite: 2)
##   T   = Talk: then an arrow key (or a click) on an adjacent enemy tries to talk it
##         down (a chance; only some enemies listen) -- it leaves the map unharmed
##   W   = select the next cargo unit (maps with cargo: walk it to the E tile)
##   B   = Bribe (Hedron): then an arrow key (or a click) on an adjacent enemy
##         pays gold to turn it neutral for the rest of the map (one a map, no bosses)
##   P   = suspend: save the battle exactly as it stands and return to the overworld
##   F5  = quick save: the same save, but you stay and play on (the overworld offers it again)
##   N / Enter = advance to the next turn
##   Escape = return to the overworld
##   S (after a win that raised a support rank) = read the new scene(s)

## Which map this scene instance plays. Drives the terrain file, unit roster,
## encounter_spawns filter, and objective logic below.
@export var map_id: String = "map_f00"

## Non-prologue maps have no deploy_row/deploy_col baked into their unit
## data (prologue_roster is the only table with that), so units are spread
## programmatically along one row instead: deploy_row is that row, starting
## at deploy_col_start and stepping by deploy_col_step, clamped to the grid.
## Ignored for map_f00, which still deploys from prologue_roster's own columns.
@export var deploy_unit_ids: Array[String] = []
@export var deploy_row: int = -1
@export var deploy_col_start: int = 1
@export var deploy_col_step: int = 2

## map_a02's rainstorm; no per-map wet flag exists in terrain_costs, so this
## stays a per-scene override rather than a general data field, same
## reasoning as the original WET const.
@export var wet: bool = false

const IMPASSABLE := 90 # terrain_costs uses 99 as its impassable sentinel

## Only 4 tiles are orthogonally adjacent to any single tile, the statue's
## included -- prologue_tuning's own note: "only 4 orthogonal tiles touch
## the image, so 7 combatants cannot all swing in the same turn -- the
## warband has to ROTATE through it." A striker must stand on one of them (see
## _attack_statue); the cap keeps units from taking turns on the same tile.
const MAX_STATUE_ATTACKERS_PER_TURN := 4

## Non-prologue units have no per-unit move-tiles stat anywhere in canon.xlsx
## (only movement_type exists, via classes.movement) -- these reuse the same
## numbers prologue_roster's own units already established per movement
## type (Tasme=riding 9, Bel-Iddin=armor 4, the infantry majority 5-6).
##
## flying=7 has no such source -- prologue_roster's 8 units are all ground
## types, nothing flies in it. Calibrated 2026-09-25 by flood-filling
## reachable tiles under each type's own budget across 5 real built maps
## (open ground, terrace/lake, lava-road, rubble+statue, forest canopy):
## on open/mixed terrain flying reaches roughly 60-70% of riding's tile
## count, tracking budget-squared (7^2/9^2=60%) almost exactly -- internally
## consistent, not degenerate. On the cut map_a08 (forest canopy, ter_cloister
## blocks flying outright) flying's reach collapsed to near-zero, which is
## the location's own grounding working as intended ("fliers worthless,
## archers not"), not a bug. Left unchanged: flying's real value is
## exclusive access to flying-only terrain (channels, statue/colossus
## tops) and hazard/block immunity, not raw tile count, so a lower budget
## than riding's 9 isn't itself evidence of a problem -- there was nothing
## in this test that called for a different number.
const MOVEMENT_TYPE_DEFAULT_MOVE := {"infantry": 5, "armor": 4, "riding": 9, "flying": 7}

const MAX_ENEMY_LOG_SHOWN := 3
const MapViewScript := preload("res://scripts/map_view.gd")
## The drawing's constants, kept reachable here for tests and tools.
const CELL_SIZE := MapViewScript.CELL_SIZE
const LEGEND := MapViewScript.LEGEND
const NEUTRAL_TOKEN_COLOR := MapViewScript.NEUTRAL_TOKEN_COLOR
const FORM_ANGEL_COLOR := MapViewScript.FORM_ANGEL_COLOR
const ARROW_DIRS := {KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1), KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0)}

var grid: Array[String] = []
var terrain_by_symbol: Dictionary = {} # symbol -> terrain_costs row (Dictionary)
var units: Array = [] # roster rows, in deploy order
var unit_hp: Dictionary = {} # punit_id -> current hp (separate from each row's static hp)
var selected_unit_index := 0
var origin: Vector2i = Vector2i(-1, -1)
var current_reachable: Dictionary = {} # Vector2i -> cost, for the currently selected unit
var unit_positions: Dictionary = {} # punit_id -> Vector2i, current position (starts at deploy tile)
var seize_pos: Vector2i = Vector2i(-1, -1)
var defend_pos: Vector2i = Vector2i(-1, -1)
var escape_pos: Vector2i = Vector2i(-1, -1)
var escaped_count := 0
var retrieve_pos: Vector2i = Vector2i(-1, -1)   # a 'retrieve' map's prize (maps.retrieve_tile)
var retrieved := false                          # ...and whether someone has picked it up
var escaped_ids: Array[String] = []             # ...and who has got out since
var head_tiles: Array[Vector2i] = []            # where to stand to hear each giant head (maps.heads)
var heads_spoken: Array[Vector2i] = []          # ...those that have spoken, in order
var door_tiles: Array[Vector2i] = []            # the wall tiles that open once every head has (maps.door_tiles)

var weapons_by_id: Dictionary = {} # weapon_id -> weapons row
var enemy_archetypes_by_id: Dictionary = {} # enemy_id -> enemy_archetypes row
## Test seam: when set, _attack_enemy rolls with this RNG instead of a freshly
## randomized one, so tests can pin the outcome. Always null in play.
var rng_override: RandomNumberGenerator = null
var _targets: Array = []       # living enemies in the selected unit's weapon range, nearest first
## Deed telemetry for this map (see "Deeds" below): which units were hit, which
## struck, and each unit's run of enemy phases holding one tile alone.
var struck_units: Dictionary = {}   # pid -> true once an enemy strike has hit them
var fought_units: Dictionary = {}   # pid -> true once they have made a strike
var hold_streak: Dictionary = {}    # pid -> {"tile": Vector2i, "phases": int}
var _phase_targets: Dictionary = {} # pids an enemy attacked in the current enemy phase
var _target_idx := 0
var _shove_mode := false       # [S] pressed: the next arrow key / click picks who to push
var _bribe_mode := false       # [B] pressed: the next arrow key / click picks who to bribe
var bribed_count := 0          # enemies turned neutral on this map (Hedron's bribe)
var move_cost: Dictionary = {}       # pid -> movement spent this turn (the Karkadann's charge reads it)
var _clerk_lines: Array[String] = []   # F1: what the clerk has written down since the last turn began
var _clerk_counts: Dictionary = {}     # F1: who has brought down how many
var morphs: Dictionary = {}              # pid -> {"side": "angel"/"demon", "left": player turns the form still holds}
var morph_tried: Dictionary = {}         # pid -> true once they have gambled this battle
var charge_stuck: Dictionary = {}    # pid -> the turn on which a charging Karkadann rider cannot move
var horses_captured := 0             # Warhorses this map's captures have brought in (mount_capture_per_map)
var _heal_mode := false        # [H] pressed: the next arrow key / click picks the ally to heal
var _supply_mode := false      # [Q] pressed: the next arrow key / click picks the ally the quartermaster supplies
var provoked_by := ""          # a Martyr who used Provoke this turn: the coming enemy phase must go for them
var _active_provoker := ""     # (the same, while that enemy phase runs)
var miracle_used: Dictionary = {}   # Martyrs whose Miracle has been spent on this map
var _miracle_notes: Array[String] = []
var _skald_mode := ""          # "refresh" / "steal" after [R] / [X]: the next arrow key / click picks the neighbour
var _sapper_mode := ""         # "breach" / "mine" after [D] / [M]: the next arrow key / click picks the tile
var sapper_used := 0           # Sapper charges spent on this map (Breach and Mine share them)
var breached: Dictionary = {}  # Vector2i -> true: walls brought down (terrain 'v')
var mines: Dictionary = {}     # Vector2i -> {"by": unit id}: charges waiting for an enemy
## Test seam: false makes P write the suspend save without leaving for the overworld.
var suspend_leaves := true
var _talk_mode := false        # [T] pressed: the next arrow key / click picks who to talk to
var surveyor_pos: Vector2i = Vector2i(-1, -1)  # the crown's surveyor, at the camp (middle of the deploy row)
var _last_actor := ""                          # the unit whose action is being resolved (for objective credit)
var _material_notes: Array[String] = []
var _intro_lines: Array[String] = []   # what the pre-battle screen would say (defector lieutenants)
var delivered: Array[String] = []   # cargo ids that have reached the goal on this map
var map_lost := false          # every player unit gone: no win is possible
## Test seam: the support tests play whole maps by calling _next_turn() and
## need the player's units to survive; they switch the enemy phase off. Always
## true in play.
var enemy_phase_enabled := true
var enemy_log: Array[String] = []  # what the last enemy phase did, newest last
var enemies: Array = [] # {inst_id, kind, archetype, pos, hp, max_hp, defeated, token}
var dens: Array = [] # {spawn_row (Dictionary), waves_spawned: int}
var map_row: Dictionary = {} # this map_id's own row from the maps table

# --- turn / structure / win state -------------------------------------------
var turn := 0
var wall_destroyed := false
var statue_hp := 0
var statue_max_hp := 0
var statue_destroyed := false
var riposte_stance: Dictionary = {}     # punit_id -> true, in the Chi Riposte stance until the next player turn
var far_heals_used: Dictionary = {}     # punit_id -> far heals cast this battle (see far_heals_left)
var attacked_this_turn: Dictionary = {} # punit_id -> true, reset every turn
var moved_this_turn: Dictionary = {} # punit_id -> true, reset every turn
## Setter rather than a call at each of the four places a map can be won
## (seize, escape, survive, boss-defend): any false -> true transition banks
## this map's support points. See Supports.settle_map().
var map_won := false:
	set(value):
		var newly_won: bool = value and not map_won
		map_won = value
		if newly_won:
			_on_map_won()
var chapter_route := ""  # this map's chapter route ("diadem"/"assembly"/"both"); gates cross-route supports

## The drawing (map_view.gd): made in _ready, so null for a battle that never entered the tree. The rules tell it what
## changed and never read it back.
var view: Node2D = null
## The message line (what just happened) and the status line (turn, objective, controls). The rules write them; the
## view shows them.
var info_text := "":
	set(value):
		info_text = value
		if view != null:
			view.show_info(value)
var status_text := "":
	set(value):
		status_text = value
		if view != null:
			view.show_status(value)

# Read-only handles on the view's nodes, for tests and tools (the rules never use them).
var info_label: Label:
	get:
		return view.info_label if view != null else null
var status_label: Label:
	get:
		return view.status_label if view != null else null
var forecast_label: RichTextLabel:
	get:
		return view.forecast_label if view != null else null
var action_menu: PanelContainer:
	get:
		return view.action_menu if view != null else null
var image_figure: Node2D:
	get:
		return view.image_figure if view != null else null
var painter: Node2D:
	get:
		return view.painter if view != null else null
var highlight_layer: Node2D:
	get:
		return view.highlight_layer if view != null else null
var shadow_layer: Node2D:
	get:
		return view.shadow_layer if view != null else null
var tile_rects: Dictionary:
	get:
		return view.tile_rects if view != null else {}
var unit_tokens: Dictionary:
	get:
		return view.unit_tokens if view != null else {}
var mine_markers: Dictionary:
	get:
		return view.mine_markers if view != null else {}

func _ready() -> void:
	grid = _load_grid("res://data/maps/%s.txt" % map_id)
	if grid.is_empty():
		return
	_index_terrain_costs()
	_index_weapons()
	_index_enemy_archetypes()
	_index_map_row()
	var chapter = Canon.find_by("chapters", "chapter_id", _chapter_id())
	chapter_route = chapter["route"] if chapter != null else ""
	Supports.begin_map()
	var snap := _take_suspension()
	if snap.is_empty():
		Epilogue.begin_map()      # a fresh attempt: falls from an abandoned one do not count
	units = _build_units()
	if map_id == "map_f00":
		_index_structures()
	_find_seize_tile()
	_find_defend_tile()
	_find_escape_tile()
	_find_retrieve_tile()
	head_tiles = _tile_list("heads")
	door_tiles = _tile_list("door_tiles")

	view = MapViewScript.new()
	view.setup(self)
	add_child(view)
	view.build_ground()

	for unit in units:
		var pos := Vector2i(int(unit.get("deploy_col", -1)), int(unit.get("deploy_row", -1)))
		if pos.x >= 0 and pos.y >= 0:
			unit_positions[unit.get("punit_id")] = pos
			unit_hp[unit.get("punit_id")] = int(unit.get("hp", 0))
	if not snap.is_empty():
		_restore_units(snap)
	view.draw_unit_tokens()
	_place_surveyor()
	for tile in _open_visits():
		view.add_visit(tile)
	if retrieve_pos != Vector2i(-1, -1) and not bool(snap.get("retrieved", false)):
		view.add_visit(retrieve_pos)
	view.build_shrine()
	if snap.is_empty():
		_spawn_encounter()
	else:
		_restore_enemies(snap)
	if snap.is_empty():
		_add_day_briefing()

	view.build_hud()

	if not snap.is_empty():
		_restore_progress(snap)
	_update_status_label()
	_draw_shadow()
	if not units.is_empty():
		_select_unit(_first_present_unit(int(snap.get("selected", 0))) if not snap.is_empty() else 0)
	else:
		_update_info_label()
	if not snap.is_empty():
		info_text = "Resumed at turn %d.\n%s" % [turn, info_text]
	elif not _intro_lines.is_empty():
		info_text = "%s\n%s" % ["\n".join(_intro_lines), info_text]

## The calendar's line for the pre-battle briefing: whose day it is, and any Named the day favours.
func _add_day_briefing() -> void:
	var line := Almanac.briefing(_day_chapter())
	if line == "":
		return
	for inst in enemies:
		var nid = inst.archetype.get("named_id")
		if nid != null and Almanac.named_bonus(str(nid), _day_chapter()) > 0:
			line += " It is the %s's day too." % str(inst.archetype.get("name", "creature")).trim_prefix("The ").trim_prefix("the ")
	_intro_lines.append(line)

## Where Escape leads after the battle: the overworld, by way of the chapter's post-battle scenes on a win
## (a memory's too: the prologue ends with the name being written).
func _way_out() -> String:
	if map_won:
		var after := Scenes.pending(_chapter_id(), "post-battle")
		if not after.is_empty():
			return Scenes.stage(after, Scenes.OVERWORLD)
	return Scenes.OVERWORLD

var _flash := -1     # 1 if this map is a flashback (the prologue, F1, F2), 0 if not; cached

## Flashbacks break the map laws (see the Flashback autoload): no permadeath, forge, income, deputy ledger,
## suspending or Named; one weapon each; a roster of their own.
func _is_flashback() -> bool:
	if _flash < 0:
		_flash = 1 if Flashback.is_flashback(map_id) else 0
	return _flash == 1

## The chapter this map belongs to ("" for a template map, which belongs to none).
func _chapter_id() -> String:
	var c = map_row.get("chapter_id")
	return "" if c == null else str(c)

func _index_map_row() -> void:
	for row in Canon.get_table("maps"):
		if row["map_id"] == map_id:
			map_row = row
			return

## map_f00 uses prologue_roster directly (deploy_row/deploy_col already on
## each row). Other maps build a synthetic roster by joining unit_base_stats
## (current stats) with units (name/base_class_id) and classes
## (movement_type/weapon_art), then spread deploy positions programmatically
## along deploy_row -- there's no per-unit deploy tile data for the 18 main
## roster the way there is for the 8 prologue units.
func _build_units() -> Array:
	if _is_flashback():
		var memory: Array = Flashback.roster(map_id).duplicate()      # the memory's own people
		memory.append_array(_cargo_rows())
		return memory

	var result: Array = []
	var roster_ids: Array[String] = []
	for uid in deploy_unit_ids:
		if not Defections.is_gone(uid) and not Mounts.is_resting(uid):        # a defector has left the company; a vigil keeper sits this one out
			roster_ids.append(uid)
	for i in roster_ids.size():
		var base := _roster_row(roster_ids[i])
		if base.is_empty():
			continue
		var col: int = deploy_col_start + i * deploy_col_step
		col = clampi(col, 0, grid[0].length() - 1)
		base["deploy_row"] = deploy_row
		base["deploy_col"] = col
		result.append(base)
	result.append_array(_guest_rows(roster_ids.size()))
	result.append_array(_cargo_rows())
	_apply_start_tiles(result)
	return result

## One company member as a battle row, at their current level, class, mount and weapon ({} if canon has no such unit).
func _roster_row(unit_id: String) -> Dictionary:
	var base: Dictionary = {}
	for row in Canon.get_table("unit_base_stats"):
		if row["unit_id"] == unit_id:
			base = row.duplicate()
			break
	if base.is_empty():
		return {}
	var uinfo: Dictionary = _canon_row("units", "unit_id", unit_id)
	var class_row: Dictionary = _canon_row("classes", "class_id", uinfo.get("base_class_id"))
	if Progression.is_known_unit(unit_id):
		# a certified unit moves and fights as its CURRENT class (a Cavalier rides, a General is
		# armor), not the one it was recruited as
		var current := Progression.class_row(unit_id)
		if not current.is_empty():
			class_row = current
	var movement_type: String = Mounts.movement_for(unit_id, str(class_row.get("movement", "infantry")))   # a mount gives its movement
	var art = class_row.get("art_primary", "none")
	if art == "none":
		art = null

	base["punit_id"] = unit_id
	base["name"] = uinfo.get("name", unit_id)
	base["movement_type"] = movement_type
	base["move"] = MOVEMENT_TYPE_DEFAULT_MOVE.get(movement_type, 5)
	base["weapon_art"] = art
	base["movement_skill"] = class_row.get("movement_skill")
	# proficient arts -- what a weapon's req_arts is checked against
	base["arts"] = Equipment.unit_arts(unit_id)
	if Progression.is_known_unit(unit_id):
		_apply_progression(base, unit_id)
	base["dmg_vs_statue"] = 0
	base["what_they_do"] = "no weapon_art on their class (%s)" % class_row.get("name", "?")
	return base

func _canon_row(table: String, key: String, id) -> Dictionary:
	var row = Canon.find_by(table, key, id) if id != null else null
	return row if row != null else {}

## maps.start_tiles ("id:row,col|..."): people who start away from the deploy row, e.g. Brandt beside his son on The
## Drowned March (Nick, 2026-12-22, ledger Q301). Only if the first one named is on the map.
func _apply_start_tiles(rows: Array) -> void:
	var text = map_row.get("start_tiles")
	if text == null or str(text) == "":
		return
	var tiles := {}
	for part in str(text).split("|", false):
		var at := part.get_slice(":", 1).split(",")
		tiles[part.get_slice(":", 0)] = Vector2i(int(at[1]), int(at[0]))
	var lead: String = tiles.keys()[0]
	if not rows.any(func(u): return str(u["punit_id"]) == lead):
		return
	for u in rows:
		if tiles.has(str(u["punit_id"])):
			u["deploy_row"] = tiles[str(u["punit_id"])].y
			u["deploy_col"] = tiles[str(u["punit_id"])].x

## The guests with the company right now (Alexia), as roster rows deployed after the squad.
## A guest fights with her class's basic art, earns nothing and has no supports.
func _guest_rows(first_slot: int) -> Array:
	var rows: Array = []
	var classes_by_id: Dictionary = {}
	for c in Canon.get_table("classes"):
		classes_by_id[c["class_id"]] = c
	var column := "B" if _is_column_b() else "A"
	for g in Defections.active_guests():
		if g.get("column") != null and str(g["column"]) != column:
			continue               # a quartermaster keeps one column's convoy
		var cls: Dictionary = classes_by_id.get(g.get("base_class_id"), {})
		var movement := str(cls.get("movement", "infantry"))
		var art = cls.get("art_primary", "none")
		var row: Dictionary = Defections.guest_stats(g)
		row["punit_id"] = g["guest_id"]
		row["name"] = g["name"]
		row["guest"] = true
		row["level"] = Defections.guest_level(g)
		row["movement_type"] = movement
		row["movement_skill"] = cls.get("movement_skill")
		row["move"] = MOVEMENT_TYPE_DEFAULT_MOVE.get(movement, 5)
		row["weapon_art"] = art if art != "none" else null
		row["arts"] = [art] if art != "none" else []
		row["dmg_vs_statue"] = 0
		row["what_they_do"] = "a guest with the company"
		row["deploy_row"] = deploy_row
		row["deploy_col"] = clampi(deploy_col_start + (first_slot + rows.size()) * deploy_col_step, 0, grid[0].length() - 1)
		rows.append(row)
	return rows

## The map's cargo units (canon's cargo_units) as player-side roster rows: they can't
## fight, move like their movement type, and are what the escort objective is about.
func _cargo_rows() -> Array:
	var rows: Array = []
	for cu in Canon.get_table("cargo_units"):
		if cu["map_id"] != map_id:
			continue
		var movement := str(cu.get("movement", "armor"))
		rows.append({
			"punit_id": cu["cargo_id"], "name": cu["name"], "cargo": true, "level": 1,
			"person": cu.get("person") == "yes", "must_survive": cu.get("must_survive") == "yes",
			"hp": int(cu["hp"]), "str": 0, "mag": 0, "dex": 0,
			"spd": int(cu["spd"]) if cu.get("spd") != null else 0, "lck": int(cu["lck"]) if cu.get("lck") != null else 0, "def": int(cu["def"]), "res": int(cu["res"]),
			"movement_type": movement, "move": MOVEMENT_TYPE_DEFAULT_MOVE.get(movement, 4),
			"weapon_art": null, "arts": [], "dmg_vs_statue": 0, "what_they_do": "cannot fight" if _must_live_ids().has(str(cu["cargo_id"])) else ("a civilian: cannot fight" if cu.get("person") == "yes" else "cargo -- cannot fight"),
			"deploy_row": int(cu["spawn_row"]), "deploy_col": int(cu["spawn_col"]),
		})
	return rows

func _find_seize_tile() -> void:
	seize_pos = _find_symbol("*")

func _find_defend_tile() -> void:
	defend_pos = _find_symbol("D")

func _find_escape_tile() -> void:
	escape_pos = _find_symbol("E")

func _find_retrieve_tile() -> void:
	if map_row.get("objective_verb") == "retrieve":
		var at := str(map_row.get("retrieve_tile")).split(",")
		retrieve_pos = Vector2i(int(at[1]), int(at[0]))

## A maps column of tiles, "row,col|row,col".
func _tile_list(column: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for part in str(map_row[column] if map_row.get(column) != null else "").split("|", false):
		out.append(Vector2i(int(part.get_slice(",", 1)), int(part.get_slice(",", 0))))
	return out

func _find_symbol(symbol: String) -> Vector2i:
	for row in grid.size():
		var col := grid[row].find(symbol)
		if col != -1:
			return Vector2i(col, row)
	return Vector2i(-1, -1)

## The enemy leaves the map: its token goes (the view's handle on the instance is cleared either way).
func _remove_enemy_token(inst: Dictionary) -> void:
	if view != null:
		view.remove_enemy_token(inst)
	inst.token = {}

func _load_grid(path: String) -> Array[String]:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("map_grid: failed to open %s -- run export_canon_json.py first" % path)
		return []
	var rows: Array[String] = []
	while not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("#") or line.strip_edges().is_empty():
			continue
		rows.append(line)
	return rows

func _index_terrain_costs() -> void:
	for row in Canon.get_table("terrain_costs"):
		terrain_by_symbol[row["symbol"]] = row

func _index_structures() -> void:
	for row in Canon.get_table("prologue_structures"):
		if row["structure_id"] == "str_statue":
			statue_max_hp = int(row["hp"])
			statue_hp = statue_max_hp

func _index_weapons() -> void:
	for row in Canon.get_table("weapons"):
		weapons_by_id[row["weapon_id"]] = row

func _index_enemy_archetypes() -> void:
	for row in Canon.get_table("enemy_archetypes"):
		enemy_archetypes_by_id[row["enemy_id"]] = row

## One weapon each, no repair (map_f00's own design_note, reused as the
## default for every map since no other map states otherwise) -- every
## combat-capable unit (and every enemy) fights with the *_basic tier of
## their weapon_art.
func _weapon_for_art(art: String) -> Dictionary:
	return weapons_by_id.get("wpn_%s_basic" % art, {})

## Reads encounter_spawns for this map_id. 'boss'/'mook' spawn one instance
## immediately; 'den' rows spawn nothing yet -- they're queued in `dens` and
## fire on their own schedule from _process_dens (see _next_turn).
func _spawn_encounter() -> void:
	var next_id := 0
	for row in Canon.get_table("encounter_spawns"):
		if row["map_id"] != map_id or not _spawn_applies(row):
			continue
		if row["kind"] == "den":
			dens.append({"spawn_row": row, "waves_spawned": 0})
			continue
		var archetype := _archetype_for(row)
		if archetype.is_empty():
			continue
		if row.get("recruit_unit_id") != null and not _recruit_waits(str(row["recruit_unit_id"])):
			continue
		next_id = _spawn_enemy_instance(archetype, Vector2i(int(row["col"]), int(row["row"])), row["kind"], next_id, row)
		if row.get("arrival_line") != null:
			_intro_lines.append(str(row["arrival_line"]))
	_spawn_lieutenants(next_id)

## The enemy a spawn row puts on the map: its archetype, at the row's own level and with the row's own weapon where it has them.
func _archetype_for(row: Dictionary) -> Dictionary:
	var archetype: Dictionary = enemy_archetypes_by_id.get(row["enemy_id"], {})
	if archetype.is_empty():
		return archetype
	var at = row.get("level")
	return Progression.enemy_at_level(archetype, int(at) if at != null else int(archetype.get("level", 1)), row.get("weapon_id"))

## Rows with encounter_spawns.only_if ("flag_id=value") are on the map only if that is how things went earlier.
func _spawn_applies(row: Dictionary) -> bool:
	if row.get("only_if") == null:
		return true
	var parts := str(row["only_if"]).split("=")
	return str(GameState.get_flag(parts[0], "")) == parts[1]

## Defectors who now stand on this map as lieutenants: next to the boss (else the first foe,
## else the middle of the map), on the nearest free tile they can stand on. Never the boss.
func _spawn_lieutenants(next_id: int) -> void:
	if _is_flashback():
		return
	for lt in Defections.lieutenants_for(map_id):
		var anchor := Vector2i(grid[0].length() / 2, grid.size() / 2)
		for e in enemies:
			if e.kind == "boss":
				anchor = e.pos
				break
			anchor = e.pos if anchor == Vector2i(grid[0].length() / 2, grid.size() / 2) else anchor
		var spot := _free_tile_near(anchor, str(lt["archetype"].get("movement_type", "infantry")))
		# they went on fighting for the other side: never weaker than the map they stand on
		var lt_row := Progression.enemy_at_level(lt["archetype"], maxi(int(lt["archetype"]["level"]), Progression.map_level(map_id)))
		next_id = _spawn_enemy_instance(lt_row, spot, "mook", next_id)
		enemies[-1]["defector"] = lt["defection_id"]
		_intro_lines.append(Defections.intro_line(lt))

## The nearest tile to `anchor` (by steps, then reading order) that a unit of this movement
## type can stand on and nobody does.
func _free_tile_near(anchor: Vector2i, movement_type: String) -> Vector2i:
	var taken := {}
	for e in enemies:
		taken[e.pos] = true
	for pid in unit_positions:
		taken[unit_positions[pid]] = true
	for radius in range(1, grid.size() + grid[0].length()):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if absi(dx) + absi(dy) != radius:
					continue
				var t := anchor + Vector2i(dx, dy)
				if t.y < 0 or t.y >= grid.size() or t.x < 0 or t.x >= grid[0].length():
					continue
				if not taken.has(t) and _terrain_cost(t, movement_type) < IMPASSABLE:
					return t
	return anchor

func _spawn_enemy_instance(archetype: Dictionary, pos: Vector2i, kind: String, next_id: int, spawn_row: Dictionary = {}) -> int:
	var inst := {
		"spawn_id": spawn_row.get("spawn_id", ""),
		"drop": spawn_row.get("drop_weapon_id"),   # weapon id or null; den waves never drop
		"inst_id": "%s_%d" % [archetype["enemy_id"], next_id],
		"kind": kind,
		"archetype": archetype,
		"pos": pos,
		"hp": int(archetype["hp"]),
		"max_hp": int(archetype["hp"]),
		"defeated": false,
		"token": {},
	}
	if spawn_row.get("recruit_unit_id") != null:
		inst["recruit"] = str(spawn_row["recruit_unit_id"])
		inst["recruit_by"] = str(spawn_row.get("recruit_by_id", ""))
		inst["recruit_reply"] = str(spawn_row["recruit_reply"]) if spawn_row.get("recruit_reply") != null else ""
	if spawn_row.get("runs_within") != null:
		inst["runs_within"] = int(spawn_row["runs_within"])
		inst["run_to"] = [int(spawn_row["run_to_col"]), int(spawn_row["run_to_row"])]     # an array, so a suspended battle keeps it
	if spawn_row.get("keepsake") != null:
		inst["keepsake"] = str(spawn_row["keepsake"])
	if spawn_row.get("outcome_flag") != null:
		inst["outcome_flag"] = str(spawn_row["outcome_flag"])
	enemies.append(inst)
	if is_inside_tree() and view != null:
		view.add_enemy_token(inst)
	return next_id + 1

## Called once per _next_turn, after `turn` increments. Every den whose
## interval divides the current turn (and hasn't hit max_waves) spawns
## wave_size fresh enemies at its own tile.
func _process_dens() -> void:
	var next_id := enemies.size()
	for den in dens:
		var row: Dictionary = den.spawn_row
		var interval := int(row["spawn_interval"])
		if interval <= 0 or turn % interval != 0:
			continue
		var max_waves = row.get("max_waves")
		if max_waves != null and den.waves_spawned >= int(max_waves):
			continue
		var archetype := _archetype_for(row)
		if archetype.is_empty():
			continue
		var wave_size := int(row["wave_size"])
		for i in wave_size:
			next_id = _spawn_enemy_instance(archetype, Vector2i(int(row["col"]), int(row["row"])), "mook", next_id)
		den.waves_spawned += 1
		info_text = "Reinforcements: %d more %s arrive." % [wave_size, archetype.get("name")]

func _unhandled_input(event: InputEvent) -> void:
	if map_won or map_lost:
		# The battle is over: only the way out, and (after a win) the support link, still work.
		if event is InputEventKey and event.pressed:
			var key := (event as InputEventKey).keycode
			if key == KEY_ESCAPE:
				get_tree().change_scene_to_file(_way_out())
			elif key == KEY_S and map_won and not _support_entries.is_empty():
				open_support_viewer()
		return
	if view != null and view.menu_is_open():
		if event is InputEventKey and event.pressed:
			view.menu_key((event as InputEventKey).keycode)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			view.close_menu()
		return              # a click on an entry is the button's own; anything else waits for the menu to close
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT \
			and not (_talk_mode or _bribe_mode or _shove_mode or _supply_mode or _heal_mode or _sapper_mode != "" or _skald_mode != ""):
		open_action_menu(true)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and view != null:
		var tile: Vector2i = view.tile_of_event(event)
		if _talk_mode:
			_talk_click(tile)
		elif _bribe_mode:
			_bribe_click(tile)
		elif _shove_mode:
			_shove_click(tile)
		elif _sapper_mode != "":
			_sapper_click(tile)
		elif _skald_mode != "":
			_skald_click(tile)
		elif _supply_mode:
			_supply_click(tile)
		elif _heal_mode:
			_heal_click(tile)
		elif tile.y >= 0 and tile.y < grid.size() and tile.x >= 0 and tile.x < grid[0].length():
			_battle_click(tile)
	elif event is InputEventKey and event.pressed:
		var key_event := event as InputEventKey
		if _talk_mode:
			_talk_key(key_event.keycode)
			return
		if _bribe_mode:
			_bribe_key(key_event.keycode)
			return
		if _shove_mode:
			_shove_key(key_event.keycode)
			return
		if _sapper_mode != "":
			_sapper_key(key_event.keycode)
			return
		if _skald_mode != "":
			_skald_key(key_event.keycode)
			return
		if _supply_mode:
			_supply_key(key_event.keycode)
			return
		if _heal_mode:
			_heal_key(key_event.keycode)
			return
		if key_event.keycode == KEY_SPACE:
			open_action_menu()
		elif key_event.keycode == KEY_P:
			suspend(true)
		elif key_event.keycode == KEY_F5:
			suspend(false)
		elif key_event.keycode == KEY_T:
			_begin_talk()
		elif key_event.keycode == KEY_W:
			_select_next_cargo()
		elif key_event.keycode == KEY_B:
			_begin_bribe()
		elif key_event.keycode == KEY_S:
			_begin_shove()
		elif key_event.keycode == KEY_V:
			_provoke()
		elif key_event.keycode == KEY_Q:
			_begin_supply()
		elif key_event.keycode == KEY_H:
			_begin_heal()
		elif key_event.keycode == KEY_K:
			take_riposte()
		elif key_event.keycode == KEY_G:
			_morph()
		elif key_event.keycode == KEY_R:
			_begin_skald("refresh")
		elif key_event.keycode == KEY_X:
			_begin_skald("steal")
		elif key_event.keycode == KEY_D:
			_begin_sapper("breach")
		elif key_event.keycode == KEY_M:
			_begin_sapper("mine")
		elif key_event.keycode == KEY_A and map_id == "map_f00":
			_attack_statue()
		elif key_event.keycode == KEY_F:
			_attack_enemy()
		elif key_event.keycode == KEY_C:
			_capture_enemy()
		elif key_event.keycode == KEY_TAB:
			_cycle_target()
		elif key_event.keycode == KEY_E:
			_cycle_weapon()
		elif key_event.keycode == KEY_N or key_event.keycode == KEY_ENTER:
			_next_turn()
		elif key_event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/overworld.tscn")
		else:
			var idx := key_event.keycode - KEY_1
			if idx >= 0 and idx < units.size():
				_select_unit(idx)

## A plain left click on a tile: one of your own units selects them; an enemy in range shows the forecast, and a second click
## on the same enemy attacks; the prologue's statue is struck; anything else is a move.
func _battle_click(tile: Vector2i) -> void:
	var armed: Dictionary = _click_target
	_click_target = {}
	var own := _unit_index_on(tile)
	if own >= 0:
		if own != selected_unit_index:
			_select_unit(own)
			_update_status_label()
		return
	if _try_target_click(tile):
		var pid: String = units[selected_unit_index].get("punit_id", "")
		if attacked_this_turn.has(pid):
			info_text = "%s has already acted this turn." % units[selected_unit_index].get("name")
		elif not armed.is_empty() and is_same(armed, _targets[_target_idx]):
			_attack_enemy()
		else:
			_click_target = _targets[_target_idx]
			info_text = "%s: click again (or press F) to attack." % _enemy_label(_click_target)
		return
	if map_id == "map_f00" and _effective_symbol(tile) == "S":
		_attack_statue()
		return
	_try_move_to(tile)

var _click_target: Dictionary = {}     # the enemy the last click picked out; clicking them again attacks

## The index of the player unit standing on a tile (-1 if none).
func _unit_index_on(tile: Vector2i) -> int:
	if not units.is_empty() and unit_positions.get(units[selected_unit_index].get("punit_id", "")) == tile:
		return selected_unit_index
	for i in units.size():
		if unit_positions.get(units[i].get("punit_id", "")) == tile:
			return i
	return -1

# ----------------------------------------------------------------- the action menu

## What the selected unit can do right now, as [{"label", "key"}]: the menu's entries. Each key is the hotkey that already runs
## the action, so the rules (and their refusals) stay in one place. Listed by the unit's class and the map, not by whether a
## target happens to be in reach: a refusal says why, which teaches the rule.
func action_entries() -> Array:
	var out: Array = []
	if units.is_empty():
		return out
	var unit: Dictionary = units[clampi(selected_unit_index, 0, units.size() - 1)]
	var pid: String = unit.get("punit_id", "")
	var roster := _is_roster_unit(unit)
	var acted := attacked_this_turn.has(pid)
	if map_id == "map_f00" and not statue_destroyed and not acted:
		out.append({"label": "Strike the statue", "key": KEY_A})
	if not acted and unit.get("weapon_art") != null:
		out.append({"label": "Attack", "key": KEY_F})
	if not acted and can_heal(unit):
		out.append({"label": "Heal", "key": KEY_H})
	if not acted and can_riposte(unit):
		out.append({"label": "Chi Riposte", "key": KEY_K})
	if roster and not acted:
		if Progression.can_capture(pid):
			out.append({"label": "Capture", "key": KEY_C})
		var push := Progression.push_name(pid)
		if push != "":
			out.append({"label": push, "key": KEY_S})
		if not _is_flashback():
			out.append({"label": "Talk", "key": KEY_T})
		if Progression.can_bribe(pid):
			out.append({"label": "Bribe", "key": KEY_B})
		if Progression.can_provoke(pid):
			out.append({"label": "Provoke", "key": KEY_V})
		if _can_supply(pid):
			out.append({"label": "Supply", "key": KEY_Q})
		if Progression.can_refresh(pid):
			out.append({"label": "Refresh", "key": KEY_R})
		if Progression.can_steal(pid):
			out.append({"label": "Steal", "key": KEY_X})
		if Progression.can_breach(pid):
			out.append({"label": "Breach", "key": KEY_D})
		if Progression.can_mine(pid):
			out.append({"label": "Lay a mine", "key": KEY_M})
		if not _is_flashback() and Patrons.can_morph(pid)["ok"] and not morphs.has(pid):
			out.append({"label": "Gamble for a form", "key": KEY_G})
	if roster:
		out.append({"label": "Switch weapon", "key": KEY_E})
	if _cargo_needed() > 0:
		out.append({"label": "Select civilian" if _cargo_is_people() else "Select cargo", "key": KEY_W})
	out.append({"label": "End turn", "key": KEY_N})
	if not _is_flashback():
		out.append({"label": "Suspend", "key": KEY_P})
	return out

## Opens the menu beside the selected unit (or at the mouse: a right-click).
func open_action_menu(at_mouse := false) -> void:
	if view == null or units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[clampi(selected_unit_index, 0, units.size() - 1)]
	var tile: Vector2i = unit_positions.get(unit.get("punit_id", ""), Vector2i(0, 0))
	view.open_menu(action_entries(), tile, str(unit.get("name", "")), at_mouse)

## Runs a hotkey's action as if it had been pressed.
func _press(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	_unhandled_input(ev)

## Selecting a unit shows their movement range from wherever they currently
## are (not their static deploy tile -- they may have already moved).
func _select_unit(idx: int) -> void:
	_click_target = {}
	var previous := selected_unit_index
	selected_unit_index = idx
	_refresh_token_color(previous)     # (after the switch, so the last selected token loses its highlight)
	_refresh_token_color(idx)

	var pid = units[idx].get("punit_id", "")
	if unit_positions.has(pid):
		origin = unit_positions[pid]
	_recompute_and_draw()

func _refresh_token_color(idx: int) -> void:
	if view != null:
		view.refresh_unit_token(idx)

## Clicking a tile now commits a real move (once per turn) instead of just
## previewing a hypothetical origin -- previewing IS the reachable-tile
## highlight you already see once a unit is selected.
func _try_move_to(pos: Vector2i) -> void:
	if units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")

	if moved_this_turn.has(pid):
		info_text = "%s has already moved this turn." % unit.get("name")
		return
	if int(charge_stuck.get(pid, -1)) == turn:
		info_text = "%s is stuck after the charge and cannot move this turn." % unit.get("name")
		return
	if not current_reachable.has(pos):
		info_text = "Out of range for %s." % unit.get("name")
		return
	for inst in enemies:
		if not inst.defeated and inst.pos == pos:
			info_text = "That tile is occupied by %s." % _enemy_label(inst)
			return

	unit_positions[pid] = pos
	moved_this_turn[pid] = true
	move_cost[pid] = int(current_reachable[pos])
	if view != null:
		view.move_unit_token(pid)

	origin = pos
	_recompute_and_draw()
	_refresh_token_color(selected_unit_index)

	# map_f00's seize is Sargath-only (the prologue's own stated rule); every
	# other seize map has no such restriction named, so any unit qualifies.
	var seize_allowed := map_id != "map_f00" or pid == "pu_sargath"
	if map_row.get("objective_verb") == "seize" and seize_allowed and pos == seize_pos and door_open() and not map_won:
		_credit_objective(pid)
		map_won = true
		status_text = "SEIZED. %s reaches the objective." % unit.get("name") if captive() == "" else "REACHED. %s reaches %s." % [unit.get("name"), captive()]
		info_text = "Victory." if captive() != "" else "Victory. (The endgame branches from here aren't modeled in this tool.)"
		return

	# 'escort' reuses the same reach-the-edge-and-leave shape as 'escape' --
	# both are "get units to a tile," the difference (escorting a specific
	# cargo/NPC unit) isn't modeled, flagged on each escort map's own notes.
	var verb: String = map_row.get("objective_verb", "")
	if _cargo_needed() > 0:
		# a map with cargo: the goal is for the CARGO to reach it; nobody else escapes
		if pos == escape_pos and _is_cargo(pid):
			_deliver(pid)
			return
	elif verb == "retrieve" and _retrieve_step(pid, str(unit.get("name")), pos):
		return
	elif (verb == "escape" or verb == "escort") and pos == escape_pos:
		_credit_objective(pid)
		unit_positions.erase(pid)
		if view != null:
			view.remove_unit_token(pid)
		escaped_count += 1
		info_text = "%s escapes." % unit.get("name")
		var needed := int(map_row.get("min_solution_units", 1))
		if escaped_count >= needed and not map_won:
			map_won = true
			status_text = "ESCAPED. %d units reached the edge and got out." % escaped_count
			info_text = "Victory."
			return

	_visit(unit, pos)
	_hear_head(pos)
	_update_status_label()

# Heads and a door (docs/design/HEADS_AND_DOOR_DESIGN.md; Nick, 2027-01-01, ledger Q558: "Completing all opens the door"). A unit
# that stops in front of a giant head makes it speak, once, without using up its action. The charges come in the order of
# maps.head_charges whichever head is used. When the last has spoken, maps.door_tiles open, for everyone.

func door_open() -> bool:
	return heads_spoken.size() >= head_tiles.size()

## Who is held behind the door ("" on every other map).
func captive() -> String:
	return str(map_row["captive"]) if map_row.get("captive") != null else ""

func _hear_head(tile: Vector2i) -> void:
	if not head_tiles.has(tile) or heads_spoken.has(tile):
		return
	heads_spoken.append(tile)
	if view != null:
		view.mark_head_spoken(tile)
	var charge: String = str(map_row.get("head_charges")).split("|")[heads_spoken.size() - 1]
	var line := "A giant head speaks (%d of %d). %s" % [heads_spoken.size(), head_tiles.size(), charge]
	if door_open():
		if view != null:
			view.open_door()
		_refresh_ground()
		_recompute_and_draw()
		line += "\nEvery head has spoken. The door opens."
	info_text = line

# A 'retrieve' map (docs/design/RETRIEVE_DESIGN.md; Nick, 2026-12-27, ledger Q434) is won two ways: pick up the prize and get
# everyone in maps.must_escape_ids out, or (unless maps.guardian_wins is no) bring down its guardian (the boss; see _boss_resolved). The way out opens
# once the prize is taken, and from then on the guardian leaves its post.

func _prize() -> String:
	return str(map_row.get("retrieve_item", "the prize"))

## Those who must get out and are still on the map. Someone who never came, or has fallen, is not waited for.
func _still_to_escape() -> Array[String]:
	var out: Array[String] = []
	for pid in str(map_row.get("must_escape_ids", "")).split("|", false):
		if unit_positions.has(pid):
			out.append(pid)
	return out

## A unit stopping on the prize or the way out. Returns whether the step was one of those.
func _retrieve_step(pid: String, uname: String, pos: Vector2i) -> bool:
	if pos == retrieve_pos and not retrieved:
		retrieved = true
		_credit_objective(pid)
		if view != null:
			view.remove_visit(pos)
		info_text = "%s has %s. The way out is open." % [uname, _prize()]
		_update_status_label()
		return true
	if pos != escape_pos or not retrieved:
		return false
	_credit_objective(pid)
	unit_positions.erase(pid)
	escaped_ids.append(pid)
	if view != null:
		view.remove_unit_token(pid)
	info_text = "%s gets out." % uname
	_check_retrieved()
	_update_status_label()
	return true

func _check_retrieved() -> void:
	if map_won or map_lost or not retrieved or escaped_ids.is_empty() or not _still_to_escape().is_empty():
		return
	map_won = true
	status_text = "AWAY. The company has %s." % _prize()
	info_text = "Victory."

## The doors on this map still worth knocking on: tile -> weapon id (maps.visits, "row,col:weapon_id|..."). A unit that
## stops on one is given the weapon, into the convoy, once a playthrough.
func _open_visits() -> Dictionary:
	var out := {}
	for part in str(map_row["visits"] if map_row.get("visits") != null else "").split("|", false):
		var at := part.get_slice(":", 0).split(",")
		var tile := Vector2i(int(at[1]), int(at[0]))
		if not GameState.drops_claimed.has(_visit_id(tile)):
			out[tile] = part.get_slice(":", 1)
	return out

func _visit_id(tile: Vector2i) -> String:
	return "visit:%s:%d,%d" % [map_id, tile.y, tile.x]

func _visit(unit: Dictionary, tile: Vector2i) -> void:
	var visits := _open_visits()
	if not visits.has(tile):
		return
	var given := Equipment.claim_drop(_visit_id(tile), visits[tile])
	if given == "":
		return
	info_text = "The family gives %s %s%s (in the convoy)." % [unit.get("name"), "" if given.ends_with("s") else "a ", given]
	if view != null:
		view.remove_visit(tile)

func _recompute_and_draw() -> void:
	current_reachable.clear()
	if origin == Vector2i(-1, -1) or units.is_empty():
		if view != null:
			view.show_reachable()
		_update_info_label()
		_update_forecast()
		return

	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")

	# (already moved this turn: nothing further to show as reachable)
	current_reachable = {origin: 0} if moved_this_turn.has(pid) else unit_reach(unit)

	if view != null:
		view.show_reachable()

	_update_info_label(current_reachable.size())
	_update_forecast()

## Symbol lookup, overridden by structure state -- once a structure falls
## its tile behaves like plain court, both visually (see _recolor_symbol)
## and for movement math. map_f00-only (wall_destroyed/statue_destroyed stay
## false everywhere else).
func _effective_symbol(pos: Vector2i) -> String:
	var symbol := grid[pos.y][pos.x]
	if breached.has(pos):
		return "v"
	if door_tiles.has(pos) and door_open():
		return "."
	if symbol == "W" and wall_destroyed:
		return "."
	if symbol == "S" and statue_destroyed:
		return "."
	return symbol

func _terrain_cost(pos: Vector2i, movement_type: String) -> int:
	var symbol := _effective_symbol(pos)
	var terrain: Dictionary = terrain_by_symbol.get(symbol)
	if terrain == null:
		return IMPASSABLE
	if symbol == "E" and movement_type == "flying" and map_row.get("objective_verb") == "retrieve":
		return 1                               # everyone who must get out can, on wings too
	var base_key := "move_%s" % movement_type
	var cost := int(terrain.get(base_key, IMPASSABLE))
	if wet:
		var wet_key := "move_%s_wet" % movement_type
		var wet_cost = terrain.get(wet_key)
		if wet_cost != null:
			cost = int(wet_cost)
	return cost

func _neighbors(pos: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := pos + d
		if n.y >= 0 and n.y < grid.size() and n.x >= 0 and n.x < grid[0].length():
			result.append(n)
	return result

# ------------------------------------------------------------------ blocking, Pass, zone of control
#
# Nick, 2026-12-31 (docs/design/BLOCKING_DESIGN.md). Every unit blocks its tile to the other side; a unit walks through its
# own side but can't stop on anyone. Classes with movement_skill "zone" also stop the other side on the tiles beside them;
# classes with "pass" ignore both.

## `row` is a roster row or an enemy's archetype.
func has_pass(row: Dictionary) -> bool:
	return row.get("movement_skill") == "pass"

func has_zone(row: Dictionary) -> bool:
	return row.get("movement_skill") == "zone"

## Every tile a player unit can walk to from where it stands: tile -> cost. Changes nothing.
func unit_reach(unit: Dictionary) -> Dictionary:
	var blocked := {}
	var zone := {}
	if not has_pass(unit):
		for inst in enemies:
			if not inst.defeated and not inst.get("neutral", false):      # someone bribed is on nobody's side
				_hold_ground(inst.pos, inst.archetype, blocked, zone)
	var start: Vector2i = unit_positions.get(unit.get("punit_id", ""), origin)
	return _compute_reachable(start, int(unit.get("move", 0)), unit.get("movement_type", "infantry"), blocked, zone)

## The same for an enemy with `budget` movement. `moved` (punit_id -> tile) asks "what if these units stood there instead?".
func enemy_reach(inst: Dictionary, budget: int, moved := {}) -> Dictionary:
	var blocked := {}
	var zone := {}
	if not has_pass(inst.archetype):
		for pid in unit_positions:
			_hold_ground(moved.get(pid, unit_positions[pid]), defender_row_for(pid), blocked, zone)
	return _compute_reachable(inst.pos, budget, inst.archetype.get("movement_type", "infantry"), blocked, zone)

func _hold_ground(at: Vector2i, row: Dictionary, blocked: Dictionary, zone: Dictionary) -> void:
	blocked[at] = true
	if has_zone(row):
		for n in _neighbors(at):
			zone[n] = true

## The selected unit's reach, worked out again after the board changed under it (a foe fell, was pushed or was paid off).
func _refresh_reach() -> void:
	if units.is_empty() or selected_unit_index >= units.size():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not unit_positions.has(pid) or moved_this_turn.has(pid):
		return
	var now := unit_reach(unit)
	if now != current_reachable:
		current_reachable = now
		if view != null:
			view.show_reachable()

## Dijkstra over the grid, capped at move_budget. The boards are small so a
## plain O(n^2) extract-min is plenty fast; no need for a heap. `blocked` tiles
## can't be entered; a walk that enters a `zone` tile ends there (leaving one is free).
func _compute_reachable(start: Vector2i, move_budget: int, movement_type: String, blocked := {}, zone := {}) -> Dictionary:
	var cost_so_far := {start: 0}
	var frontier: Array[Vector2i] = [start]
	while frontier.size() > 0:
		var min_idx := 0
		for i in range(1, frontier.size()):
			if cost_so_far[frontier[i]] < cost_so_far[frontier[min_idx]]:
				min_idx = i
		var current: Vector2i = frontier[min_idx]
		frontier.remove_at(min_idx)
		var current_cost: int = cost_so_far[current]
		if current != start and zone.has(current):
			continue
		for neighbor in _neighbors(current):
			if blocked.has(neighbor):
				continue
			var step_cost := _terrain_cost(neighbor, movement_type)
			if step_cost >= IMPASSABLE:
				continue
			var new_cost := current_cost + step_cost
			if new_cost > move_budget:
				continue
			if not cost_so_far.has(neighbor) or new_cost < cost_so_far[neighbor]:
				cost_so_far[neighbor] = new_cost
				frontier.append(neighbor)
	return cost_so_far

## The terrain changed (a wall fell, a breach, the statue broke): the view redraws the ground from _effective_symbol.
func _refresh_ground() -> void:
	if view != null:
		view.refresh_ground()

## Enmet removes the wall in one cast, turn 1 -- scripted, not a player
## choice, so it just happens when turn 1 begins rather than needing an
## attack action. map_f00-only.
func _next_turn() -> void:
	# unit_positions holds only living units (hazard deaths erase their entry),
	# so this is exactly "who was standing where when the turn ended". Turn 0
	# is the pre-game deploy screen, not a played turn.
	if turn > 0:
		Supports.record_turn_end(unit_positions, chapter_route)
		var miasma_lines := _miasma_deeds()
		_enemy_phase()
		enemy_log.append_array(miasma_lines)
		if map_lost:
			return
	turn += 1
	riposte_stance.clear()
	attacked_this_turn.clear()
	moved_this_turn.clear()
	move_cost.clear()
	var mount_lines := _mount_turn_start()
	mount_lines.append_array(_morph_turn_start())
	_draw_shadow()
	for i in units.size():
		_refresh_token_color(i)
	if map_id == "map_f00" and turn == 1 and not wall_destroyed:
		wall_destroyed = true
		_refresh_ground()
	_process_dens()
	_apply_hazard_damage()
	_check_defend_win()
	_recompute_and_draw()
	if not map_won:
		_update_status_label()
		_update_info_label()
		if not mount_lines.is_empty():
			info_text += "\n" + " ".join(mount_lines)
		if not _clerk_lines.is_empty():
			info_text += "\n" + " ".join(_clerk_lines) + " (The clerk's tally: %s.)" % Flashback.clerk_tally(_clerk_counts)
			_clerk_lines.clear()

var _support_lines: Array[String] = []
var _support_entries: Array = []   # this win's Supports.settle_map() results

var _reward_text := ""

func _on_map_won() -> void:
	_support_lines.clear()
	var newly := not GameState.won_maps.has(map_id)
	_note_recruit_falls()
	var fallen := Epilogue.commit(_death_fates())     # the map is won: this map's falls are final
	var vigil: Array = [] if _is_flashback() else Mounts.end_vigils()        # the chapter is won: the vigil is over
	_reward_text = _settle_rewards()
	if not fallen.is_empty():
		_reward_text = (_reward_text + "\n" + "\n".join(fallen)).strip_edges()
	if not vigil.is_empty():
		var names: Array[String] = []
		for uid in vigil:
			names.append(str(Canon.find_by("units", "unit_id", uid).get("name", uid)))
		_reward_text = (_reward_text + "\nThe vigil is over: %s is back with the company." % ", ".join(names)).strip_edges()
	if _is_flashback() and Flashback.has_rule(map_id, "lost_page"):
		Flashback.lose_a_page(rng_override)       # F1: a page of the copy is lost, and nothing says which
		_reward_text = (_reward_text + " The clerk counts the sheets and is satisfied.").strip_edges()
	if newly and not _is_flashback():
		_reward_text = (_reward_text + " " + " ".join(_settle_outcomes())).strip_edges()
	var held := _settle_morphs()
	if not held.is_empty():
		_reward_text = (_reward_text + " " + " ".join(held)).strip_edges()
	if newly and not _is_flashback():
		for u in units:
			for gift in Progression.gifts(str(u.get("punit_id", "")), map_id):
				_reward_text = (_reward_text + " %s receives %s (%s)." % [u["name"], gift["name"], Progression.describe_ability(gift)]).strip_edges()
	if map_id == "map_x11":
		Deputy.ensure_decided()       # the Second Writ is won: the crown's pick stands if it was never contested
	var forged: Array[String] = []
	if not _is_flashback():
		forged = Forge.on_map_won(newly)
	if not _is_flashback():
		forged.append_array(Defections.on_map_won(map_id, newly))
	if not forged.is_empty():
		_reward_text = (_reward_text + " " + " ".join(forged)).strip_edges()
	if _reward_text != "":
		call_deferred("_show_rewards")
	_support_entries = Supports.settle_map(map_id, not _is_flashback())
	if not _is_flashback():
		var left := Mounts.check_departures(map_id, newly)
		if not left.is_empty():
			var was_empty := _reward_text == ""
			_reward_text = (_reward_text + " " + " ".join(left)).strip_edges()
			if was_empty:
				call_deferred("_show_rewards")
	GameState.won_maps[map_id] = true
	if GameState.battle.get("map_id", "") == map_id:
		GameState.battle = {}      # the suspended battle was this one, and it is won
	SaveGame.autosave()
	for entry in _support_entries:
		_support_lines.append(Supports.describe_raise(entry))
	if not _support_lines.is_empty():
		# The win sites set info_text right after assigning map_won,
		# which would overwrite anything written here -- append after they run.
		call_deferred("_show_support_lines")

## The window is only ~650px tall and a map can raise many ranks at once (nine
## on d05 in testing), so the way into the viewer comes first and the list is
## capped to what fits under the map; the viewer's NEW tags carry the rest.
const MAX_SUPPORT_LINES_SHOWN := 2

## Income and class unlocks for a win. Gold: 200 + 15 per enemy defeated + 25 per
## enemy captured + 10 per enemy routed + 20 per enemy talked down (x1.5 if Hedron is still on the map), paid once per map. Returns the line to show.
func _settle_rewards() -> String:
	if _is_flashback():
		return ""     # the prologue has no income and none of the main roster
	var kills := 0
	var captures := 0
	var routs := 0
	var talks := 0
	for e in enemies:
		if e.defeated:
			if e.get("captured", false):
				captures += 1
			elif e.get("routed", false):
				routs += 1
			elif e.get("talked", false):
				talks += 1
			elif e.get("joined", false) or e.get("got_away", false):
				pass                # changed sides, or escaped: nobody was beaten
			else:
				kills += 1
	var factor := unit_positions.has("u_hedron")
	var first_win := not GameState.income_claimed.has(map_id)
	var gold := Progression.award_income(map_id, kills, factor, captures, routs, talks)
	var parts: Array[String] = []
	if gold > 0:
		parts.append("Income: +%d gold%s." % [gold, " (Hedron's cut)" if factor else ""])
		var attach := Deputy.supply_attachment_gold(map_id)
		if attach > 0:
			GameState.gold += attach
			parts.append("Column B's supply attachment: +%d gold." % attach)
	if gold > 0 and not _cargo_pay().is_empty():       # first win only, on top of the map's own income
		var pay: int = _cargo_pay()[delivered.size()]
		GameState.gold += pay
		parts.append("Wagons: %d of %d arrived, %s." % [delivered.size(), _cargo_total(), "+%d gold" % pay if pay > 0 else "no pay"])
	if Deputy.supply_withheld() and Deputy.supply_attachment_gold(map_id) == 0 and _is_column_b():
		parts.append("Column B's supply attachment is withheld (you contested the crown's deputy).")
	if first_win:
		parts.append(_settle_victory_exp())
	parts.append_array(_no_hit_deeds())
	var unlocked := Progression.on_map_won(map_id)
	if not unlocked.is_empty():
		parts.append("Class unlocked: %s." % ", ".join(unlocked))
	return " ".join(parts.filter(func(x): return x != ""))

## The whole company learns from a win, once a map (Progression.victory_exp). Returns the line to show ("" if nobody rose).
func _settle_victory_exp() -> String:
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var fielded: Array = units.map(func(u): return str(u.get("punit_id", "")))
	var rose := Progression.award_victory(Progression.map_level(map_id), fielded, rng)
	if rose.is_empty():
		return ""
	var ids: Array = rose.keys()
	ids.sort_custom(func(a, b): return rose[a] > rose[b])
	return "Levels: %s." % ", ".join(ids.map(func(u): return "%s %d" % [_canon_name(u), rose[u]]))

func _is_column_b() -> bool:
	var chapter = Canon.find_by("chapters", "chapter_id", _chapter_id())
	return chapter != null and chapter.get("column") == "B"

func _show_rewards() -> void:
	if _reward_text != "":
		status_text += "\n" + _reward_text

func _show_support_lines() -> void:
	var shown := _support_lines.slice(0, MAX_SUPPORT_LINES_SHOWN)
	var extra := _support_lines.size() - shown.size()
	var out: Array[String] = ["Press S to read the new support %s, Escape to leave." % \
		("scene" if _support_entries.size() == 1 else "scenes (%d)" % _support_entries.size())]
	out.append_array(shown)
	if extra > 0:
		out.append("...and %d more." % extra)
	info_text += "\n" + "\n".join(out)

## Opens the support viewer on the first rank this win raised; N there steps
## through the rest.
func open_support_viewer() -> void:
	GameState.support_focus = _support_entries[0]["chain_id"]
	get_tree().change_scene_to_file(Supports.VIEWER_SCENE)

## map_a03's cold drain (and any future hazard tile): any unit or living
## enemy standing on a tile with hazard_dmg > 0 at turn end loses that much
## HP. Units at 0 HP are removed from play, same shape as an enemy defeat.
func _apply_hazard_damage() -> void:
	for unit in units:
		var pid: String = unit.get("punit_id", "")
		if not unit_positions.has(pid):
			continue
		var pos: Vector2i = unit_positions[pid]
		var dmg := _hazard_at(pos)
		if dmg <= 0:
			continue
		unit_hp[pid] = max(0, unit_hp.get(pid, 0) - dmg)
		if unit_hp[pid] == 0 and not _miracle_saves(pid):
			_kill_unit(pid, {"type": "hazard", "id": "cold"})
			info_text = Epilogue.fall_line(pid, str(unit.get("name"))) if Epilogue.retires(pid) else "%s succumbs to the cold." % unit.get("name")
		elif not _miracle_notes.is_empty():
			info_text = " ".join(_take_miracle_notes())
	for inst in enemies:
		if inst.defeated:
			continue
		var dmg := _hazard_at(inst.pos)
		if dmg <= 0:
			continue
		inst.hp = max(0, inst.hp - dmg)
		if inst.hp == 0:
			inst.defeated = true
			_remove_enemy_token(inst)
			_check_bosses_beaten()
	_check_defeat()

func _hazard_at(pos: Vector2i) -> int:
	var symbol := _effective_symbol(pos)
	var terrain: Dictionary = terrain_by_symbol.get(symbol, {})
	return int(terrain.get("hazard_dmg", 0))

## 'defend' (a02) and 'survive' (d05) share the same shape: reaching
## turn_limit is a win. Defeating a boss early also ends the threat and
## wins immediately for 'defend' maps (checked in _attack_enemy instead,
## since that's when it can happen) -- d05 has no boss row, only mooks/dens,
## so that early-win branch never fires there.
## Whether this turn's start is the end of a defend or survive battle (its turn limit is reached): a form that runs out then has
## held to the end.
func _defend_win_due() -> bool:
	var verb: String = map_row.get("objective_verb", "")
	var limit := int(map_row.get("turn_limit", 0))
	return (verb == "defend" or verb == "survive") and limit > 0 and turn >= limit

func _check_defend_win() -> void:
	var verb: String = map_row.get("objective_verb", "")
	if map_won or (verb != "defend" and verb != "survive"):
		return
	var limit := int(map_row.get("turn_limit", 0))
	if limit > 0 and turn >= limit:
		map_won = true
		if _is_flashback() and Flashback.has_rule(map_id, "falls"):
			Flashback.on_fallen(true)
			status_text = "DAWN. The court has held the night."
			info_text = "It falls regardless. The memory ends."
			return
		status_text = "SURVIVED. Turn %d reached." % turn
		info_text = "Victory."

## The striker must stand on a tile orthogonally beside the statue, as in the 3D prologue
## (f00_board.gd), and no more than MAX_STATUE_ATTACKERS_PER_TURN may strike in a turn.
## map_f00-only (the only map with a statue).
func _attack_statue() -> void:
	if units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")

	if statue_destroyed:
		info_text = "The statue is already rubble."
		return

	var dmg := int(unit.get("dmg_vs_statue", 0))
	if dmg <= 0:
		info_text = "%s cannot attack (%s)." % [unit.get("name"), unit.get("what_they_do")]
		return

	var movement_type: String = unit.get("movement_type", "infantry")
	var terrace: Dictionary = terrain_by_symbol.get("T", {})
	if int(terrace.get("move_%s" % movement_type, IMPASSABLE)) >= IMPASSABLE:
		info_text = "%s can never reach the temple terrace (%s is blocked there)." % [unit.get("name"), movement_type]
		return

	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return

	if not _beside_statue(unit_positions.get(pid, Vector2i(-1, -1))):
		info_text = "%s must stand beside the statue to strike it." % unit.get("name")
		return

	if attacked_this_turn.size() >= MAX_STATUE_ATTACKERS_PER_TURN:
		info_text = "Only %d units can reach the statue's 4 orthogonal tiles at once -- press N for next turn." % MAX_STATUE_ATTACKERS_PER_TURN
		return

	statue_hp = max(0, statue_hp - dmg)
	attacked_this_turn[pid] = true
	info_text = "%s hits the statue for %d. %d/%d HP remaining." % [unit.get("name"), dmg, statue_hp, statue_max_hp]

	if statue_hp == 0:
		statue_destroyed = true
		if view != null:
			view.break_image()                     # the image is rubble: the same silhouette, fallen
		_refresh_ground()
		_recompute_and_draw()
		info_text = "The statue is rubble. It goes still."

	_update_status_label()

func _beside_statue(pos: Vector2i) -> bool:
	for row in grid.size():
		var col: int = grid[row].find("S")
		if col >= 0 and _distance(pos, Vector2i(col, row)) == 1:
			return true
	return false

## Attacks the enemy the forecast panel is showing (nearest in weapon range
## unless Tab or a click picked another). Resolved through Combat.resolve_exchange:
## the attacker strikes, the enemy counters if the attacker is inside its weapon
## range, and whichever side is 4+ attack speed faster follows up. A unit at 0 HP
## leaves the map.
func _attack_enemy() -> void:
	if units.is_empty() or enemies.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var weapon_art = unit.get("weapon_art")

	if weapon_art == null or weapon_art == "":
		info_text = "%s cannot fight (%s)." % [unit.get("name"), unit.get("what_they_do")]
		return

	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return

	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1):
		return

	var weapon := _weapon_for_unit(unit)
	if weapon.is_empty():
		info_text = "%s has no weapon they are proficient with." % unit.get("name")
		return

	var target := _current_target(pos, weapon)
	if target.is_empty():
		info_text = "No enemy in range for %s." % unit.get("name")
		return

	var info := _forecast_info(unit, target)
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var result := Combat.resolve_exchange(info["attacker"], info["defender"], weapon, info["def_weapon"],
		info["distance"], rng, int(unit_hp.get(pid, 0)), int(target.hp), _uses_of(unit), -1)
	attacked_this_turn[pid] = true
	var ename: String = target.archetype.get("name")
	var lines := _describe_exchange(result, unit.get("name"), _enemy_label(target))
	var hp_before: int = target.hp
	target.hp = int(result["def_hp"])
	unit_hp[pid] = int(result["atk_hp"])
	var deed_lines := _note_exchange(pid, target, result, hp_before)
	info_text = lines + _support_note(info["support"]) + _spend_uses(unit, int(result["atk_strikes"]))
	var effect_lines := _apply_weapon_effect(unit, weapon, target, "atk", result)
	if not effect_lines.is_empty():
		info_text += " " + " ".join(effect_lines)
	if Mounts.effect_of(pid) == "charge" and _charged(pid):
		charge_stuck[pid] = turn + 1
		info_text += " The charge lands: %s will be stuck next turn." % unit.get("name")

	if target.hp == 0:
		info_text += " %s falls." % _cap(_enemy_label(target))
		_credit_kill(pid, target)
		_last_actor = pid
		var drop := _defeat_enemy(target)
		if drop != "":
			info_text += " It drops a %s (added to the convoy)." % drop
		var got := _take_material_notes()
		if not got.is_empty():
			info_text += " " + " ".join(got)
		if map_won:
			return
	if int(unit_hp[pid]) == 0 and not _miracle_saves(pid):
		_kill_unit(pid, _killer_of(target, true, pid))
		info_text += " " + Epilogue.fall_line(pid, str(unit.get("name")), map_id)
		_check_defeat()
	else:
		if not _miracle_notes.is_empty():
			info_text += " " + " ".join(_take_miracle_notes())
		var gained := _award_exp(unit, target, target.hp == 0, rng)
		if not gained.is_empty():
			info_text += "\n" + " ".join(gained)
	if not deed_lines.is_empty():
		info_text += "\n" + " ".join(deed_lines)

	_update_status_label()
	_update_forecast()

## [C]: the selected unit takes the targeted enemy ALIVE. Only units whose class
## carries the Capture action (classes.map_actions) may, the enemy must be at or
## below capture_hp_pct of its HP and not a boss, and it takes the unit's action
## for the turn. No exchange happens: the enemy simply leaves the map. It counts
## as a fight (so it can't be a no-hit-map spoiler) and earns the EXP of a kill,
## but drops nothing and pays a ransom at the end of the map instead
## (income_per_capture). Each capture is one step toward the capture deed.
func _capture_enemy() -> void:
	if units.is_empty() or enemies.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or not Progression.can_capture(pid):
		info_text = "%s has no Capture action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1):
		return
	var weapon := _weapon_for_unit(unit)
	if weapon.is_empty():
		info_text = "%s has no weapon to hold a captive with." % unit.get("name")
		return
	var target := _current_target(pos, weapon)
	if target.is_empty():
		info_text = "No enemy in range for %s." % unit.get("name")
		return
	var ename: String = target.archetype.get("name")
	var check := _capture_gate(target)
	if not check["ok"]:
		info_text = "%s cannot be captured: %s." % [_cap(_enemy_label(target)), check["reason"]]
		return
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	attacked_this_turn[pid] = true
	fought_units[pid] = true
	target.defeated = true
	target["captured"] = true
	_remove_enemy_token(target)
	info_text = "%s takes %s alive. It leaves the map and drops nothing." % [unit.get("name"), _enemy_label(target)]
	var named = target.archetype.get("named_id")
	if named != null and Mounts.is_intact_capture(int(target.hp), int(target.max_hp)):
		var bond := Mounts.bond_named(str(named))       # taken INTACT: the creature itself, as a mount
		if bond != "":
			info_text += " " + bond
		else:
			var harvest0 := _named_material(target, "captured")
			if harvest0 != "":
				info_text += " " + harvest0
	else:
		var harvest := _named_material(target, "captured")
		if harvest != "":
			info_text += " " + harvest
	if named == null and str(target.archetype.get("movement_type", "")) == "riding" and horses_captured < int(Progression.param("mount_capture_per_map")):
		horses_captured += 1
		Mounts.add_to_stable("mnt_warhorse")
		info_text += " Its horse is taken too: a Warhorse joins the stable."
	var more := _award_exp(unit, target, true, rng)
	more.append_array(_capture_deed(pid, unit.get("name")))
	info_text += "\n" + " ".join(more)
	if map_row.get("objective_verb") in ["retrieve", "beat_bosses"]:
		var told := info_text
		_boss_resolved(target, "is taken")
		info_text = told
	_update_status_label()
	_update_forecast()

## [S]: the selected unit offers a Shove (or Smite): the next arrow key, or a click
## on an adjacent tile, picks who gets pushed. Any other key cancels.
func _begin_shove() -> void:
	if units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or Progression.shove_distance(pid) <= 0:
		info_text = "%s has no Shove action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	_shove_mode = true
	info_text = "%s: push which way? Arrow key or click an adjacent unit (any other key cancels). %s pushes %d tile%s." % [
		Progression.push_name(pid), unit.get("name"), Progression.shove_distance(pid), "" if Progression.shove_distance(pid) == 1 else "s"]

func _shove_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		_shove_toward(ARROW_DIRS[keycode])
	else:
		_shove_mode = false
		info_text = "Shove cancelled."

func _shove_click(tile: Vector2i) -> void:
	if units.is_empty():
		_shove_mode = false
		return
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1))
	if _distance(pos, tile) == 1:
		_shove_toward(tile - pos)
	else:
		_shove_mode = false
		info_text = "Shove cancelled."

## Who stands on `tile`: {"enemy": inst} for a living enemy, {"ally": pid} for a
## player unit, {} for nobody.
func _occupant(tile: Vector2i) -> Dictionary:
	for inst in enemies:
		if not inst.defeated and inst.pos == tile:
			return {"enemy": inst}
	for pid in unit_positions:
		if unit_positions[pid] == tile:
			return {"ally": pid}
	return {}

## Where a push of up to `dist` tiles from `from` along `dir` ends, and what
## stopped it: {"dest": tile, "stopped_by": {} if it went the whole way, else
## {"kind": "edge" | "wall" | "unit", "who": _occupant() result for a unit}}.
## Hazard ground is no obstacle -- pushing someone onto it is the point.
func _push_path(from: Vector2i, dir: Vector2i, dist: int, movement_type: String) -> Dictionary:
	var cur := from
	for i in dist:
		var n := cur + dir
		if n.y < 0 or n.y >= grid.size() or n.x < 0 or n.x >= grid[0].length():
			return {"dest": cur, "stopped_by": {"kind": "edge"}}
		if _terrain_cost(n, movement_type) >= IMPASSABLE:
			return {"dest": cur, "stopped_by": {"kind": "wall"}}
		var occ := _occupant(n)
		if not occ.is_empty():
			return {"dest": cur, "stopped_by": {"kind": "unit", "who": occ}}
		cur = n
	return {"dest": cur, "stopped_by": {}}

## Display name of an _occupant() result, as it reads mid-sentence.
## An enemy as it reads mid-sentence: "the Looter", but a person by name ("Jost").
func _enemy_label(inst: Dictionary) -> String:
	var ename := str(inst.archetype.get("name", "enemy"))
	return ename if inst.has("recruit") or inst.archetype.get("patron_id") != null or inst.archetype.get("proper_name") == "yes" else "the %s" % ename   # a demon goes by name

func _occupant_label(who: Dictionary) -> String:
	if who.has("enemy"):
		return _enemy_label(who["enemy"])
	for u in units:
		if u.get("punit_id", "") == who["ally"]:
			return str(u.get("name"))
	return str(who["ally"])

## A collision hurts `who` for collision_pct of its own max HP (never lethal) and
## returns the damage. An enemy hurt this way counts as damaged by `pusher`, so
## a boss stays "single combat" only if nobody else has touched it.
func _collide(who: Dictionary, pusher: String) -> int:
	if who.has("enemy"):
		var inst: Dictionary = who["enemy"]
		var dmg := Progression.collision_damage(int(inst.hp), int(inst.max_hp))
		var hp_before: int = inst.hp
		inst.hp = int(inst.hp) - dmg
		_note_damage(inst, pusher, hp_before)
		return dmg
	var ally: String = who["ally"]
	var max_hp := 0
	for u in units:
		if u.get("punit_id", "") == ally:
			max_hp = int(u.get("hp", 0))
	var dmg := Progression.collision_damage(int(unit_hp.get(ally, 0)), max_hp)
	unit_hp[ally] = int(unit_hp.get(ally, 0)) - dmg
	return dmg

## The push itself. The selected unit pushes whoever stands on the adjacent tile
## in `dir` straight away from itself -- an enemy or a friend -- and that takes
## its action. No counter, and a pushed unit arrives without triggering the
## map's objective tiles. Bosses hold their ground; armor resists
## shove_armor_resist tiles (a push resisted to nothing is refused, free). A push
## that meets a wall, the map's edge or another unit COLLIDES: the pushed unit
## takes collision_pct of its max HP, and so does a unit it hits -- never enough
## to kill. There are no ledges to be pushed off.
func _shove_toward(dir: Vector2i) -> void:
	_shove_mode = false
	_mine_notes.clear()
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var dist := Progression.shove_distance(pid) if _is_roster_unit(unit) else 0
	if dist <= 0:
		info_text = "%s has no Shove action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1):
		return
	var tile := pos + dir
	var who := _occupant(tile)
	if who.is_empty():
		info_text = "There is nobody to push there."
		return
	var label := _occupant_label(who)
	var movement := "infantry"
	if who.has("enemy"):
		var inst: Dictionary = who["enemy"]
		movement = str(inst.archetype.get("movement_type", "infantry"))
		if inst.kind == "boss":
			info_text = "%s holds its ground and will not be pushed." % _cap(label)
			return
	else:
		for u in units:
			if u.get("punit_id", "") == who["ally"]:
				movement = str(u.get("movement_type", "infantry"))
	var reach := Progression.push_distance_for(dist, movement)
	var verb := "smites" if Progression.push_name(pid) == "Smite" else "shoves"
	if reach <= 0:
		info_text = "%s is too heavy to be moved by a %s." % [_cap(label), Progression.push_name(pid)]
		return
	var path := _push_path(tile, dir, reach, movement)
	var dest: Vector2i = path["dest"]
	var moved := _distance(tile, dest)
	if moved > 0:
		if who.has("enemy"):
			_enemy_move(who["enemy"], dest)
		else:
			var ally: String = who["ally"]
			unit_positions[ally] = dest
			if view != null:
				view.move_unit_token(ally)
	attacked_this_turn[pid] = true
	var text := "%s %s %s back %d tile%s" % [unit.get("name"), verb, label, moved, "" if moved == 1 else "s"] if moved > 0 \
		else "%s %s %s, but it cannot move" % [unit.get("name"), verb, label]
	var stopped: Dictionary = path["stopped_by"]
	if stopped.is_empty():
		text += " (too heavy to go further)." if moved < dist else "."
	else:
		var into := "the map's edge" if stopped["kind"] == "edge" else ("the wall" if stopped["kind"] == "wall" else _occupant_label(stopped["who"]))
		text += "; %s slams into %s." % [label, into]
		var hurt: Array = [[_cap(label), _collide(who, pid)]]
		if stopped["kind"] == "unit":
			hurt.append([_cap(_occupant_label(stopped["who"])), _collide(stopped["who"], pid)])
		var parts: Array[String] = []
		for h in hurt:
			if int(h[1]) > 0:
				parts.append("%s takes %d damage" % [h[0], h[1]])
		if not parts.is_empty():
			text += " " + ", ".join(parts) + "."
	info_text = text
	_update_status_label()
	_update_forecast()

# ------------------------------------------------------------------- the Sapper
#
# Rinsa's class. [D] Breach: bring down an adjacent wall or building the map allows (maps.breach_symbols
# -- the same letter means a cliff on one map and a wall on another) into a breach, terrain 'v': passable
# at a cost, so it opens a way for everyone, enemies included. [M] Mine: lay a charge on an adjacent open
# tile; the first enemy to end a move there takes mine_damage and the charge is spent. Either takes the
# unit's action and one of sapper_charges per map. Mines are marked on the map and hurt only enemies.

func _breach_symbols() -> String:
	var s = map_row.get("breach_symbols")
	return str(s) if s != null else ""

func _sapper_charges_left() -> int:
	return maxi(0, Progression.sapper_limit() - sapper_used)

## [D] / [M]: the selected unit offers the action; the next arrow key (or a click on an adjacent tile)
## picks the tile. Any other key cancels.
func _begin_sapper(kind: String) -> void:
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var ok := _is_roster_unit(unit) and (Progression.can_breach(pid) if kind == "breach" else Progression.can_mine(pid))
	if not ok:
		info_text = "%s has no %s action." % [unit.get("name"), kind.capitalize()]
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	if _sapper_charges_left() <= 0:
		info_text = "%s has no charges left on this map." % unit.get("name")
		return
	_sapper_mode = kind
	info_text = "%s: which tile? Arrow key or click an adjacent tile (any other key cancels). %d charge%s left." % [
		kind.capitalize(), _sapper_charges_left(), "" if _sapper_charges_left() == 1 else "s"]

func _sapper_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		_sapper_toward(ARROW_DIRS[keycode])
	else:
		info_text = "%s cancelled." % _sapper_mode.capitalize()
		_sapper_mode = ""

func _sapper_click(tile: Vector2i) -> void:
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1)) if not units.is_empty() else Vector2i(-1, -1)
	if _distance(pos, tile) == 1:
		_sapper_toward(tile - pos)
	else:
		info_text = "%s cancelled." % _sapper_mode.capitalize()
		_sapper_mode = ""

func _in_bounds(tile: Vector2i) -> bool:
	return tile.y >= 0 and tile.y < grid.size() and tile.x >= 0 and tile.x < grid[0].length()

func _sapper_toward(dir: Vector2i) -> void:
	var kind := _sapper_mode
	_sapper_mode = ""
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1) or attacked_this_turn.has(pid) or _sapper_charges_left() <= 0:
		return
	var tile := pos + dir
	if not _in_bounds(tile):
		info_text = "There is nothing there."
		return
	if kind == "breach":
		if breached.has(tile) or not (grid[tile.y][tile.x] in _breach_symbols().split("", false)):
			info_text = "Nothing there can be brought down."
			return
		breached[tile] = true
		_refresh_ground()
		info_text = "%s brings the wall down at (%d, %d): a way through." % [unit.get("name"), tile.x, tile.y]
	else:
		if _terrain_cost(tile, "infantry") >= IMPASSABLE or not _occupant(tile).is_empty() or mines.has(tile):
			info_text = "A charge can't be laid there."
			return
		mines[tile] = {"by": pid}
		_draw_mine(tile)
		info_text = "%s lays a charge at (%d, %d)." % [unit.get("name"), tile.x, tile.y]
	sapper_used += 1
	attacked_this_turn[pid] = true
	info_text += " %d charge%s left." % [_sapper_charges_left(), "" if _sapper_charges_left() == 1 else "s"]
	_update_status_label()
	_update_forecast()

func _draw_mine(tile: Vector2i) -> void:
	if is_inside_tree() and view != null:
		view.add_mine(tile)

## An enemy has ended a move on `inst.pos`: a charge there goes off. Returns nothing; the line goes into
## the enemy log. The damage is credited to the Sapper (a boss touched by a mine is no longer
## "single combat"), and a kill counts as theirs.
func _trip_mine(inst: Dictionary) -> void:
	if not mines.has(inst.pos) or inst.defeated:
		return
	var by: String = str(mines[inst.pos].get("by", ""))
	mines.erase(inst.pos)
	if view != null:
		view.remove_mine(inst.pos)
	var hp_before: int = inst.hp
	inst.hp = maxi(0, int(inst.hp) - Progression.mine_damage(Progression.level(by)))
	_note_damage(inst, by, hp_before)
	var line := "A mine goes off under %s (%d damage)." % [_enemy_label(inst), hp_before - int(inst.hp)]
	if inst.hp == 0:
		_credit_kill(by, inst)
		_defeat_enemy(inst)
		line += " It falls."
	enemy_log.append(line)
	_mine_notes.append(line)

var _mine_notes: Array[String] = []   # mine lines since the last shove, for its message

func _restore_sapper(snap: Dictionary) -> void:
	sapper_used = int(snap.get("sapper_used", 0))
	breached.clear()
	for p in snap.get("breached", []):
		var t := _a2v(p)
		breached[t] = true
	_refresh_ground()
	if view != null:
		view.clear_mines()
	mines.clear()
	for m in snap.get("mines", []):
		var t := _a2v(m["at"])
		mines[t] = {"by": str(m["by"])}
		_draw_mine(t)

# ---------------------------------------------------------------------- mounts
#
# See the Mounts autoload. On the map: the Simurgh heals its rider and the allies beside them at the start of
# each turn; the Shadhavar pulls the nearest enemy a tile closer at the start of the enemy phase; the
# Karkadann's rider hits mounted foes as effective and gains charge damage (then is stuck); the Anzu's rider's
# hits unmake an enemy's weapon (see _apply_weapon_effect).

## Whether a Karkadann rider has moved far enough this turn for a charge.
func _charged(pid: String) -> bool:
	return int(move_cost.get(pid, 0)) >= int(Progression.param("charge_distance"))

func _riders(effect: String) -> Array:
	var out: Array = []
	for pid in unit_positions:
		if Progression.is_known_unit(pid) and Mounts.effect_of(pid) == effect:
			out.append(pid)
	return out

## Start of the player turn: a Simurgh rider and the allies beside them recover HP.
func _mount_turn_start() -> Array[String]:
	var lines: Array[String] = []
	var amount := int(Progression.param("mount_heal"))
	for rider in _riders("rider_heal"):
		var healed: Array[String] = []
		for pid in unit_positions:
			if pid != rider and _distance(unit_positions[pid], unit_positions[rider]) != 1:
				continue
			if _is_cargo(pid):
				continue
			var max_hp := int(defender_row_for(pid).get("hp", 0))
			var now := int(unit_hp.get(pid, 0))
			if now > 0 and now < max_hp:
				unit_hp[pid] = mini(max_hp, now + amount)
				healed.append(str(defender_row_for(pid).get("name", pid)))
		if not healed.is_empty():
			lines.append("The Simurgh restores %d HP to %s." % [amount, ", ".join(healed)])
	return lines

## Start of the enemy phase: each Shadhavar rider pulls the nearest enemy (never a boss) a tile closer.
func _mount_pull() -> Array[String]:
	var lines: Array[String] = []
	for rider in _riders("pull_foe"):
		var from_pos: Vector2i = unit_positions[rider]
		var nearest: Dictionary = {}
		var nearest_d := 999999
		for inst in enemies:
			if inst.defeated or inst.get("neutral", false) or inst.kind == "boss":
				continue
			var d := _distance(inst.pos, from_pos)
			if d < nearest_d:
				nearest_d = d
				nearest = inst
		if nearest.is_empty() or nearest_d < 2:
			continue
		var gap: Vector2i = from_pos - nearest.pos
		var dir := Vector2i(signi(gap.x), 0) if absi(gap.x) >= absi(gap.y) else Vector2i(0, signi(gap.y))
		var path := _push_path(nearest.pos, dir, 1, str(nearest.archetype.get("movement_type", "infantry")))
		if path["dest"] != nearest.pos:
			_enemy_move(nearest, path["dest"])
			lines.append("The Shadhavar's song drags the %s a tile closer." % nearest.archetype.get("name", "enemy"))
	return lines

# ------------------------------------------------------------ the Martyr and the Quartermaster
#
# The Martyr (Anselm). [V] Provoke: for the coming enemy phase every enemy that can reach the Martyr
# attacks the Martyr (those that cannot act as usual). Miracle, passive: once a map (miracle_per_map) a
# blow that would kill them leaves them at 1 HP. Resolve is an ability row (stands firmer when hurt).
#
# The Quartermaster (a guest, one per column). [Q] Supply: an adjacent roster ally swaps their weapon for
# the strongest one in the convoy they can wield, and the convoy takes the old one back.

func _provoke() -> void:
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or not Progression.can_provoke(pid):
		info_text = "%s has no Provoke action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	provoked_by = pid
	attacked_this_turn[pid] = true
	info_text = "%s stands and calls the enemy out: every foe that can reach %s will go for them this phase." % [unit.get("name"), unit.get("name")]
	_update_status_label()
	_update_forecast()

## Miracle: a Martyr who would die and has not yet spent it this map is left at 1 HP. True if it saved them.
func _miracle_saves(pid: String) -> bool:
	if _is_flashback():
		if not Flashback.free_pact(map_id, pid, miracle_used):      # F2: every pact answers once, free
			return false
		unit_hp[pid] = 1
		_miracle_notes.append("The pact answers: %s is left standing at 1 HP." % str(defender_row_for(pid).get("name", pid)))
		return true
	if not Progression.is_known_unit(pid) or not Progression.has_miracle(pid):
		return false
	if int(miracle_used.get(pid, 0)) >= Progression.miracle_limit():
		return false
	miracle_used[pid] = int(miracle_used.get(pid, 0)) + 1
	unit_hp[pid] = 1
	var name := str(defender_row_for(pid).get("name", pid))
	_miracle_notes.append("A miracle: %s is left standing at 1 HP." % name)
	return true

func _take_miracle_notes() -> Array[String]:
	var out: Array[String] = _miracle_notes.duplicate()
	_miracle_notes.clear()
	return out

## [Q]: the selected quartermaster offers Supply; the next arrow key (or a click on an adjacent ally) picks them.
func _begin_supply() -> void:
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _can_supply(pid):
		info_text = "%s has no Supply action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	_supply_mode = true
	info_text = "Supply: which ally? Arrow key or click an adjacent unit (any other key cancels)."

func _can_supply(pid: String) -> bool:
	return "supply" in (Progression.map_actions(pid) if Progression.is_known_unit(pid) else Defections.guest_actions(pid))

func _supply_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		_supply_toward(ARROW_DIRS[keycode])
	else:
		_supply_mode = false
		info_text = "Supply cancelled."

func _supply_click(tile: Vector2i) -> void:
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1)) if not units.is_empty() else Vector2i(-1, -1)
	if _distance(pos, tile) == 1:
		_supply_toward(tile - pos)
	else:
		_supply_mode = false
		info_text = "Supply cancelled."

func _supply_toward(dir: Vector2i) -> void:
	_supply_mode = false
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1) or attacked_this_turn.has(pid):
		return
	var who := _occupant(pos + dir)
	if not who.has("ally") or _is_cargo(who["ally"]) or Canon.find_by("units", "unit_id", who["ally"]) == null:
		info_text = "There is no one beside %s to supply." % unit.get("name")
		return
	var ally: String = who["ally"]
	var label := _occupant_label(who)
	var held := Equipment.equipped(ally)
	var held_might := int(Equipment.weapon_row(str(held.get("weapon_id", ""))).get("might", -1)) if not held.is_empty() else -1
	var convoy := Equipment.convoy()
	var best := -1
	var best_might := held_might
	for i in convoy.size():
		var row := Equipment.weapon_row(str(convoy[i]["weapon_id"]))
		if Equipment.can_wield(ally, str(convoy[i]["weapon_id"])) and int(row.get("might", 0)) > best_might:
			best = i
			best_might = int(row.get("might", 0))
	if best < 0:
		info_text = "Nothing in the convoy beats what %s carries." % label
		return
	var inv := Equipment.inventory(ally)
	var old_name := Provenance.name_of(held) if not held.is_empty() else ""
	if not held.is_empty():
		Equipment.store(ally, Equipment.equipped_index(ally))       # the old weapon goes back (to the end: the chosen index stays valid)
	elif inv.size() >= Equipment.INVENTORY_SIZE:
		info_text = "%s has no room to carry another weapon." % _cap(label)
		return
	var new_name := Provenance.name_of(convoy[best])
	Equipment.take(ally, best)
	Equipment.equip(ally, Equipment.inventory(ally).size() - 1)
	attacked_this_turn[pid] = true
	info_text = "%s hands %s the %s%s." % [unit.get("name"), label, new_name, " and takes back the %s" % old_name if old_name != "" else ""]
	_update_status_label()
	_update_forecast()

# ------------------------------------------------------------------- Chi Riposte
#
# [K] (Nick, 2026-12-22, story ledger Q294): the Avatar takes a defensive stance instead of acting. Until the next player
# turn, blows that land on them do riposte_take_pct more damage, and their answers do riposte_deal_pct more.

func can_riposte(unit: Dictionary) -> bool:
	return str(unit.get("punit_id", "")) == AVATAR_ID and _is_roster_unit(unit)

func take_riposte() -> bool:
	if units.is_empty() or map_won or map_lost:
		return false
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not can_riposte(unit):
		info_text = "Only the Avatar knows Chi Riposte."
		return false
	if not unit_positions.has(pid):
		return false
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return false
	if _weapon_for_unit(unit).is_empty():
		info_text = "%s has nothing to answer a blow with." % unit.get("name")
		return false
	riposte_stance[pid] = true
	attacked_this_turn[pid] = true
	info_text = "%s takes the Chi Riposte stance until your next turn: +%d%% damage taken, +%d%% damage in answer." % [
		unit.get("name"), int(Progression.param("riposte_take_pct")), int(Progression.param("riposte_deal_pct"))]
	_update_status_label()
	_update_forecast()
	return true

# ------------------------------------------------------------------------ Heal
#
# [H] (Nick, 2026-12-19, story ledger: "design a heal action for faith classes"). Any unit whose class has the faith
# art restores heal_base + its MAG to an adjacent wounded ally, never past max HP. It takes the healer's action and
# earns heal_exp. Enemy faith units heal too, on their phase (_enemy_try_heal). The numbers are canon's
# promotion_rules rows (heal_base, heal_exp, enemy_heal_below_pct).
# Far heal (Nick, 2026-12-22, ledger Q287: "a white magic equivalent of physic"): from far_heal_level, a roster healer
# may also pick a wounded ally up to far_heal_range tiles away, far_heal_uses times a battle, for far_heal_base + MAG.

## Whether a player unit can heal: its class has the faith art (roster units, by their current class), or, for a unit
## canon's units table doesn't hold (the prologue's roster, guests), its weapon art is faith. Cargo never heals.
func can_heal(unit: Dictionary) -> bool:
	var pid := str(unit.get("punit_id", ""))
	if pid == "" or _is_cargo(pid):
		return false
	if Canon.find_by("units", "unit_id", pid) != null:
		return Equipment.unit_arts(pid).has("faith")
	return str(unit.get("weapon_art", "")) == "faith"

## HP one heal restores, before the max-HP cap.
func heal_amount(mag: int) -> int:
	return int(Progression.param("heal_base")) + mag

## How many far heals this unit can still cast this battle: 0 below far_heal_level, and for anyone who can't heal.
func far_heals_left(unit: Dictionary) -> int:
	var pid := str(unit.get("punit_id", ""))
	if not can_heal(unit) or not _is_roster_unit(unit) or Progression.level(pid) < int(Progression.param("far_heal_level")):
		return 0
	return maxi(0, int(Progression.param("far_heal_uses")) - int(far_heals_used.get(pid, 0)))

func _begin_heal() -> void:
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not can_heal(unit):
		info_text = "%s has no faith to heal with." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	_heal_mode = true
	info_text = "Heal: which ally? Arrow key or click an adjacent unit (any other key cancels)."
	var far := far_heals_left(unit)
	if far > 0:
		info_text += " Or click an ally up to %d tiles away (%d left this battle)." % [int(Progression.param("far_heal_range")), far]

func _heal_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		heal_toward(ARROW_DIRS[keycode])
	else:
		_heal_mode = false
		info_text = "Heal cancelled."

func _heal_click(tile: Vector2i) -> void:
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1)) if not units.is_empty() else Vector2i(-1, -1)
	if _distance(pos, tile) == 1 or (_occupant(tile).has("ally") and tile != pos):
		heal_at(tile)
	else:
		_heal_mode = false
		info_text = "Heal cancelled."

## The selected unit heals the ally one step in `dir`. Public so the auto-player and tests can call it.
func heal_toward(dir: Vector2i) -> bool:
	if units.is_empty():
		_heal_mode = false
		return false
	return heal_at(unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1)) + dir)

## The selected unit heals the ally on `tile`: beside it, or further off with a far heal.
func heal_at(tile: Vector2i) -> bool:
	_heal_mode = false
	if units.is_empty() or map_won or map_lost:
		return false
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1) or attacked_this_turn.has(pid) or not can_heal(unit):
		return false
	var who := _occupant(tile)
	var far := _distance(pos, tile) > 1
	if not who.has("ally") or tile == pos:
		info_text = "There is no one %s to heal." % ("there" if far else "beside %s" % unit.get("name"))
		return false
	if far:
		if far_heals_left(unit) <= 0:
			info_text = "%s can only heal an ally close by%s." % [unit.get("name"), " now: no far heals are left this battle" if far_heals_used.has(pid) else ""]
			return false
		if _distance(pos, tile) > int(Progression.param("far_heal_range")):
			info_text = "That is too far to heal: %d tiles at most." % int(Progression.param("far_heal_range"))
			return false
	var ally: String = who["ally"]
	var label := _occupant_label(who)
	var max_hp := int(defender_row_for(ally).get("hp", 0))
	var now := int(unit_hp.get(ally, 0))
	if now <= 0 or now >= max_hp:
		info_text = "%s is not hurt." % _cap(label)
		return false
	var mag := int(unit.get("mag", 0))
	var gained := mini(max_hp, now + (int(Progression.param("far_heal_base")) + mag if far else heal_amount(mag))) - now
	unit_hp[ally] = now + gained
	if far:
		far_heals_used[pid] = int(far_heals_used.get(pid, 0)) + 1
	attacked_this_turn[pid] = true
	var lines: Array[String] = ["%s heals %s for %d HP%s." % [unit.get("name"), label, gained, " from afar (%d left)" % far_heals_left(unit) if far else ""]]
	lines.append_array(_award_heal_exp(unit, pid))
	info_text = " ".join(lines)
	_update_status_label()
	_update_forecast()
	return true

## A heal's EXP (heal_exp, with the unit's multipliers), and any level-ups. Roster units only, as with fights.
func _award_heal_exp(unit: Dictionary, pid: String) -> Array[String]:
	var lines: Array[String] = []
	if not _is_roster_unit(unit) or not Progression.is_known_unit(pid):
		return lines
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var amount := int(round(Progression.param("heal_exp") * Progression.exp_multiplier(pid)))
	var ups: Array = Progression.grant_exp(pid, amount, rng)
	lines.append("%s gains %d EXP." % [unit.get("name"), amount])
	for up in ups:
		lines.append(Progression.describe_levelup(unit.get("name"), up))
	if not ups.is_empty():
		var hp_gain := _apply_progression(unit, pid)
		unit_hp[pid] = int(unit_hp.get(pid, 0)) + maxi(0, hp_gain)
	return lines

## An enemy faith unit's turn spent healing: the most hurt ally it can stand beside, if one is below
## enemy_heal_below_pct of its max HP. Returns whether it healed (then it doesn't attack).
func _enemy_try_heal(inst: Dictionary, reach: Dictionary, occupied: Dictionary) -> bool:
	if str(inst.archetype.get("weapon_art", "")) != "faith":
		return false
	var below := float(Progression.param("enemy_heal_below_pct"))
	var target = null
	var target_pct := INF
	var target_dest: Vector2i = inst.pos
	for other in enemies:
		if other == inst or other.defeated or other.get("neutral", false) or int(other.hp) <= 0:
			continue
		var pct := 100.0 * int(other.hp) / maxi(1, int(other.max_hp))
		if pct >= below or pct >= target_pct:
			continue
		var dest := Vector2i(-1, -1)
		var cost := INF
		for t in reach:
			if (t != inst.pos and occupied.has(t)) or _distance(t, other.pos) != 1:
				continue
			if float(reach[t]) < cost:
				cost = float(reach[t])
				dest = t
		if dest == Vector2i(-1, -1):
			continue
		target = other
		target_pct = pct
		target_dest = dest
	if target == null:
		return false
	if target_dest != inst.pos:
		_enemy_move(inst, target_dest)
	var gained := mini(int(target.max_hp), int(target.hp) + heal_amount(int(_enemy_combatant(inst).get("mag", 0)))) - int(target.hp)
	target.hp = int(target.hp) + gained
	enemy_log.append("The %s heals the %s for %d HP." % [inst.archetype.get("name", "enemy"), target.archetype.get("name", "enemy"), gained])
	return true

# --------------------------------------------------------------------- the Skald
#
# Edda's class. [R] Refresh: an adjacent ally who has already moved or acted may move and act again.
# [X] Steal: lift an adjacent enemy's weapon into the convoy, leaving it unarmed (a boss holds its own
# fast); the chance rises with the Skald's speed over the enemy's, and a failed try puts the enemy on
# its guard (no second go). Each takes the Skald's action. The third part of her kit, the Epithet
# Aura, is passive (see _aura_for).

func _begin_skald(kind: String) -> void:
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var ok := _is_roster_unit(unit) and (Progression.can_refresh(pid) if kind == "refresh" else Progression.can_steal(pid))
	if not ok:
		info_text = "%s has no %s action." % [unit.get("name"), kind.capitalize()]
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	_skald_mode = kind
	info_text = "%s: which neighbour? Arrow key or click an adjacent %s (any other key cancels)." % [kind.capitalize(), "ally" if kind == "refresh" else "enemy"]

func _skald_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		_skald_toward(ARROW_DIRS[keycode])
	else:
		info_text = "%s cancelled." % _skald_mode.capitalize()
		_skald_mode = ""

func _skald_click(tile: Vector2i) -> void:
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1)) if not units.is_empty() else Vector2i(-1, -1)
	if _distance(pos, tile) == 1:
		_skald_toward(tile - pos)
	else:
		info_text = "%s cancelled." % _skald_mode.capitalize()
		_skald_mode = ""

func _skald_toward(dir: Vector2i) -> void:
	var kind := _skald_mode
	_skald_mode = ""
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1) or attacked_this_turn.has(pid):
		return
	var who := _occupant(pos + dir)
	if kind == "refresh":
		if not who.has("ally") or _is_cargo(who["ally"]):
			info_text = "There is no one beside %s to refresh." % unit.get("name")
			return
		var ally: String = who["ally"]
		if not (moved_this_turn.has(ally) or attacked_this_turn.has(ally)):
			info_text = "%s has not acted yet: there is nothing to refresh." % _occupant_label(who)
			return
		moved_this_turn.erase(ally)
		attacked_this_turn.erase(ally)
		riposte_stance.erase(ally)
		for i in units.size():
			_refresh_token_color(i)
		info_text = "%s sings %s's deeds back to life: %s may move and act again." % [unit.get("name"), _occupant_label(who), _occupant_label(who)]
	else:
		if not who.has("enemy"):
			info_text = "There is no enemy there to rob."
			return
		var inst: Dictionary = who["enemy"]
		var name := str(inst.archetype.get("name", "enemy"))
		if inst.kind == "boss":
			info_text = "The %s holds its weapon fast." % name
			return
		var weapon := _enemy_weapon(inst)
		if weapon.is_empty() or inst.get("wary", false):
			info_text = "The %s has %s." % [name, "nothing left to steal" if weapon.is_empty() else "its eye on %s now: it will not be robbed twice" % unit.get("name")]
			return
		var rng := rng_override
		if rng == null:
			rng = RandomNumberGenerator.new()
			rng.randomize()
		var chance := Progression.steal_chance(int(unit.get("spd", 0)), int(inst.archetype.get("spd", 0)))
		if rng.randi_range(1, 100) <= chance:
			inst["unarmed"] = true
			Equipment.convoy_add(str(weapon.get("weapon_id", "")))
			info_text = "%s lifts the %s from the %s (%d%%): it is unarmed, and the %s is in the convoy." % [unit.get("name"), weapon.get("name"), name, chance, weapon.get("name")]
		else:
			inst["wary"] = true
			info_text = "%s reaches for the %s's %s (%d%%) and is seen. It will not be robbed twice." % [unit.get("name"), name, weapon.get("name"), chance]
	attacked_this_turn[pid] = true
	_update_status_label()
	_update_forecast()

func _cap(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1)

## [B]: Hedron offers a bribe. Lists what each adjacent enemy would cost; the next
## arrow key (or a click) picks one, any other key cancels.
func _begin_bribe() -> void:
	if units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or not Progression.can_bribe(pid):
		info_text = "%s has no Bribe action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	if bribed_count >= Progression.bribe_limit():
		info_text = "%s has already bought off all he can on this map." % unit.get("name")
		return
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	var offers: Array[String] = []
	for n in _neighbors(pos):
		var who := _occupant(n)
		if who.has("enemy") and not who["enemy"].get("neutral", false):
			var inst: Dictionary = who["enemy"]
			var lvl := int(inst.archetype.get("level", 1))
			offers.append("%s: %s" % [_cap(_occupant_label(who)), "cannot be bought" if inst.kind == "boss" else "Lv %d, %d gold" % [lvl, Progression.bribe_cost(lvl)]])
	if offers.is_empty():
		info_text = "There is no enemy beside %s to bribe." % unit.get("name")
		return
	_bribe_mode = true
	info_text = "Bribe: which way? Arrow key or click an adjacent enemy (any other key cancels). %s. You have %d gold." % ["; ".join(offers), GameState.gold]

func _bribe_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		_bribe_toward(ARROW_DIRS[keycode])
	else:
		_bribe_mode = false
		info_text = "Bribe cancelled."

func _bribe_click(tile: Vector2i) -> void:
	if units.is_empty():
		_bribe_mode = false
		return
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1))
	if _distance(pos, tile) == 1:
		_bribe_toward(tile - pos)
	else:
		_bribe_mode = false
		info_text = "Bribe cancelled."

## The bribe itself: the adjacent enemy in `dir` is paid off. It costs gold
## (bribe_cost_base + bribe_cost_per_level x its level) and the unit's action;
## the enemy turns NEUTRAL for the rest of the map -- it stops acting, can't be
## attacked or captured, but still stands where it is (it blocks, and can still be
## shoved). It is neither a kill nor a capture, so it pays no income. Bosses can't
## be bought. Refusals (no gold, none left, a boss) cost nothing.
func _bribe_toward(dir: Vector2i) -> void:
	_bribe_mode = false
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or not Progression.can_bribe(pid):
		info_text = "%s has no Bribe action." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	if bribed_count >= Progression.bribe_limit():
		info_text = "%s has already bought off all he can on this map." % unit.get("name")
		return
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1):
		return
	var who := _occupant(pos + dir)
	if not who.has("enemy"):
		info_text = "There is nobody there to bribe."
		return
	var inst: Dictionary = who["enemy"]
	var label := _occupant_label(who)
	if inst.get("neutral", false):
		info_text = "%s has already been paid off." % _cap(label)
		return
	if inst.kind == "boss" or inst.has("recruit"):
		info_text = "%s cannot be bought." % _cap(label)
		return
	var cost := Progression.bribe_cost(int(inst.archetype.get("level", 1)))
	if GameState.gold < cost:
		info_text = "%s wants %d gold and you have %d." % [_cap(label), cost, GameState.gold]
		return
	GameState.gold -= cost
	bribed_count += 1
	inst["neutral"] = true
	if view != null:
		view.mark_enemy_neutral(inst)
	attacked_this_turn[pid] = true
	info_text = "%s presses a purse into the hand of %s (%d gold). It stands down for the rest of the map. %d gold left." % [unit.get("name"), label, cost, GameState.gold]
	_update_status_label()
	_update_forecast()

## [T]: the selected unit tries to talk an adjacent enemy down. Lists the odds for each
## adjacent enemy that will listen; the next arrow key (or a click) picks one, any other
## key cancels.
func _begin_talk() -> void:
	if units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or _is_flashback():
		info_text = "%s has no one to talk to here." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	var offers: Array[String] = []
	for n in _neighbors(pos):
		var who := _occupant(n)
		if who.has("enemy") and not who["enemy"].get("neutral", false):
			var inst: Dictionary = who["enemy"]
			if inst.has("recruit"):
				offers.append("%s: %s" % [_enemy_label(inst), "will listen" if inst["recruit_by"] == pid else "will only talk to %s" % _canon_name(inst["recruit_by"])])
			elif not Progression.can_talk_to(inst.archetype):
				offers.append("%s: nothing to say" % _cap(_occupant_label(who)))
			elif inst.get("talk_failed", false):
				offers.append("%s: has stopped listening" % _cap(_occupant_label(who)))
			else:
				offers.append("%s: %d%%" % [_cap(_occupant_label(who)), _talk_chance_for(unit, inst)])
	if offers.is_empty():
		info_text = "There is no enemy beside %s to talk to." % unit.get("name")
		return
	_talk_mode = true
	info_text = "Talk: which way? Arrow key or click an adjacent enemy (any other key cancels). %s." % "; ".join(offers)

func _talk_chance_for(unit: Dictionary, inst: Dictionary) -> int:
	return Progression.talk_chance(int(unit.get("lck", 0)), int(unit.get("level", 1)), inst.archetype)

func _talk_key(keycode: int) -> void:
	if ARROW_DIRS.has(keycode):
		_talk_toward(ARROW_DIRS[keycode])
	else:
		_talk_mode = false
		info_text = "Talk cancelled."

func _talk_click(tile: Vector2i) -> void:
	if units.is_empty():
		_talk_mode = false
		return
	var pos: Vector2i = unit_positions.get(units[selected_unit_index].get("punit_id", ""), Vector2i(-1, -1))
	if _distance(pos, tile) == 1:
		_talk_toward(tile - pos)
	else:
		_talk_mode = false
		info_text = "Talk cancelled."

## The attempt: a roll against talk_chance. A yielded enemy leaves the map unharmed (its
## talk_line says why) -- no kill, no drop, EXP as for a kill, a little income at the end --
## and the speaker earns the talk deed. A boss that yields still ends a 'defend' map. A
## failure costs the action and that enemy won't listen again this map. An enemy with
## nothing to say, or that has stopped listening, is refused for free.
func _talk_toward(dir: Vector2i) -> void:
	_talk_mode = false
	if units.is_empty() or map_won or map_lost:
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or _is_flashback():
		info_text = "%s has no one to talk to here." % unit.get("name")
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already acted this turn." % unit.get("name")
		return
	var pos: Vector2i = unit_positions.get(pid, Vector2i(-1, -1))
	if pos == Vector2i(-1, -1):
		return
	var who := _occupant(pos + dir)
	if not who.has("enemy") or who["enemy"].get("neutral", false):
		info_text = "There is nobody there to talk to."
		return
	var inst: Dictionary = who["enemy"]
	var label := _occupant_label(who)
	if inst.has("recruit"):
		_recruit(unit, inst)
		return
	if not Progression.can_talk_to(inst.archetype):
		info_text = "%s has nothing to say to %s." % [_cap(label), unit.get("name")]
		return
	if inst.get("talk_failed", false):
		info_text = "%s has stopped listening." % _cap(label)
		return
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var chance := _talk_chance_for(unit, inst)
	var roll := rng.randi_range(1, 100)
	attacked_this_turn[pid] = true
	fought_units[pid] = true
	if roll > chance:
		inst["talk_failed"] = true
		info_text = "%s tries to talk the %s down, but it will not hear it (%d%%)." % [unit.get("name"), inst.archetype.get("name"), chance]
		_update_status_label()
		_update_forecast()
		return
	inst.defeated = true
	inst["talked"] = true
	_remove_enemy_token(inst)
	var text := "%s talks the %s down (%d%%): \"%s\"" % [unit.get("name"), inst.archetype.get("name"), chance, inst.archetype.get("talk_line", "...")]
	var more := _award_exp(unit, inst, true, rng)
	more.append_array(_talk_deed(pid, unit.get("name")))
	text += "\n" + " ".join(more)
	_last_actor = pid
	_boss_resolved(inst, "yields")
	info_text = ("Victory. " if map_won else "") + text
	_update_status_label()
	_update_forecast()

# ------------------------------------------------------------------ recruits
#
# An encounter_spawns row with a recruit_unit_id is a person who starts on the other side. When recruit_by_id (one of
# the company) stands beside them and talks, they change sides on the spot: no roll, the same tile, the HP they had
# left, and they may act at once. See docs/design/RECRUIT_DESIGN.md.

## Whether this person is still out there to meet: not on a replay of a won map, and not once dead.
func _recruit_waits(unit_id: String) -> bool:
	return not _is_flashback() and not GameState.won_maps.has(map_id) and not Epilogue.is_dead(unit_id)

func _canon_name(unit_id: String) -> String:
	return str(_canon_row("units", "unit_id", unit_id).get("name", unit_id))

func _recruit(speaker: Dictionary, inst: Dictionary) -> void:
	var pid := str(speaker.get("punit_id", ""))
	if inst["recruit_by"] != pid:
		info_text = "%s will only talk to %s." % [_enemy_label(inst), _canon_name(inst["recruit_by"])]
		return
	attacked_this_turn[pid] = true
	inst.defeated = true
	inst["joined"] = true
	_remove_enemy_token(inst)
	var row := _roster_row(inst["recruit"])
	units.append(row)
	unit_positions[inst["recruit"]] = inst.pos
	unit_hp[inst["recruit"]] = clampi(int(inst.hp), 1, int(row.get("hp", 1)))
	if view != null:
		view.add_unit_token(row)
	_last_actor = pid
	info_text = "%s talks to %s. \"%s\"\n" % [speaker.get("name"), row["name"], inst.archetype.get("talk_line", "...")]
	if inst["recruit_reply"] != "":
		info_text += "%s: \"%s\"\n" % [row["name"], inst["recruit_reply"]]
	info_text += "%s joins the company." % row["name"]
	_update_status_label()
	_update_forecast()

## People who could have been talked round and were killed instead are dead for good, like anyone in the company.
func _note_recruit_falls() -> void:
	for inst in enemies:
		if inst.has("recruit") and inst.defeated and not inst.get("joined", false):
			Epilogue.note_fall(str(inst["recruit"]), map_id, {"type": "unknown"})

func _talk_deed(pid: String, unit_name: String) -> Array[String]:
	return _earn_deed(pid, "ep_talk", unit_name)

## One more capture for `pid`: announces the deed when it is earned, else how far along it is.
func _capture_deed(pid: String, unit_name: String) -> Array[String]:
	var lines := _earn_deed(pid, "ep_capture", unit_name)
	if lines.is_empty() and Progression.is_known_unit(pid) and not _is_flashback():
		var need := Progression.count_needed("ep_capture")
		var got := Progression.deed_count(pid, "ep_capture")
		if got < need:
			lines.append("%s has taken %d of %d captives." % [unit_name, got, need])
	return lines

## "Sigrun hits the Looter for 7 damage. The Looter counters, hitting Sigrun for
## 3 damage. ..." -- one sentence per strike, in the order they happened.
## Labels are as they read mid-sentence ("Sigrun", "the Looter").
func _describe_exchange(result: Dictionary, atk_label: String, def_label: String) -> String:
	var parts: Array[String] = []
	for s in result["strikes"]:
		var by_atk: bool = s["by"] == "atk"
		var subject: String = atk_label if by_atk else def_label
		var object: String = def_label if by_atk else atk_label
		subject = subject.substr(0, 1).to_upper() + subject.substr(1)
		var verb := "attacks" if by_atk else "counters"
		if not s["hit"]:
			parts.append("%s %s %s and misses." % [subject, verb, object])
		else:
			var crit := " CRITICAL HIT!" if s["crit"] else ""
			parts.append("%s %s %s for %d damage.%s" % [subject, "hits" if by_atk else "counters, hitting", object, s["damage"], crit])
		for pr in s.get("procs", []):
			var bearer: String = atk_label if pr["by"] == "atk" else def_label
			bearer = bearer.substr(0, 1).to_upper() + bearer.substr(1)
			parts.append("%s's %s %s." % [bearer, Patrons.gift_word(pr["side"]), _proc_text(pr)])
	return " ".join(parts)

## What a fired proc did, in a few words.
func _proc_text(pr: Dictionary) -> String:
	var amount := int(pr.get("amount", 0))
	match str(pr.get("kind", "")):
		"power": return "answers: +%d damage" % amount
		"focus": return "answers: the blow cannot miss"
		"echo": return "answers: a second blow follows"
		"ward": return "answers: %d damage turned aside" % amount
		"evade": return "answers: the blow misses"
		"mend": return "answers: %d HP recovered" % amount
		"miss": return "weighs: the blow goes wide"
		"recoil": return "weighs: %d damage to themselves" % amount
		"weak": return "weighs: -%d damage" % amount
		"expose": return "weighs: +%d damage taken" % amount
		"sap": return "weighs: %d more HP lost" % amount
		"jinx": return "weighs: the blow cannot miss"
	return "answers"

# ---------------------------------------------------------- forecast & targets

func _arts_of(unit: Dictionary) -> Array:
	if unit.has("arts"):
		return unit["arts"]
	var art = unit.get("weapon_art")   # prologue_roster rows have one art and no class
	return [art] if art != null and art != "" else []

## The weapon a player unit fights with: their class art's basic weapon, or a
## `weapon_id` on the unit (future equipment), but only if they are proficient
## in every art it requires. {} if they can't wield it.
func _weapon_for_unit(unit: Dictionary) -> Dictionary:
	var wid: String = unit.get("weapon_id", "")
	if wid == "" and _is_roster_unit(unit):
		# a main-roster unit fights with whatever their inventory has equipped
		var equipped := Equipment.equipped(unit.get("punit_id", ""))
		return weapons_by_id.get(equipped["weapon_id"], {}) if not equipped.is_empty() else {}
	var art = unit.get("weapon_art")   # null for the unarmed; prologue and test units use their art's basic weapon
	var weapon: Dictionary = {}
	if wid != "":
		weapon = weapons_by_id.get(wid, {})
	elif art != null and art != "":
		weapon = _weapon_for_art(art)
	if weapon.is_empty() or not Combat.can_wield(_arts_of(unit), weapon):
		return {}
	return weapon

## Copies a main unit's CURRENT stats, level and abilities (Progression) into
## its roster row, replacing the starting values from unit_base_stats. Also the
## way a level-up reaches the map. Returns the HP gained (for the live HP bar).
func _apply_progression(row: Dictionary, unit_id: String) -> int:
	Progression.ensure(unit_id)
	var old_hp := int(row.get("hp", 0))
	var stats := Progression.stats_for(unit_id)
	for s in Progression.STATS:
		row[s] = stats[s]
	row["level"] = Progression.level(unit_id)
	row["abilities"] = Progression.ability_effects(unit_id)
	return int(row["hp"]) - old_hp

## True for the 18 main units, whose weapons live in Equipment.
func _is_roster_unit(unit: Dictionary) -> bool:
	return Canon.find_by("units", "unit_id", unit.get("punit_id", "")) != null

## Uses left on the unit's equipped weapon; -1 (unlimited) for units whose
## weapon isn't tracked (prologue and test units, or a weapon_id override).
func _uses_of(unit: Dictionary) -> int:
	if unit.get("weapon_id", "") != "" or not _is_roster_unit(unit):
		return -1
	var equipped := Equipment.equipped(unit.get("punit_id", ""))
	return int(equipped["uses"]) if not equipped.is_empty() and not Equipment.is_unbreakable(equipped["weapon_id"]) else -1

## Charges `strikes` uses to the unit's weapon; returns " X's Y breaks!" if that
## broke it, else "".
func _spend_uses(unit: Dictionary, strikes: int) -> String:
	if strikes <= 0 or unit.get("weapon_id", "") != "" or not _is_roster_unit(unit):
		return ""
	var broke := Equipment.spend_use(unit.get("punit_id", ""), strikes)
	if broke.is_empty():
		return ""
	var next := Equipment.equipped(unit.get("punit_id", ""))
	var tail := " They switch to the %s." % Equipment.weapon_name(next["weapon_id"]) if not next.is_empty() else " They have nothing left to fight with."
	return " %s's %s breaks!%s" % [unit.get("name"), broke["name"], tail]

## An enemy's weapon: its archetype's weapon_id when set (overlap weapons),
## else the weapon_art/weapon_tier pattern. Enemies are proficient by definition.
func _enemy_weapon(inst: Dictionary) -> Dictionary:
	if inst.get("unarmed", false):
		return {}          # unmade by an Anzu Edge: broken means unarmed, not dead
	var arch: Dictionary = inst.archetype
	var wid = arch.get("weapon_id")
	if wid == null or wid == "":
		wid = "wpn_%s_%s" % [arch.get("weapon_art", ""), arch.get("weapon_tier", "")]
	return weapons_by_id.get(wid, {})

func _distance(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

## A player unit's combat stats plus whatever its best nearby partner adds.
func _combatant_for_unit(pid: String) -> Dictionary:
	var row: Dictionary = {}
	for u in units:
		if u.get("punit_id", "") == pid:
			row = u
			break
	var c: Dictionary = row.duplicate()
	c["cur_hp"] = int(unit_hp.get(pid, 0))     # for the abilities' HP conditions
	c["max_hp"] = int(row.get("hp", 0))
	c.merge(Supports.combat_keys(Supports.best_partner(pid, unit_positions, chapter_route).get("effect", {})))
	if riposte_stance.has(pid):
		c["take_pct"] = int(Progression.param("riposte_take_pct"))
		c["deal_pct"] = int(Progression.param("riposte_deal_pct"))
	if Mounts.effect_of(pid) == "charge":
		c["mount_effective_vs"] = ["riding"]               # the Karkadann: strong against the mounted
		if _charged(pid):
			c["charge_dmg"] = int(Progression.param("charge_bonus"))
	var aura := _aura_for(pid)
	if aura > 0:
		c["sup_hit"] = int(c.get("sup_hit", 0)) + aura
		c["sup_avoid"] = int(c.get("sup_avoid", 0)) + aura
	if unit_positions.has(pid) and _marked(unit_positions[pid]):
		c = Huma.boost(c)
	if not _is_flashback() and Progression.is_known_unit(pid):
		var form: String = str(morphs[pid]["side"]) if morphs.has(pid) else ""
		c["procs"] = Patrons.procs_for_unit(pid, form)           # born under a patron's five days: a blessing and a curse
		if form != "":
			c = Patrons.form_boost(c, form)                      # and, in a patron's form, stronger for it
	var day := Almanac.unit_bonus(pid, _day_chapter())       # the day's sign is theirs
	if day > 0:
		c["sup_hit"] = int(c.get("sup_hit", 0)) + day
		c["sup_avoid"] = int(c.get("sup_avoid", 0)) + day
	return c

## The chapter whose calendar governs this map's day ("" on the prologue, which keeps none).
func _day_chapter() -> String:
	return "" if _is_flashback() else _chapter_id()

## An enemy's combat stats: its archetype, plus the Huma's mark if it stands in the shadow.
func _enemy_combatant(inst: Dictionary) -> Dictionary:
	var c: Dictionary = inst.archetype.duplicate()
	if _marked(inst.pos):
		c = Huma.boost(c)
	c["max_hp"] = int(inst.max_hp)
	if not _is_flashback():
		c["procs"] = Patrons.procs_for_enemy(inst.archetype, _enemy_key(inst))
	if inst.archetype.get("named_id") != null:
		var day := Almanac.named_bonus(str(inst.archetype["named_id"]), _day_chapter())
		if day > 0:
			c["sup_hit"] = int(c.get("sup_hit", 0)) + day
			c["sup_avoid"] = int(c.get("sup_avoid", 0)) + day
	return c

# ----------------------------------------------------------------- the Morph gamble
#
# [G]: the selected unit asks its patron for a form (Patrons.can_morph says who may). The patron may refuse; if it answers, the
# form holds morph_turns player turns, and a bearer who does not still hold it when the battle ends dies for good.

func _morph() -> void:
	if units.is_empty() or map_won or map_lost or _is_flashback():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var uname: String = unit.get("name", pid)
	if not _is_roster_unit(unit) or not unit_positions.has(pid):
		return
	if morphs.has(pid):
		info_text = "%s already holds the form." % uname
		return
	if morph_tried.has(pid):
		info_text = "%s has gambled once this battle; the patron will not be asked again." % uname
		return
	var ok := Patrons.can_morph(pid)
	if not ok["ok"]:
		info_text = "%s cannot ask: %s." % [uname, ok["reason"]]
		return
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	morph_tried[pid] = true
	var chance := Patrons.morph_chance(pid)
	if rng.randi_range(1, 100) > chance:
		var hurt := mini(int(Progression.param("morph_fail_damage")), maxi(0, int(unit_hp.get(pid, 0)) - 1))
		unit_hp[pid] = int(unit_hp.get(pid, 0)) - hurt
		info_text = "%s asks, at %d%%, and the patron does not answer. %d HP is the price; there is no second asking this battle." % [uname, chance, hurt]
	else:
		morphs[pid] = {"side": ok["side"], "left": int(Progression.param("morph_turns"))}
		info_text = "%s asks, at %d%%, and is answered: %s. It holds %d turns, and only the end of the battle lets go of it. Be still in it when the battle ends, or the patron collects." % [
			uname, chance, Patrons.form_word(ok["side"]), int(Progression.param("morph_turns"))]
		_refresh_token_color(selected_unit_index)
	_update_status_label()
	_update_forecast()

## At the start of each player turn: every form holds one turn fewer, and one that has run out before the battle is over takes its
## bearer with it. Returns the lines to show.
func _morph_turn_start() -> Array[String]:
	var lines: Array[String] = []
	for pid in morphs.keys():
		morphs[pid]["left"] = int(morphs[pid]["left"]) - 1
		var uname: String = str(defender_row_for(pid).get("name", pid))
		if int(morphs[pid]["left"]) <= 0 and not map_won and not _defend_win_due():
			var side: String = morphs[pid]["side"]
			_kill_unit(pid, {"type": "hazard", "id": "patron", "own_action": false})
			lines.append("%s's form has run out before the battle is over, and the patron collects. " % uname + (Epilogue.fall_line(pid, uname, map_id) if Epilogue.retires(pid) or not Epilogue.falls_last(map_id) else "They are gone for good."))
			morphs.erase(pid)
			_check_defeat()
		else:
			lines.append("%s's form holds %d more turn%s." % [uname, int(morphs[pid]["left"]), "" if int(morphs[pid]["left"]) == 1 else "s"])
	return lines

## The battle is won: whoever still holds a form kept the bargain, and is pulled toward its side for good.
func _settle_morphs() -> Array[String]:
	var lines: Array[String] = []
	for pid in morphs.keys():
		var side: String = morphs[pid]["side"]
		Patrons.add_pull(pid, side)
		lines.append("%s ended the battle in %s, and the patron lets go: they are drawn further toward the %s." % [str(defender_row_for(pid).get("name", pid)), Patrons.form_word(side), Patrons.holder_word(side)])
	morphs.clear()
	return lines

## What tells two enemies of one archetype apart for their births: where they came from.
func _enemy_key(inst: Dictionary) -> String:
	return "%s#%s" % [str(inst.get("spawn_id", "")), str(inst.get("inst_id", ""))]

## Whether a tile lies in the Huma's shadow this turn (only on the maps it drifts over).
func _marked(pos: Vector2i) -> bool:
	return not grid.is_empty() and Huma.covers(pos, map_id, turn, grid[0].length(), grid.size())

## The player units the shadow lies over, for the enemies to prefer.
func _marked_pids() -> Array:
	var out: Array = []
	for pid in unit_positions:
		if _marked(unit_positions[pid]):
			out.append(pid)
	return out

## Draws (or clears) the shadow over the map; called at the start and again every turn.
func _draw_shadow() -> void:
	if view != null:
		view.show_shadow(Huma.tiles(map_id, turn, grid[0].length(), grid.size()))

## The hit/avoid the Epithet Aura gives `pid` right now: the strongest of the Skalds on the map
## who are alive and within aura_radius of it (auras do not stack), by the deeds `pid` has earned.
func _aura_for(pid: String) -> int:
	if _is_flashback() or not unit_positions.has(pid) or not Progression.is_known_unit(pid):
		return 0
	var here: Vector2i = unit_positions[pid]
	for other in unit_positions:
		if Progression.is_known_unit(other) and Progression.has_epithet_aura(other) and _distance(unit_positions[other], here) <= Progression.aura_radius():
			return Progression.aura_bonus(Progression.earned_deed_count(pid))
	return 0

## Everything the forecast panel and an exchange need for `unit` attacking `inst`.
func _forecast_info(unit: Dictionary, inst: Dictionary) -> Dictionary:
	var pid: String = unit.get("punit_id", "")
	var weapon := _weapon_for_unit(unit)
	var def_weapon := _enemy_weapon(inst)
	var attacker := _combatant_for_unit(pid)
	var defender: Dictionary = _enemy_combatant(inst)
	var distance := _distance(unit_positions[pid], inst.pos)
	var support := Supports.best_partner(pid, unit_positions, chapter_route)
	return {
		"attacker": attacker, "defender": defender, "weapon": weapon, "def_weapon": def_weapon,
		"distance": distance, "support": support, "support_text": _support_line(support),
		"capture_text": _capture_text(pid, inst),
		"patron_text": _patron_forecast(attacker, defender),
		"effect_text": Forge.effect_text(weapon),
		"atk": {"name": unit.get("name"), "weapon": _weapon_label(weapon, _uses_of(unit)), "uses": _uses_of(unit),
			"level": unit.get("level", -1),
			"hp": int(unit_hp.get(pid, 0)), "max_hp": int(unit.get("hp", 0))},
		"def": {"name": inst.archetype.get("name"), "weapon": def_weapon.get("name", "none"), "hp": int(inst.hp), "max_hp": int(inst.max_hp),
			"level": int(inst.archetype.get("level", -1))},
		"forecast": Combat.forecast(attacker, defender, weapon, def_weapon, distance),
	}

## Whether this enemy can be taken now: Progression's rule, plus the Named refusing once they have heard of a kill.
func _capture_gate(inst: Dictionary) -> Dictionary:
	if inst.has("recruit"):
		return {"ok": false, "reason": "someone here could talk to them instead"}
	var named = inst.archetype.get("named_id")
	var check := Progression.capture_check(int(inst.hp), int(inst.max_hp), inst.kind == "boss", named != null)
	if check["ok"] and named != null and not _is_flashback() and Forge.named_wary():
		return {"ok": false, "reason": Forge.wary_reason()}
	return check

## The forecast's patron line: each side's favour and burden as odds ("" if neither has any).
func _patron_forecast(attacker: Dictionary, defender: Dictionary) -> String:
	var mine := Patrons.proc_summary(attacker.get("procs", []))
	var theirs := Patrons.proc_summary(defender.get("procs", []))
	if mine == "" and theirs == "":
		return ""
	return "Yours: %s.  Theirs: %s." % [mine if mine != "" else "none", theirs if theirs != "" else "none"]

## The forecast panel's Capture line for a unit that has the action: "" for one
## that doesn't, otherwise whether this enemy can be taken now, and why not.
func _capture_text(pid: String, inst: Dictionary) -> String:
	if not Progression.can_capture(pid):
		return ""
	var check := _capture_gate(inst)
	if not check["ok"]:
		return "Capture: %s." % check["reason"]
	return "Capture ready: no kill, no drop, +%d gold ransom." % int(Progression.param("income_per_capture"))

## "Iron Sword (45)" while the weapon's uses are tracked, else just its name.
func _weapon_label(weapon: Dictionary, uses: int) -> String:
	var wname: String = weapon.get("name", "none")
	return "%s (%d)" % [wname, uses] if uses >= 0 and not weapon.is_empty() else wname

## Living enemies the weapon can reach from `pos`, nearest first (ties by id).
func _enemies_in_range(pos: Vector2i, weapon: Dictionary) -> Array:
	var range_min := int(weapon.get("range_min", 1))
	var range_max := int(weapon.get("range_max", 1))
	var found: Array = []
	for inst in enemies:
		if inst.defeated or inst.get("neutral", false):
			continue
		var d := _distance(pos, inst.pos)
		if d >= range_min and d <= range_max:
			found.append(inst)
	found.sort_custom(func(a, b):
		var da := _distance(pos, a.pos)
		var db := _distance(pos, b.pos)
		return da < db if da != db else str(a.inst_id) < str(b.inst_id)
	)
	return found

## The enemy an attack will hit: the one the forecast shows, else the nearest.
func _current_target(pos: Vector2i, weapon: Dictionary) -> Dictionary:
	var in_range := _enemies_in_range(pos, weapon)
	if in_range.is_empty():
		return {}
	if _target_idx < _targets.size() and in_range.has(_targets[_target_idx]):
		return _targets[_target_idx]
	return in_range[0]

func _update_forecast() -> void:
	_refresh_reach()
	if view == null:
		return
	view.show_forecast({})
	if map_won or map_lost or units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not unit_positions.has(pid) or attacked_this_turn.has(pid):
		return
	var weapon := _weapon_for_unit(unit)
	if weapon.is_empty():
		return
	var previous: Dictionary = _targets[_target_idx] if _target_idx < _targets.size() else {}
	_targets = _enemies_in_range(unit_positions[pid], weapon)
	if _targets.is_empty():
		return
	_target_idx = maxi(0, _targets.find(previous))
	view.show_forecast(_forecast_info(unit, _targets[_target_idx]))

## [E]: a free action -- swap to the next weapon the selected unit can wield.
## Not once they have attacked this turn.
func _cycle_weapon() -> void:
	if units.is_empty():
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit):
		return
	if attacked_this_turn.has(pid):
		info_text = "%s has already attacked this turn." % unit.get("name")
		return
	var now := Equipment.cycle(pid)
	if now.is_empty():
		info_text = "%s has no other weapon they can use." % unit.get("name")
		return
	info_text = "%s equips the %s." % [unit.get("name"), Equipment.describe(now)]
	_update_forecast()

func _cycle_target() -> void:
	if _targets.size() > 1:
		_target_idx = (_target_idx + 1) % _targets.size()
		_update_forecast()

## Clicking an enemy standing in range makes it the forecast target.
func _try_target_click(pos: Vector2i) -> bool:
	for i in _targets.size():
		if _targets[i].pos == pos:
			_target_idx = i
			_update_forecast()
			return true
	return false

## An enemy is defeated: off the map, and a boss falling ends a 'defend' map.
## Returns the name of the weapon it dropped into the convoy ("" if none).
func _defeat_enemy(inst: Dictionary) -> String:
	inst.defeated = true
	_remove_enemy_token(inst)
	var drop := "" if inst.get("unarmed", false) else Equipment.claim_drop(str(inst.get("spawn_id", "")), inst.get("drop"))   # an unarmed foe has nothing to drop
	var material := _named_material(inst, "killed")
	if material != "":
		_material_notes.append(material)
	if inst.has("keepsake"):
		_material_notes.append("%s drops a %s." % [_cap(_enemy_label(inst)), inst["keepsake"]])
	if inst.has("defector"):
		var gone := Defections.on_lieutenant_down(str(inst["defector"]), "killed")
		if gone != "":
			_material_notes.append(gone)
	_boss_resolved(inst, "falls")
	return drop

## A Named creature's stand-in has fallen (`how` is "killed" or "captured"): the beast
## material it yields, as a line ("" if it yields none, or already did).
func _named_material(inst: Dictionary, how: String) -> String:
	if _is_flashback() or inst.archetype.get("named_id") == null:
		return ""
	return Forge.on_named_defeated(str(inst.archetype.get("enemy_id", "")), how)

## Lines about materials taken since the last call (a kill happens deep inside an exchange).
func _take_material_notes() -> Array[String]:
	var out: Array[String] = _material_notes.duplicate()
	_material_notes.clear()
	return out

## A boss leaving the fight, however it ends (falls, yields), wins a 'defend' map, and a 'retrieve' map it guards.
func _boss_resolved(inst: Dictionary, how: String) -> void:
	if inst.kind == "boss":
		_check_bosses_beaten()
	if inst.kind == "boss" and (map_row.get("objective_verb") == "defend" or _guardian_wins()) and not map_won:
		if _last_actor != "":
			_credit_objective(_last_actor)
		map_won = true
		status_text = "The %s %s. Threat neutralized." % [str(inst.archetype.get("name")).trim_prefix("The "), how]
		info_text = "Victory."

## Whether bringing down the guardian wins this 'retrieve' map: yes, unless maps.guardian_wins says no (chapter 34: the stone is what ends it).
func _guardian_wins() -> bool:
	return map_row.get("objective_verb") == "retrieve" and str(map_row.get("guardian_wins")) != "no"

func _bosses_left() -> int:
	return enemies.filter(func(e): return e.kind == "boss" and not e.defeated).size()

## A 'beat_bosses' map (Nick, 2026-12-31, for the nine kings; docs/design/DEMONS_ARC_DESIGN.md) is won when no boss is left on it, in any
## order and however each one left. Anyone else still standing doesn't matter.
func _check_bosses_beaten() -> void:
	if map_won or map_lost or map_row.get("objective_verb") != "beat_bosses" or _bosses_left() > 0:
		return
	if _last_actor != "":
		_credit_objective(_last_actor)
	map_won = true
	status_text = "ALL BEATEN. No boss is left on the field."
	info_text = "Victory."

# ------------------------------------------------------------------ enemy phase
#
# After each played turn every living enemy acts once, in spawn order:
#   - a boss holds its tile (it guards something) and strikes only what is in
#     reach from where it stands (on a 'retrieve' map, until its prize is taken);
#   - everyone else looks at every tile it can reach this turn and every player
#     unit it could hit from there, and takes the best trade (expected damage
#     dealt, plus a bonus for a kill, less half the expected counter damage --
#     so it prefers a matchup the triangle favours); if nothing is reachable
#     it walks toward the nearest unit.
# The attack is a full exchange: the unit counters if the enemy is inside its
# weapon range, and a side 4+ speed ahead follows up. Behaviours described in
# enemy_archetypes.behavior (fleeing, looting, converting) are not modelled.
# Units still don't block movement, but enemies never END a move on an
# occupied tile.

const KILL_BONUS := 1000.0
const COUNTER_WEIGHT := 0.5

func _enemy_phase() -> void:
	enemy_log.clear()
	_phase_targets.clear()
	_active_provoker = provoked_by          # a Provoke lasts exactly one enemy phase
	provoked_by = ""
	if not enemy_phase_enabled:
		_active_provoker = ""
		return
	enemy_log.append_array(_mount_pull())
	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for inst in enemies:
		if inst.defeated or inst.get("neutral", false) or map_won or map_lost:
			continue
		_enemy_act(inst, rng)
		_check_defeat()
	_active_provoker = ""
	enemy_log.append_array(_update_solo_holds())

## The live roster row for a player unit id ({} if none).
func defender_row_for(pid: String) -> Dictionary:
	for u in units:
		if u.get("punit_id", "") == pid:
			return u
	return {}

## Expected damage dealt minus the weighted expected damage taken, from a forecast.
func _exchange_score(fc: Dictionary, target_hp: int) -> float:
	var a: Dictionary = fc["atk"]
	var dealt: float = a["hit"] / 100.0 * a["damage"] * a["hits"]
	var taken := 0.0
	if not fc["def"].is_empty():
		var d: Dictionary = fc["def"]
		taken = d["hit"] / 100.0 * d["damage"] * d["hits"]
	var score := dealt - COUNTER_WEIGHT * taken
	if dealt >= target_hp:
		score += KILL_BONUS
	return score

## The best (tile, target) an enemy can attack from among `pids`: {"dest", "pid", "distance"}, or {}.
func _best_attack(attacker: Dictionary, weapon: Dictionary, reach: Dictionary, occupied: Dictionary, inst: Dictionary, pids: Array) -> Dictionary:
	var best := {}
	var best_score := -INF
	for dest in reach:
		if dest != inst.pos and occupied.has(dest):
			continue
		for pid in pids:
			var d := _distance(dest, unit_positions[pid])
			if d < int(weapon.get("range_min", 1)) or d > int(weapon.get("range_max", 1)):
				continue
			var defender := _combatant_for_unit(pid)
			var fc := Combat.forecast(attacker, defender, weapon, _weapon_for_unit(defender), d)
			var score := _exchange_score(fc, int(unit_hp.get(pid, 0))) - 0.01 * int(reach[dest])  # tie-break: shorter walk
			if score > best_score:
				best_score = score
				best = {"dest": dest, "pid": pid, "distance": d}
	return best

func _enemy_act(inst: Dictionary, rng: RandomNumberGenerator) -> void:
	if inst.has("recruit"):
		enemy_log.append("%s hesitates." % _cap(_enemy_label(inst)))       # hangs back, but strikes back if struck
		return
	if inst.has("run_to") and _loses_nerve(inst):
		_enemy_run_to(inst)
		return
	if not unit_positions.is_empty() and Progression.is_routing(inst.archetype, int(inst.hp), int(inst.max_hp), inst.kind == "boss"):
		_enemy_flee(inst)
		return
	var weapon := _enemy_weapon(inst)
	if weapon.is_empty() or unit_positions.is_empty():
		return
	var mtype: String = inst.archetype.get("movement_type", "infantry")
	var budget := 0 if inst.kind == "boss" and not retrieved else int(MOVEMENT_TYPE_DEFAULT_MOVE.get(mtype, 5))
	var reach := enemy_reach(inst, budget)
	var occupied := {}
	for pid in unit_positions:
		occupied[unit_positions[pid]] = true
	for other in enemies:
		if other != inst and not other.defeated:
			occupied[other.pos] = true
	var attacker: Dictionary = _enemy_combatant(inst)

	var best := {}
	if _active_provoker != "" and unit_positions.has(_active_provoker):
		best = _best_attack(attacker, weapon, reach, occupied, inst, [_active_provoker])   # a Provoke: the Martyr, if it can reach them
	if best.is_empty() and _enemy_try_heal(inst, reach, occupied):
		return                                                                              # a healer tends its own first
	if best.is_empty():
		var marked := _marked_pids()
		if not marked.is_empty():
			best = _best_attack(attacker, weapon, reach, occupied, inst, marked)       # the Huma's mark draws every enemy
	if best.is_empty() and _after_cargo():
		best = _best_attack(attacker, weapon, reach, occupied, inst, unit_positions.keys().filter(_is_cargo))
	if best.is_empty():
		best = _best_attack(attacker, weapon, reach, occupied, inst, unit_positions.keys())

	if best.is_empty():
		if budget > 0:
			_enemy_advance(inst, reach, occupied)
		return
	_enemy_move(inst, best["dest"])

	var pid: String = best["pid"]
	var defender := _combatant_for_unit(pid)
	var def_weapon := _weapon_for_unit(defender)
	var result := Combat.resolve_exchange(attacker, defender, weapon, def_weapon, best["distance"],
		rng, inst.hp, int(unit_hp.get(pid, 0)), -1, _uses_of(defender))
	var inst_hp_before: int = inst.hp
	inst.hp = int(result["atk_hp"])
	unit_hp[pid] = int(result["def_hp"])
	_phase_targets[pid] = true
	var uname: String = defender.get("name", pid)
	var ename: String = inst.archetype.get("name", "enemy")
	enemy_log.append(_describe_exchange(result, _enemy_label(inst), uname))
	# swap the result's sides: for the unit, "atk" strikes are the enemy's
	enemy_log.append_array(_note_exchange(pid, inst, {"strikes": result["strikes"], "enemy_attacked": true,
		"def_strikes": result["def_strikes"]}, inst_hp_before))
	var broke := _spend_uses(defender, int(result["def_strikes"]))
	if broke != "":
		enemy_log.append(broke.strip_edges())
	if int(unit_hp[pid]) > 0:
		enemy_log.append_array(_apply_weapon_effect(defender, def_weapon, inst, "def", result))
	if int(unit_hp[pid]) == 0 and not _miracle_saves(pid):
		_kill_unit(pid, _killer_of(inst, false, pid))
		enemy_log.append(Epilogue.fall_line(pid, uname, map_id))
	elif not _miracle_notes.is_empty():
		enemy_log.append_array(_take_miracle_notes())
	elif int(result["def_strikes"]) > 0:
		# the unit fought (countered): it earns EXP, though the log only shows level-ups
		enemy_log.append_array(_award_exp(defender_row_for(pid), inst, inst.hp == 0, rng, false))
	if inst.hp == 0:
		enemy_log.append("%s falls." % _cap(_enemy_label(inst)))
		_credit_kill(pid, inst)
		_last_actor = pid
		var drop := _defeat_enemy(inst)
		if drop != "":
			enemy_log.append("It drops a %s." % drop)
		enemy_log.append_array(_take_material_notes())

## A routed enemy (below its flee threshold) doesn't fight: it runs for the nearest edge
## it can reach, or failing that the tile farthest from every player unit. Reaching a
## map-edge tile takes it off the field for good (a dispersal, not a kill).
func _enemy_flee(inst: Dictionary) -> void:
	var mtype: String = inst.archetype.get("movement_type", "infantry")
	var reach := enemy_reach(inst, int(MOVEMENT_TYPE_DEFAULT_MOVE.get(mtype, 5)))
	var occupied := {}
	for pid in unit_positions:
		occupied[unit_positions[pid]] = true
	for other in enemies:
		if other != inst and not other.defeated:
			occupied[other.pos] = true
	var best: Vector2i = inst.pos
	var best_score := -INF
	for dest in reach:
		if dest != inst.pos and occupied.has(dest):
			continue
		var nearest := 999999
		for pid in unit_positions:
			nearest = mini(nearest, _distance(dest, unit_positions[pid]))
		var score := float(nearest) - 0.01 * float(reach[dest])
		if _on_map_edge(dest):
			score += 1000.0
		if score > best_score:
			best_score = score
			best = dest
	var ename: String = inst.archetype.get("name", "enemy")
	if _on_map_edge(best):
		_enemy_move(inst, best)
		enemy_log.append("The %s breaks and flees the field." % ename)
		enemy_log.append_array(_rout_off(inst))
	elif best != inst.pos:
		_enemy_move(inst, best)
		enemy_log.append("The %s breaks and runs." % ename)

## Someone who saves their own skin (encounter_spawns.runs_within, story ledger Q373) loses their nerve once hurt, or once
## the company is that many tiles away, and doesn't get it back.
func _loses_nerve(inst: Dictionary) -> bool:
	if not inst.get("running", false):
		var near: bool = unit_positions.keys().any(func(p): return _distance(unit_positions[p], inst.pos) <= int(inst["runs_within"]))
		inst["running"] = near or int(inst.hp) < int(inst.max_hp)
	return inst["running"]

## They stop fighting and make for one tile, a full move a turn. Reaching it, they have got away: no kill, no gold, and nothing dropped.
func _enemy_run_to(inst: Dictionary) -> void:
	var goal := _a2v(inst["run_to"])
	var mtype: String = inst.archetype.get("movement_type", "infantry")
	var reach := enemy_reach(inst, int(MOVEMENT_TYPE_DEFAULT_MOVE.get(mtype, 5)))
	var occupied := {}
	for pid in unit_positions:
		occupied[unit_positions[pid]] = true
	for other in enemies:
		if other != inst and not other.defeated:
			occupied[other.pos] = true
	var best: Vector2i = inst.pos
	for dest in reach:
		if not occupied.has(dest) and _distance(dest, goal) < _distance(best, goal):
			best = dest
	_enemy_move(inst, best)
	if inst.defeated:
		return                    # a mine on the way
	if best == goal:
		inst.defeated = true
		inst["got_away"] = true
		_remove_enemy_token(inst)
		enemy_log.append("%s gets away." % _cap(_enemy_label(inst)))
	else:
		enemy_log.append("%s runs for it." % _cap(_enemy_label(inst)))

## The map is won: what became of anyone the story keeps track of (encounter_spawns.outcome_flag). Still on the field counts
## as gone. Returns the lines to show.
func _settle_outcomes() -> Array[String]:
	var lines: Array[String] = []
	for inst in enemies:
		if not inst.has("outcome_flag"):
			continue
		if inst.has("recruit"):        # someone who could be talked round: settled without a word, a scene tells the rest
			GameState.set_flag(str(inst["outcome_flag"]), "talked" if inst.get("joined", false) else ("fell" if inst.defeated else "volunteers"))
			continue
		var caught: bool = inst.defeated and not inst.get("got_away", false)
		GameState.set_flag(str(inst["outcome_flag"]), "caught" if caught else "escaped")
		if not caught:
			lines.append("%s got away." % _cap(_enemy_label(inst)))
		elif inst.has("keepsake"):
			lines.append("You keep the %s." % inst["keepsake"])
	return lines

func _on_map_edge(pos: Vector2i) -> bool:
	return pos.x == 0 or pos.y == 0 or pos.y == grid.size() - 1 or pos.x == grid[0].length() - 1

## An enemy leaves the field unharmed-and-unkilled. Whoever dealt the blow that broke it
## gets a step toward the dispersal deed. Returns the lines to show.
func _rout_off(inst: Dictionary) -> Array[String]:
	inst.defeated = true
	inst["routed"] = true
	_remove_enemy_token(inst)
	_check_bosses_beaten()
	var lines: Array[String] = []
	var pid: String = str(inst.get("rout_blow", ""))
	if pid != "" and Progression.is_known_unit(pid) and not _is_flashback():
		var row = Canon.find_by("units", "unit_id", pid)
		var uname: String = str(row["name"]) if row != null else pid
		lines.append_array(_earn_deed(pid, "ep_dispersal", uname))
		if lines.is_empty():
			var need := Progression.count_needed("ep_dispersal")
			var got := Progression.deed_count(pid, "ep_dispersal")
			if got < need:
				lines.append("%s has routed %d of %d." % [uname, got, need])
	return lines

## No target within reach this turn: walk to the reachable free tile closest
## (by straight-line tiles) to the nearest player unit.
func _enemy_advance(inst: Dictionary, reach: Dictionary, occupied: Dictionary) -> void:
	if _after_cargo():
		_advance_on_cargo(inst, reach, occupied)
		return
	var best_dest: Vector2i = inst.pos
	var best_d := 999999
	for dest in reach:
		if dest != inst.pos and occupied.has(dest):
			continue
		for pid in unit_positions:
			var d := _distance(dest, unit_positions[pid])
			if d < best_d or (d == best_d and reach[dest] < reach.get(best_dest, 0)):
				best_d = d
				best_dest = dest
	_enemy_move(inst, best_dest)

## Whether this map's enemies want the cargo more than the company (maps.enemies_after = cargo), and some is still on the map.
## The grain road's bandits were hired to stop the wagons (story ledger Q366; Nick, 2027-01-01).
func _after_cargo() -> bool:
	return map_row.get("enemies_after") == "cargo" and _cargo_remaining() > 0

## The same walk, but toward the nearest cargo, by the road rather than as the crow flies (a river may lie between).
func _advance_on_cargo(inst: Dictionary, reach: Dictionary, occupied: Dictionary) -> void:
	var mtype: String = inst.archetype.get("movement_type", "infantry")
	var best_dest: Vector2i = inst.pos
	var best_d := 999999
	for pid in unit_positions:
		if not _is_cargo(pid):
			continue
		var road := _compute_reachable(unit_positions[pid], 999, mtype)
		for dest in reach:
			if dest != inst.pos and occupied.has(dest):
				continue
			var d := int(road.get(dest, 999998))
			if d < best_d or (d == best_d and int(reach[dest]) < int(reach.get(best_dest, 0))):
				best_d = d
				best_dest = dest
	_enemy_move(inst, best_dest)

func _enemy_move(inst: Dictionary, dest: Vector2i) -> void:
	if dest == inst.pos:
		return
	inst.pos = dest
	if view != null:
		view.move_enemy_token(inst)
	_trip_mine(inst)

## One fight's EXP for a main unit that fought `inst`: the lines to show (EXP
## gained, then one per level reached). Applies the level-ups to the roster row
## and raises current HP by any HP gained. Prologue and test units earn nothing.
func _award_exp(unit: Dictionary, inst: Dictionary, killed: bool, rng: RandomNumberGenerator, show_exp: bool = true) -> Array[String]:
	var lines: Array[String] = []
	var pid: String = unit.get("punit_id", "")
	if not _is_roster_unit(unit) or not unit_positions.has(pid):
		return lines
	var res := Progression.award_fight(pid, int(inst.archetype.get("level", 1)), killed, rng)
	if show_exp:
		lines.append("%s gains %d EXP." % [unit.get("name"), res["exp"]])
	for up in res["levelups"]:
		lines.append(Progression.describe_levelup(unit.get("name"), up))
	if not res["levelups"].is_empty():
		var hp_gain := _apply_progression(unit, pid)
		unit_hp[pid] = int(unit_hp.get(pid, 0)) + maxi(0, hp_gain)
	return lines

# ------------------------------------------------------------------------ deeds
#
# Three of canon's epithets gate the paragon tier and are recordable now
# (epithets.tracked): the boss kill, the solo hold and the no-hit map. A deed is
# kept for the whole playthrough, so none can be missed; the first time a unit
# earns one the map says so. Capture, miasma, delivery, dispersal and talk need
# mechanics that don't exist yet.

## Records one deed for a main unit and returns the announcement lines (empty if
## it wasn't new, or the unit isn't a main-roster unit).
func _earn_deed(pid: String, epithet_id: String, unit_name: String, object: String = "") -> Array[String]:
	var out: Array[String] = []
	if _is_flashback() or not Progression.is_known_unit(pid):
		return out
	if Progression.record_deed(pid, epithet_id):
		Provenance.mark_equipped(pid, epithet_id, object)      # the deed is written on the blade in hand
		Deputy.on_deed(pid, epithet_id, map_id, _witnessed(pid))
		var row := Progression.epithet_row(epithet_id)
		out.append("%s earns a deed: %s ('%s')." % [unit_name, str(row.get("deed_category", epithet_id)).replace("_", " "), row.get("forge_vocab_token", "")])
	return out

## Bookkeeping after an exchange between player unit `pid` and enemy `inst`.
## Works on both player attacks (result as returned by resolve_exchange) and
## enemy attacks (flagged enemy_attacked, where "atk" strikes are the enemy's).
## Tracks who has been struck / has struck, remembers which units damaged the
## enemy, and awards the boss-kill deed for a lone killer. Returns announcements.
func _note_exchange(pid: String, inst: Dictionary, result: Dictionary, enemy_hp_before: int) -> Array[String]:
	var enemy_side := "atk" if result.get("enemy_attacked", false) else "def"
	var unit_side := "def" if enemy_side == "atk" else "atk"
	for s in result["strikes"]:
		if s["by"] == enemy_side and s["hit"] and int(s["damage"]) > 0:
			struck_units[pid] = true
	if int(result.get("%s_strikes" % unit_side, 0)) > 0:
		fought_units[pid] = true
	if not inst.has("hit_by"):
		inst["hit_by"] = {}
	var lines: Array[String] = []
	_note_damage(inst, pid, enemy_hp_before)
	if int(inst.hp) == 0 and inst.kind == "boss" and inst["hit_by"].size() == 1 and inst["hit_by"].has(pid):
		var uname: String = str(Canon.find_by("units", "unit_id", pid)["name"]) if Canon.find_by("units", "unit_id", pid) != null else pid
		var earned := _earn_deed(pid, "ep_bosskill", uname, Epilogue.quarry_name(inst.archetype))
		if not earned.is_empty():
			Epilogue.note_slain(pid, inst.archetype)
		lines.append_array(earned)
	return lines

## `pid` took `inst` from `hp_before` down to its current HP: it counts as having damaged
## the enemy, and if that blow is what took a flee-prone enemy (a levy) below its flee
## threshold, `pid` is the one who routed it -- the credit for the dispersal deed if it
## then runs from the field instead of being finished off.
func _note_damage(inst: Dictionary, pid: String, hp_before: int) -> void:
	if int(inst.hp) >= hp_before:
		return
	if not inst.has("hit_by"):
		inst["hit_by"] = {}
	inst["hit_by"][pid] = true
	var boss: bool = inst.kind == "boss"
	if not inst.has("rout_blow") and Progression.is_routing(inst.archetype, int(inst.hp), int(inst.max_hp), boss) \
			and not Progression.is_routing(inst.archetype, hp_before, int(inst.max_hp), boss):
		inst["rout_blow"] = pid

## At the end of an enemy phase: a unit that stood on the same tile, was attacked
## this phase, and has no other player unit within solo_hold_radius extends its
## run; anything else resets it. solo_hold_phases in a row earns the deed.
func _update_solo_holds() -> Array[String]:
	var lines: Array[String] = []
	var need := int(Progression.param("solo_hold_phases"))
	var radius := int(Progression.param("solo_hold_radius"))
	for pid in unit_positions.keys():
		var pos: Vector2i = unit_positions[pid]
		var alone := true
		for other in unit_positions:
			if other != pid and _distance(pos, unit_positions[other]) <= radius:
				alone = false
		if not (alone and _phase_targets.has(pid)):
			hold_streak.erase(pid)
			continue
		var run: Dictionary = hold_streak.get(pid, {})
		if run.get("tile", Vector2i(-1, -1)) == pos:
			run["phases"] = int(run["phases"]) + 1
		else:
			run = {"tile": pos, "phases": 1}
		hold_streak[pid] = run
		if int(run["phases"]) >= need:
			var row = Canon.find_by("units", "unit_id", pid)
			lines.append_array(_earn_deed(pid, "ep_solohold", str(row["name"]) if row != null else pid))
	return lines

## On a win: every surviving unit that fought and was never hit earns the
## no-hit-map deed. Returns the announcement lines.
func _no_hit_deeds() -> Array[String]:
	var lines: Array[String] = []
	for pid in unit_positions.keys():
		if fought_units.has(pid) and not struck_units.has(pid):
			var row = Canon.find_by("units", "unit_id", pid)
			lines.append_array(_earn_deed(pid, "ep_nohit", str(row["name"]) if row != null else pid))
	return lines

# ------------------------------------------------------------ mid-map saves
#
# A suspend / quick save (P / F5) snapshots the whole battle into GameState.battle: the
# turn, every unit's tile and HP, every enemy (with its flags: bribed, captured, routed...),
# the dens' wave counts, who has moved or acted, the deed telemetry, the cargo, and the
# support points earned so far -- plus a copy of the REST of the playthrough, so resuming
# rolls EXP, gold, drops and deeds back to that moment too (no taking a save back for the
# EXP). The snapshot is part of the ordinary save file, so it survives quitting and loading
# from any slot. It is cleared when the map is won, and kept if it is lost or left. The
# prologue (map_f00) can't be suspended. Battles are saved on the player's turn only.

const BATTLE_SAVE_VERSION := 1

func _v2a(v: Vector2i) -> Array:
	return [v.x, v.y]

func _a2v(a) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))

## The battle as plain data (arrays, dictionaries, numbers, strings -- JSON-safe).
func capture_state() -> Dictionary:
	var state := GameState.to_dict()
	state.erase("battle")
	var positions := {}
	for pid in unit_positions:
		positions[pid] = _v2a(unit_positions[pid])
	var hold := {}
	for pid in hold_streak:
		hold[pid] = {"tile": _v2a(hold_streak[pid]["tile"]), "phases": int(hold_streak[pid]["phases"])}
	var enemy_rows: Array = []
	for inst in enemies:
		var d: Dictionary = inst.duplicate(true)
		d.erase("token")
		d["pos"] = _v2a(inst.pos)
		enemy_rows.append(d)
	var den_rows: Array = []
	for den in dens:
		den_rows.append({"spawn_id": den.spawn_row.get("spawn_id", ""), "waves": int(den.waves_spawned)})
	var chapter = Canon.find_by("chapters", "chapter_id", _chapter_id())
	return {
		"version": BATTLE_SAVE_VERSION, "map_id": map_id, "title": str(map_row.get("title", map_id)),
		"location_id": str(chapter.get("location_id", "")) if chapter != null and chapter.get("location_id") != null else "",
		"turn": turn, "selected": selected_unit_index, "state": state, "supports": Supports.snapshot_map_points(),
		"positions": positions, "hp": unit_hp.duplicate(), "moved": moved_this_turn.duplicate(), "attacked": attacked_this_turn.duplicate(), "far_heals": far_heals_used.duplicate(), "riposte": riposte_stance.duplicate(),
		"struck": struck_units.duplicate(), "fought": fought_units.duplicate(), "hold": hold,
		"enemies": enemy_rows, "dens": den_rows, "enemy_log": enemy_log.duplicate(),
		"bribed": bribed_count, "charge_stuck": charge_stuck.duplicate(), "move_cost": move_cost.duplicate(), "morphs": morphs.duplicate(true), "morph_tried": morph_tried.duplicate(), "horses": horses_captured, "provoked": provoked_by, "miracle": miracle_used.keys(), "sapper_used": sapper_used, "breached": breached.keys().map(func(p): return _v2a(p)),
		"mines": mines.keys().map(func(p): return {"at": _v2a(p), "by": mines[p]["by"]}), "escaped": escaped_count, "retrieved": retrieved, "heads_spoken": heads_spoken.map(_v2a), "escaped_ids": escaped_ids.duplicate(), "delivered": delivered.duplicate(),
	}

## Whether a snapshot looks usable for this scene (right map, right version, the keys we read).
func _snapshot_ok(snap: Dictionary) -> bool:
	if snap.get("map_id", "") != map_id or int(snap.get("version", 0)) != BATTLE_SAVE_VERSION:
		return false
	for key in ["state", "positions", "hp", "enemies", "dens", "turn"]:
		if not snap.has(key):
			return false
	return typeof(snap["state"]) == TYPE_DICTIONARY and typeof(snap["positions"]) == TYPE_DICTIONARY and typeof(snap["enemies"]) == TYPE_ARRAY

## At load: if a suspended battle is for THIS map, roll the playthrough back to it and return
## it (the rest of _ready then builds the battle from it); a damaged one is dropped. {} when
## this is a fresh start.
func _take_suspension() -> Dictionary:
	if _is_flashback() or GameState.battle.is_empty() or GameState.battle.get("map_id", "") != map_id:
		return {}
	var snap: Dictionary = GameState.restore(GameState.battle.duplicate(true))
	if not _snapshot_ok(snap) or GameState.validate(snap["state"]) != "":
		GameState.battle = {}
		return {}
	GameState.from_dict(snap["state"])
	GameState.battle = snap
	return snap

func _restore_units(snap: Dictionary) -> void:
	unit_positions.clear()
	unit_hp.clear()
	for d in snap["enemies"]:
		if d.get("joined", false):
			units.append(_roster_row(str(d["recruit"])))        # changed sides before the battle was suspended
	var present := {}
	for u in units:
		present[u.get("punit_id", "")] = true
	for pid in snap["positions"]:
		if present.has(pid):
			unit_positions[pid] = _a2v(snap["positions"][pid])
			unit_hp[pid] = int(snap["hp"].get(pid, 0))

func _restore_enemies(snap: Dictionary) -> void:
	enemies.clear()
	dens.clear()
	for d in snap["enemies"]:
		var inst: Dictionary = (d as Dictionary).duplicate(true)
		inst["pos"] = _a2v(d["pos"])
		inst["hp"] = int(d["hp"])
		inst["max_hp"] = int(d["max_hp"])
		inst["token"] = {}
		enemies.append(inst)
		if not inst.defeated and view != null:
			view.add_enemy_token(inst)
	for den in snap["dens"]:
		for row in Canon.get_table("encounter_spawns"):
			if row["spawn_id"] == den["spawn_id"]:
				dens.append({"spawn_row": row, "waves_spawned": int(den["waves"])})
				break

func _restore_progress(snap: Dictionary) -> void:
	turn = int(snap["turn"])
	moved_this_turn = (snap.get("moved", {}) as Dictionary).duplicate()
	attacked_this_turn = (snap.get("attacked", {}) as Dictionary).duplicate()
	far_heals_used = (snap.get("far_heals", {}) as Dictionary).duplicate()
	riposte_stance = (snap.get("riposte", {}) as Dictionary).duplicate()
	struck_units = (snap.get("struck", {}) as Dictionary).duplicate()
	fought_units = (snap.get("fought", {}) as Dictionary).duplicate()
	hold_streak.clear()
	for pid in snap.get("hold", {}):
		hold_streak[pid] = {"tile": _a2v(snap["hold"][pid]["tile"]), "phases": int(snap["hold"][pid]["phases"])}
	bribed_count = int(snap.get("bribed", 0))
	_restore_sapper(snap)
	provoked_by = str(snap.get("provoked", ""))
	charge_stuck = (snap.get("charge_stuck", {}) as Dictionary).duplicate()
	move_cost = (snap.get("move_cost", {}) as Dictionary).duplicate()
	horses_captured = int(snap.get("horses", 0))
	morphs = (snap.get("morphs", {}) as Dictionary).duplicate(true)
	morph_tried = (snap.get("morph_tried", {}) as Dictionary).duplicate()
	miracle_used.clear()
	for pid in snap.get("miracle", []):
		miracle_used[str(pid)] = true
	escaped_count = int(snap.get("escaped", 0))
	retrieved = bool(snap.get("retrieved", false))
	escaped_ids.assign(snap.get("escaped_ids", []))
	heads_spoken.assign(snap.get("heads_spoken", []).map(_a2v))
	if view != null and not heads_spoken.is_empty():
		heads_spoken.map(view.mark_head_spoken)
		if door_open():
			view.open_door()
			_refresh_ground()
	delivered.clear()
	for id in snap.get("delivered", []):
		delivered.append(str(id))
	enemy_log.clear()
	for line in snap.get("enemy_log", []):
		enemy_log.append(str(line))
	Supports.restore_map_points(snap.get("supports", {}))
	for i in units.size():
		_refresh_token_color(i)

## The first unit index at or after `want` that is still on the map (0 if none are).
func _first_present_unit(want: int) -> int:
	for step in units.size():
		var idx := (want + step) % units.size()
		if unit_positions.has(units[idx].get("punit_id", "")):
			return idx
	return 0

## [P] / [F5]: writes the battle into GameState.battle (and the autosave slot). With
## `leave`, also returns to the overworld, where Enter resumes it. Refused in the
## prologue and once the map is over.
func suspend(leave: bool) -> void:
	if _is_flashback():
		info_text = "The prologue is a memory that can't be paused."
		return
	if str(map_row.get("template", "no")) == "yes":
		info_text = "A template map is a try-out from the gallery; it can't be suspended."
		return
	if map_won or map_lost or units.is_empty():
		return
	GameState.battle = capture_state()
	if GameState.battle["location_id"] != "":
		GameState.world_location = GameState.battle["location_id"]
	var saved := SaveGame.autosave()
	if not saved["ok"]:
		info_text = "The battle is saved in memory but the file couldn't be written: %s." % saved["error"]
		return
	if leave and suspend_leaves:
		get_tree().change_scene_to_file("res://scenes/overworld.tscn")
	else:
		info_text = "Battle saved at turn %d. P suspends and leaves; Escape leaves without saving more -- the overworld resumes from this save." % turn

# ----------------------------------------------------------- legendary weapons
#
# The forged weapons carry an on-hit special (weapons.effect):
#   heal_allies  every hit heals each ally standing beside the wielder (forge_heal HP)
#   unmake       every hit wears the foe's weapon down a step; at hits_to_unmake (a worn weapon
#                1, a silver one 4) it is gone and the foe is unarmed -- broken, not dead
#   pull         a hit foe that is not adjacent is dragged one tile toward the wielder (never
#                a boss); it can't be turned off

## The special of `weapon` after an exchange in which the wielder (`unit`) struck on `side`
## ("atk" when attacking, "def" when countering). Returns the lines to show.
func _apply_weapon_effect(unit: Dictionary, weapon: Dictionary, inst: Dictionary, side: String, result: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var effect = weapon.get("effect")
	var pid: String = unit.get("punit_id", "")
	if effect == null and side == "atk" and Mounts.effect_of(pid) == "unmake_touch":
		effect = "unmake"          # the Anzu's touch wears a weapon down whatever the rider swings
	if effect == null:
		return lines
	if str(effect) == "recoil" and int(result.get("%s_strikes" % side, 0)) > 0:
		# the price of the book: a little blood each time it is opened, never the last of it
		var cost := mini(int(Progression.param("recoil_damage")), maxi(0, int(unit_hp.get(pid, 0)) - 1))
		if cost > 0:
			unit_hp[pid] = int(unit_hp[pid]) - cost
			lines.append("The %s takes %d HP from %s." % [weapon.get("name", "book"), cost, unit.get("name")])
		return lines
	var hit := false
	var dealt := 0
	for st in result["strikes"]:
		if st["by"] == side and st["hit"]:
			hit = true
			dealt += int(st["damage"])
	if not hit:
		return lines
	var ename: String = inst.archetype.get("name", "enemy")
	var wname: String = weapon.get("name", "weapon")
	match str(effect):
		"renew", "drain":
			var max_hp_self := int(unit.get("hp", 0))
			var gain := int(Progression.param("renew_heal")) if str(effect) == "renew" else int(floor(dealt * Progression.param("drain_pct") / 100.0))
			var now_hp := int(unit_hp.get(pid, 0))
			var healed_by := mini(max_hp_self, now_hp + gain) - now_hp
			if healed_by > 0 and now_hp > 0:
				unit_hp[pid] = now_hp + healed_by
				lines.append("The %s restores %d HP to %s." % [wname, healed_by, unit.get("name")])
		"heal_allies":
			var healed := 0
			var amount := int(Progression.param("forge_heal"))
			for other in unit_positions:
				if other == pid or _is_cargo(other) or _distance(unit_positions[other], unit_positions[pid]) != 1:
					continue
				var max_hp := 0
				for u in units:
					if u.get("punit_id", "") == other:
						max_hp = int(u.get("hp", 0))
				var now := int(unit_hp.get(other, 0))
				if now > 0 and now < max_hp:
					unit_hp[other] = mini(max_hp, now + amount)
					healed += 1
			if healed > 0:
				lines.append("The %s heals %d ally%s beside %s." % [wname, healed, "" if healed == 1 else "s", unit.get("name")])
		"unmake":
			if int(inst.hp) > 0 and not inst.get("unarmed", false):
				var tier := str(_enemy_weapon(inst).get("tier", inst.archetype.get("weapon_tier", "basic")))
				var need := Forge.hits_to_unmake(tier)
				inst["wear"] = int(inst.get("wear", 0)) + 1
				if int(inst["wear"]) >= need:
					inst["unarmed"] = true
					lines.append("The %s unmakes %s's weapon: it is unarmed." % [wname, _enemy_label(inst)])
				else:
					lines.append("The %s wears %s's weapon down (%d of %d)." % [wname, _enemy_label(inst), int(inst["wear"]), need])
		"pull":
			if int(inst.hp) > 0 and inst.kind != "boss":
				var from: Vector2i = inst.pos
				var to: Vector2i = unit_positions[pid]
				var gap := to - from
				if absi(gap.x) + absi(gap.y) >= 2:
					var dir := Vector2i(signi(gap.x), 0) if absi(gap.x) >= absi(gap.y) else Vector2i(0, signi(gap.y))
					var path := _push_path(from, dir, 1, str(inst.archetype.get("movement_type", "infantry")))
					if path["dest"] != from:
						_enemy_move(inst, path["dest"])
						lines.append("The %s drags the %s a tile closer." % [wname, ename])
	return lines

# --------------------------------------------------------- the crown's ledger
#
# On main-story chapters the crown's surveyor watches from the camp -- the middle of the
# deploy row -- and a deputy candidate's deeds, kills and work on the objective are written
# into the ledger (Deputy autoload), worth more if done within the surveyor's radius.

func _place_surveyor() -> void:
	if _is_flashback() or units.is_empty():
		return
	var total := 0
	var counted := 0
	for u in units:
		if u.get("cargo", false) or u.get("deploy_col", -1) == null or int(u.get("deploy_col", -1)) < 0:
			continue
		total += int(u["deploy_col"])
		counted += 1
	if counted == 0:
		return
	surveyor_pos = Vector2i(total / counted, deploy_row if deploy_row >= 0 else int(units[0].get("deploy_row", deploy_row)))
	if Deputy.map_kind(map_id) != "writ":
		return
	if view != null:
		view.add_surveyor(surveyor_pos)

## Whether the unit is within the surveyor's radius of the camp right now.
func _witnessed(pid: String) -> bool:
	return surveyor_pos != Vector2i(-1, -1) and unit_positions.has(pid) \
		and _distance(unit_positions[pid], surveyor_pos) <= int(Progression.param("surveyor_radius"))

func _credit_kill(pid: String, inst: Dictionary = {}) -> void:
	if not _is_flashback() and Progression.is_known_unit(pid):
		Deputy.on_kill(pid, map_id, _witnessed(pid))
	if _is_flashback() and Flashback.has_rule(map_id, "clerk_ledger") and not inst.is_empty():
		var who := str(defender_row_for(pid).get("name", pid))
		_clerk_lines.append(Flashback.clerk_line(who, str(inst.archetype.get("name", "foe"))))      # F1: the clerk writes it down
		_clerk_counts[who] = int(_clerk_counts.get(who, 0)) + 1

func _credit_objective(pid: String) -> void:
	if not _is_flashback() and Progression.is_known_unit(pid):
		Deputy.on_objective(pid, map_id, _witnessed(pid))

# ----------------------------------------------------------- miasma and cargo
#
# Two more deeds. Miasma ("ends turn on miasma tiles 5+ times"): each main unit that
# ends the player turn standing on the terrain epithets.deed_terrain names counts one
# (before the hazard damage lands), and the deed is earned at count_needed. Delivery
# ("escorts a cargo unit to its goal"): see _deliver.

## At the end of the player turn: one more miasma turn for every main unit standing on
## miasma. Returns the lines to show (the deed, or how far along the unit is).
func _miasma_deeds() -> Array[String]:
	var lines: Array[String] = []
	var terrain_id := Progression.deed_terrain("ep_miasma")
	if terrain_id == "" or _is_flashback():
		return lines
	for pid in unit_positions.keys():
		if not Progression.is_known_unit(pid):
			continue
		var terrain = terrain_by_symbol.get(_effective_symbol(unit_positions[pid]))
		if terrain == null or terrain.get("terrain_id") != terrain_id:
			continue
		var row = Canon.find_by("units", "unit_id", pid)
		var uname: String = str(row["name"]) if row != null else pid
		var earned := _earn_deed(pid, "ep_miasma", uname)
		if not earned.is_empty():
			lines.append_array(earned)
		else:
			var need := Progression.count_needed("ep_miasma")
			var got := Progression.deed_count(pid, "ep_miasma")
			if got < need:
				lines.append("%s has ended %d of %d turns in the miasma." % [uname, got, need])
	return lines

func _cargo_needed() -> int:
	var n = map_row.get("cargo_needed")
	return int(n) if n != null else 0

func _is_cargo(pid: String) -> bool:
	for u in units:
		if u.get("punit_id", "") == pid:
			return bool(u.get("cargo", false))
	return false

## Whether this map's cargo is people (cargo_units.person): the screen then says civilians.
func _cargo_is_people() -> bool:
	return units.any(func(u): return bool(u.get("person", false)))

## The cargo whose death loses the map (cargo_units.must_survive), e.g. Orion on The Drowned March (ledger Q265).
func _must_survive() -> Array:
	return units.filter(func(u): return bool(u.get("must_survive", false)))

## maps.cargo_pay: the gold for 0, 1, 2... cargo units across ([] on most maps). The grain road's wagons (Nick, 2026-12-31, ledger
## Q492). A crown being one gold is a guess.
func _cargo_pay() -> Array:
	var pay = map_row.get("cargo_pay")
	return Array(str(pay).split("|", false)).map(func(p): return int(p)) if pay != null else []

## Whether every cargo unit still on the map has to cross before it is won: someone must survive, or each one across is paid for.
func _cargo_all_cross() -> bool:
	return not _must_survive().is_empty() or not _cargo_pay().is_empty()

## What is at stake, for the goal line: "3 saved: 2000 gold, 2: 1000, 1: nothing", from the most that can still be saved.
func _cargo_pay_text() -> String:
	var pay := _cargo_pay()
	var parts: Array[String] = []
	for n in range(delivered.size() + _cargo_remaining(), 0, -1):
		if n < delivered.size():
			break
		parts.append("%d%s: %s" % [n, " saved" if parts.is_empty() else "", "%d%s" % [pay[n], " gold" if parts.is_empty() else ""] if pay[n] > 0 else "nothing"])
	return ", ".join(parts)

## Whether the escort is finished. Where all must cross: whoever must survive is across, and nobody is left behind on the
## map. Otherwise maps.cargo_needed deliveries.
func _cargo_done() -> bool:
	var key := _must_survive()
	if not _cargo_all_cross():
		return delivered.size() >= _cargo_needed()
	return _cargo_remaining() == 0 and delivered.size() >= _cargo_needed() and key.all(func(u): return delivered.has(str(u["punit_id"])))

func _cargo_total() -> int:
	return units.filter(func(u): return bool(u.get("cargo", false))).size()

## Cargo units still on the map.
func _cargo_remaining() -> int:
	var n := 0
	for pid in unit_positions:
		if _is_cargo(pid):
			n += 1
	return n

## [W]: select the next cargo unit still on the map (the number keys only reach the first nine units).
func _select_next_cargo() -> void:
	var n := units.size()
	for step in range(1, n + 1):
		var idx := (selected_unit_index + step) % n
		var pid: String = units[idx].get("punit_id", "")
		if _is_cargo(pid) and unit_positions.has(pid):
			_select_unit(idx)
			return
	info_text = "There is no one left to escort." if _cargo_is_people() else "There is no cargo left on the map."

## A cargo unit reaches the goal: it leaves the map and counts as delivered. Every main unit
## that is alive and within delivery_radius of the goal at that moment has ESCORTED it and
## earns the delivery deed. Enough deliveries (maps.cargo_needed) win the map.
func _deliver(pid: String) -> void:
	var cargo_name := "The cargo"
	for u in units:
		if u.get("punit_id", "") == pid:
			cargo_name = str(u.get("name"))
	if view != null:
		view.remove_unit_token(pid)
	unit_positions.erase(pid)
	delivered.append(pid)
	var lines: Array[String] = []
	if _cargo_is_people():
		lines.append("%s is safe (%d of %d)." % [cargo_name, delivered.size(), _cargo_total()])
	else:
		lines.append("%s is delivered (%d of %d)." % [cargo_name, delivered.size(), _cargo_total() if _cargo_all_cross() else _cargo_needed()])
	var radius := int(Progression.param("delivery_radius"))
	for other in unit_positions.keys():
		if _is_cargo(other) or not Progression.is_known_unit(other) or _distance(unit_positions[other], escape_pos) > radius:
			continue
		var row = Canon.find_by("units", "unit_id", other)
		_credit_objective(other)
		lines.append_array(_earn_deed(other, "ep_delivery", str(row["name"]) if row != null else other))
	if _cargo_done() and not map_won:
		_win_escort(lines)
		return
	info_text = " ".join(lines)
	_update_status_label()

func _win_escort(lines: Array[String]) -> void:
	map_won = true
	if _cargo_is_people():
		status_text = "SAFE. %d of %d civilians reached the far side." % [delivered.size(), _cargo_total()]
	else:
		status_text = "DELIVERED. %d of %d reached the goal." % [delivered.size(), _cargo_total() if _cargo_all_cross() else _cargo_needed()]
	info_text = ("Victory. " + " ".join(lines)).strip_edges()

## Cargo lost: someone who must survive is dead, or the cargo still on the map plus what was delivered can no longer reach
## cargo_needed, the map is lost.
func _check_cargo_lost() -> void:
	if _cargo_needed() <= 0 or map_won or map_lost or units.is_empty():
		return
	for u in _must_survive():
		var pid := str(u["punit_id"])
		if not unit_positions.has(pid) and not delivered.has(pid):
			map_lost = true
			status_text = "DEFEAT. %s has died." % u["name"]
			info_text = "Defeat. Press Escape to leave."
			_update_forecast()
			return
	if delivered.size() + _cargo_remaining() < _cargo_needed():
		map_lost = true
		status_text = "DEFEAT. %s of the cargo is lost." % ("All" if _cargo_needed() == 1 and _cargo_total() > 1 else "Too much")
		info_text = "Defeat. Press Escape to leave."
		_update_forecast()

## A player unit leaves play (dead): token, position and all. `killer` is who did it, for the
## epilogue (see Epilogue.note_fall); a fall that is final once the map is won.
func _kill_unit(pid: String, killer: Dictionary = {"type": "unknown"}) -> void:
	morphs.erase(pid)
	Epilogue.note_fall(pid, map_id, killer)
	if view != null:
		view.remove_unit_token(pid)
	unit_positions.erase(pid)
	_check_cargo_lost()
	_check_avatar_fallen(pid)
	_check_retrieved()                       # the last one still to get out may be the one who fell
	if _is_cargo(pid) and _cargo_all_cross() and not map_won and not map_lost and _cargo_done():
		_win_escort([])                      # the last one still on the map fell after the others were across

## The Avatar's death is game over (Nick, 2026-12-19, story ledger Q177), except in the battle to protect the Enlightened One's
## ascension, chapter 35, where his death is game over instead (ledger Q179, Q244; he is in that map's must_live_ids).
const AVATAR_ID := "u_avatar"
const ASCENSION_MAP := "map_e35"

## maps.must_live_ids: company members whose death also loses this map, e.g. Brandt beside his son on The Drowned
## March (Nick, 2026-12-22, ledger Q264). If one isn't on the map, nothing changes.
func _must_live_ids() -> PackedStringArray:
	var ids = map_row.get("must_live_ids")
	return str(ids).split("|", false) if ids != null else PackedStringArray()

func _unit_name(pid: String) -> String:
	for u in units:
		if u.get("punit_id", "") == pid:
			return str(u.get("name", pid))
	return pid

func _check_avatar_fallen(pid: String) -> void:
	if map_won or map_lost or not ((pid == AVATAR_ID and map_id != ASCENSION_MAP) or _must_live_ids().has(pid)):
		return
	map_lost = true
	status_text = "DEFEAT. The Avatar has fallen." if pid == AVATAR_ID else "DEFEAT. %s has fallen." % _unit_name(pid)
	info_text = "Defeat. Press Escape to leave."
	_update_forecast()

## Who struck a unit down, for the epilogue: Epilogue.classify plus whether the unit died on its
## own action (a counter to its attack) and which enemy it was (for the weapon's fate).
func _killer_of(inst: Dictionary, own_action: bool, pid: String = "") -> Dictionary:
	var k := Epilogue.classify(inst, map_id)
	if pid != "" and unit_positions.has(pid) and _marked(unit_positions[pid]):
		k.merge(Huma.killer(), true)          # they fell in the Huma's shadow: the epilogue says so
	k["own_action"] = own_action
	k["enemy_idx"] = -1
	for i in enemies.size():
		if is_same(enemies[i], inst):
			k["enemy_idx"] = i
			break
	return k

## Each pending fall's weapon fate: retrieved if the one who did it was killed or captured by the
## end, otherwise left where it fell (see Epilogue.fate_for). A routed or talked-down killer keeps it.
func _death_fates() -> Dictionary:
	var out := {}
	var pending: Dictionary = GameState.epilogue.get("pending", {})
	for uid in pending:
		var rec: Dictionary = pending[uid]
		var idx := int(rec.get("enemy_idx", -1))
		var holds := true
		if idx >= 0 and idx < enemies.size():
			var e: Dictionary = enemies[idx]
			holds = not e.defeated or e.get("routed", false) or e.get("talked", false)
		out[uid] = Epilogue.fate_for(rec, holds)
	return out

## With every player unit gone no win is possible. Units that escaped no
## longer count as on the map, so this also ends a map where too few escaped.
func _check_defeat() -> void:
	if map_won or map_lost or units.is_empty() or not unit_positions.is_empty():
		return
	map_lost = true
	if _is_flashback() and Flashback.has_rule(map_id, "falls"):
		Flashback.on_fallen(false)           # losing is the ending of this memory: it counts as played
		GameState.won_maps[map_id] = true
		SaveGame.autosave()
		status_text = "THE COURT FALLS."
		info_text = "No one is left. The memory ends. Press Escape to leave."
		_update_forecast()
		return
	status_text = "DEFEAT. No units are left on the map."
	info_text = "Defeat. Press Escape to leave."
	_update_forecast()

## " (Support with Maren, rank B: +5 hit/avoid, +1 crit/dodge)" when a partner's
## support applied to this attack, else "".
## "Support with Maren, rank B: +5 hit/avoid, +1 crit/dodge" for the forecast panel.
func _support_line(support: Dictionary) -> String:
	return _support_note(support).strip_edges().trim_prefix("(").trim_suffix(")")

func _support_note(support: Dictionary) -> String:
	if support.is_empty() or Supports.effect_text(support["effect"]) == "":
		return ""
	var row = Canon.find_by("units", "unit_id", support["partner"])
	var partner_name: String = row["name"] if row != null else support["partner"]
	return " (Support with %s, rank %s: %s)" % [partner_name, support["rank"], Supports.effect_text(support["effect"])]

func _nearest_enemy_in_range(pos: Vector2i, weapon: Dictionary) -> Dictionary:
	var range_min := int(weapon.get("range_min", 1))
	var range_max := int(weapon.get("range_max", 1))
	var best: Dictionary = {}
	var best_dist := 999999
	for inst in enemies:
		if inst.defeated:
			continue
		var dist: int = abs(pos.x - inst.pos.x) + abs(pos.y - inst.pos.y)
		if dist < range_min or dist > range_max:
			continue
		if dist < best_dist:
			best_dist = dist
			best = inst
	return best

## How this map is won, in a few words ("" where the status line already says: the prologue, cargo and 'retrieve' maps).
func _goal_text() -> String:
	if map_id == "map_f00" or _cargo_needed() > 0:
		return ""
	var limit := int(map_row.get("turn_limit", 0))
	match str(map_row.get("objective_verb", "")):
		"seize":
			if not door_open():
				return "stand before each giant head (gold frames, %d left) to open the door to %s" % [head_tiles.size() - heads_spoken.size(), captive()]
			return "take the marked tile" if captive() == "" else "reach %s" % captive()
		"escape":
			return "%d more to the way out" % maxi(0, int(map_row.get("min_solution_units", 1)) - escaped_count)
		"survive":
			return "last until turn %d" % limit
		"beat_bosses":
			return "bring down every boss (%d left)" % _bosses_left()
		"defend":
			var ways: Array[String] = []
			if limit > 0:
				ways.append("hold until turn %d" % limit)
			var bosses := enemies.filter(func(e): return e.kind == "boss" and not e.defeated)
			if not bosses.is_empty():
				ways.append("bring down the boss (%s)" % str(bosses[0].archetype.get("name")) if bosses.size() == 1 else "bring down a boss")
			var keep: Array = units.filter(func(u): return bool(u.get("cargo", false)) and _must_live_ids().has(str(u["punit_id"])))
			return " or ".join(ways) + ("" if keep.is_empty() else " and keep %s alive" % str(keep[0]["name"]).replace("The ", "the "))
	return ""

func _update_status_label() -> void:
	if map_won:
		return
	var lines: Array[String] = []
	var header := "Turn %d" % turn
	if map_id == "map_f00":
		var wall_state := "destroyed (Enmet, turn 1)" if wall_destroyed else "standing"
		var statue_state := "RUBBLE" if statue_destroyed else "%d / %d HP" % [statue_hp, statue_max_hp]
		header += " -- Wall: %s -- Statue: %s" % [wall_state, statue_state]
	var alive := 0
	var neutral := 0
	for inst in enemies:
		if not inst.defeated:
			if inst.get("neutral", false):
				neutral += 1
			else:
				alive += 1
	header += " -- Enemies alive: %d%s -- attackers: %d/%d this turn -- moved: %d/%d this turn" % [
		alive, " (+%d neutral)" % neutral if neutral > 0 else "", attacked_this_turn.size(), MAX_STATUE_ATTACKERS_PER_TURN, moved_this_turn.size(), units.size()
	]
	if _cargo_needed() > 0:
		if _cargo_is_people():
			header += " -- Civilians: %d safe, %d to escort" % [delivered.size(), _cargo_remaining()]
			var must: Array[String] = []
			for u in units:
				if u.get("must_survive", false) or _must_live_ids().has(str(u.get("punit_id", ""))):
					must.append(str(u["name"]))
			if not must.is_empty():
				header += " -- %s must live" % (", ".join(must.slice(0, -1)) + " and " + must[-1] if must.size() > 1 else must[0])
		else:
			if _cargo_pay().is_empty():
				header += " -- Cargo: %d/%d delivered" % [delivered.size(), _cargo_needed()]
			else:
				var lost := _cargo_total() - delivered.size() - _cargo_remaining()
				header += " -- Wagons: %d across, %d to go%s (%s)" % [delivered.size(), _cargo_remaining(), ", %d lost" % lost if lost > 0 else "", _cargo_pay_text()]
	if retrieve_pos != Vector2i(-1, -1):
		if retrieved:
			header += " -- Get out: %s%s" % [" and ".join(_still_to_escape().map(_unit_name)), " (or slay the guardian)" if _guardian_wins() else ""]
		else:
			header += " -- Take %s (the gold frame)%s" % [_prize(), ", or slay its guardian" if _guardian_wins() else " and get out"]
	var goal := _goal_text()
	if goal != "":
		header += " -- Goal: %s" % goal
	if not _open_visits().is_empty():
		header += " -- A family to reach (the gold door)"
	lines.append(header)
	var controls := "[Space] / right-click: actions -- [F] attack -- [Tab] retarget -- [E] weapon -- [N] / Enter: next turn -- click a tile to move"
	for u in units:
		if _is_roster_unit(u) and Progression.can_capture(u.get("punit_id", "")):
			controls = controls.replace("[Tab] retarget", "[C] capture -- [Tab] retarget")
			break
	if units.any(func(u): return can_heal(u)):
		controls = controls.replace("[Tab] retarget", "[H] heal -- [Tab] retarget")
	if units.any(func(u): return can_riposte(u)):
		controls = controls.replace("[Tab] retarget", "[K] riposte -- [Tab] retarget")
	var push_names: Array[String] = []
	for u in units:
		var push := Progression.push_name(u.get("punit_id", "")) if _is_roster_unit(u) else ""
		if push != "" and not push_names.has(push):
			push_names.append(push)
	if not _is_flashback():
		controls = controls.replace("[E] weapon", "[T] talk -- [E] weapon")
		controls += " -- [P] suspend -- [F5] quick save"
	if _cargo_needed() > 0:
		controls = controls.replace("[E] weapon", "[W] %s -- [E] weapon" % ("civilian" if _cargo_is_people() else "cargo"))
	for u in units:
		if _is_roster_unit(u) and Progression.can_bribe(u.get("punit_id", "")):
			controls = controls.replace("[E] weapon", "[B] bribe -- [E] weapon")
			break
	if not push_names.is_empty():
		controls = controls.replace("[E] weapon", "[S] " + "/".join(push_names).to_lower() + " -- [E] weapon")
	if not _is_flashback() and units.any(func(u): return _is_roster_unit(u) and Patrons.can_morph(str(u.get("punit_id", "")))["ok"]):
		controls = controls.replace("[E] weapon", "[G] gamble -- [E] weapon")
	if map_id == "map_f00":
		controls = "[A] attack statue -- " + controls
	lines.append(controls)
	status_text = "\n".join(lines)

func _update_info_label(reachable_count := -1) -> void:
	if map_won or map_lost:
		return
	if units.is_empty():
		info_text = "No units loaded."
		return
	var unit: Dictionary = units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var lines: Array[String] = []
	lines.append("[1-9] select unit -- click a highlighted tile to move there")
	var weapon_text := _weapon_label(_weapon_for_unit(unit), _uses_of(unit)) if not _weapon_for_unit(unit).is_empty() else "no weapon"
	lines.append("Selected: %s%s -- move %s, %s, weapon %s ([E] switch), hp %s" % [
		unit.get("name"), " (Lv %d)" % int(unit["level"]) if unit.has("level") and _is_roster_unit(unit) else "",
		unit.get("move"), unit.get("movement_type"),
		weapon_text, unit_hp.get(pid, unit.get("hp"))
	])
	if moved_this_turn.has(pid):
		lines.append("At (%d, %d) -- already moved this turn." % [origin.x, origin.y])
	elif origin != Vector2i(-1, -1):
		lines.append("At (%d, %d) -- %d tiles reachable" % [origin.x, origin.y, reachable_count])
	if not enemy_log.is_empty():
		lines.append("Enemy phase: " + " ".join(enemy_log.slice(maxi(0, enemy_log.size() - MAX_ENEMY_LOG_SHOWN))))
	var shadow_line := Huma.describe(map_id, turn, grid[0].length(), grid.size())
	if shadow_line != "":
		lines.append(shadow_line + (" You are in it." if _marked(origin) else ""))
	info_text = "\n".join(lines)

