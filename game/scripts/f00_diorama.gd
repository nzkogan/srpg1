extends Node3D
## Playable 3D F0 Ur-Nashet diorama: Lv45 legend-wielding warband vs 15
## wounded garrison defenders + Temple Cleric boss, Turn-1 wall breach,
## 340-HP statue erosion, and Sargath's Seize objective.

const F00Board = preload("res://scripts/f00_board.gd")
const F00UnitVisual = preload("res://scripts/f00_unit_visual.gd")

const DEFAULT_TARGET := Vector3(12.0, 1.4, 8.2)
const DEFAULT_YAW := 0.0
const DEFAULT_PITCH := 0.62
const DEFAULT_DIST := 23.0
const MAX_DIST := 44.0

## Where a character is clickable: a box around the figure, standing on its tile (it doesn't care how the figure is drawn).
## Narrower than a tile, so the ground on either side of someone still answers to a click.
const BODY_SIZE := Vector3(0.46, 1.0, 0.3)

@onready var blockout: Node3D = $Blockout
@onready var camera: Camera3D = $Camera3D

var board := F00Board.new()
var unit_visuals: Dictionary = {} # punit_id -> F00UnitVisual
var enemy_visuals: Dictionary = {} # enemy_id -> F00UnitVisual

var selected_unit_index := 0
var moved_this_turn: Dictionary = {} # punit_id -> Vector2i
var reach_data: Dictionary = {}
var hovered_tile := Vector2i(-1, -1)

# Camera state
var cam_target: Vector3 = DEFAULT_TARGET
var cam_yaw: float = DEFAULT_YAW
var cam_pitch: float = DEFAULT_PITCH
var cam_dist: float = DEFAULT_DIST
var dragging_pan := false

# Visual layers
var grid_layer: Node3D
var highlight_layer: Node3D
var path_mesh_inst: MeshInstance3D
var cursor_mesh_inst: MeshInstance3D
var rubble_layer: Node3D
var shadow_aura_mesh: MeshInstance3D

# Scene nodes & dynamic FX
var flicker_lights: Array[Dictionary] = []
var wall_node: Node3D
var statue_node: Node3D
var elapsed := 0.0

# HUD controls
var status_label: Label
var hp_bar: ProgressBar
var unit_label: Label
var tile_label: Label
var toast_label: Label
var btn_attack: Button
var btn_seize: Button
var btn_next_turn: Button
var hud_panels: Array[Panel] = []
var camera_touched := false      # the player has moved the camera, so a resize leaves it alone
var tile_quad_mesh: PlaneMesh

func _ready() -> void:
	tile_quad_mesh = PlaneMesh.new()
	tile_quad_mesh.size = Vector2(0.92, 0.92)

	_setup_water_shader()
	_setup_brazier_lights()
	_setup_rain_particles()
	_cache_destructibles()

	if not board.load_data():
		push_error("f00_diorama: failed to load map/canon data")
		return

	_create_layers()
	_build_grid_overlay()
	_spawn_units()
	_spawn_enemies()
	_setup_hud()
	_select_unit(0)
	_frame_map()
	get_viewport().size_changed.connect(_on_window_resized)
	_show_toast("Turn 0 — Lv45 warband ready (inventory locked). Press [N] for Turn 1 so Enmet breaches the wall.")

# --- Environment & Diorama Setup --------------------------------------------

func _setup_water_shader() -> void:
	if blockout == null:
		return
	var water_mesh := blockout.find_child("f00_water", true, false) as MeshInstance3D
	if water_mesh == null:
		return
	var shader := load("res://shaders/canal_water.gdshader") as Shader
	if shader == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	water_mesh.material_override = mat

func _setup_brazier_lights() -> void:
	var specs := [
		[Vector3(4.5, 0.85, 15.5), 1.6, 5.5],
		[Vector3(19.5, 0.85, 15.5), 1.6, 5.5],
		[Vector3(11.5, 0.85, 13.25), 2.0, 6.0],
		[Vector3(16.5, 1.08, 11.35), 1.7, 5.5],
		[Vector3(6.5, 1.84, 8.35), 1.7, 5.5],
		[Vector3(15.5, 2.60, 5.35), 1.8, 6.0],
		[Vector3(7.5, 3.35, 2.5), 2.4, 7.0],
		[Vector3(11.5, 3.35, 2.5), 2.4, 7.0],
		[Vector3(8.5, 3.60, 1.0), 2.2, 6.5],
		[Vector3(10.5, 3.60, 1.0), 2.2, 6.5],
		[Vector3(9.5, 4.95, 2.2), 1.8, 6.5],
		[Vector3(8.5, 0.85, 11.1), 1.3, 4.2],
		[Vector3(12.5, 1.60, 8.1), 1.3, 4.2],
		[Vector3(10.5, 2.38, 5.1), 1.3, 4.2],
	]
	for i in specs.size():
		var s: Array = specs[i]
		var light := OmniLight3D.new()
		light.position = s[0]
		light.light_color = Color(1.0, 0.58, 0.22)
		light.light_energy = s[1]
		light.omni_range = s[2]
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		add_child(light)
		flicker_lights.append({
			"light": light,
			"base": float(s[1]),
			"phase": float(i) * 1.37,
		})

func _setup_rain_particles() -> void:
	var rain := GPUParticles3D.new()
	rain.name = "RainParticles"
	rain.amount = 900
	rain.lifetime = 1.35
	rain.preprocess = 1.0
	rain.position = Vector3(12.0, 12.5, 8.0)

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(15.0, 0.5, 11.0)
	proc.direction = Vector3(-0.08, -1.0, 0.10)
	proc.spread = 3.0
	proc.initial_velocity_min = 15.0
	proc.initial_velocity_max = 19.0
	proc.gravity = Vector3(0.0, -4.0, 0.0)
	rain.process_material = proc

	var streak_mat := StandardMaterial3D.new()
	streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak_mat.albedo_color = Color(0.68, 0.78, 0.94, 0.26)
	streak_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y

	var quad := QuadMesh.new()
	quad.size = Vector2(0.018, 0.65)
	quad.material = streak_mat
	rain.draw_pass_1 = quad
	add_child(rain)

func _cache_destructibles() -> void:
	if blockout == null:
		return
	wall_node = blockout.find_child("f00_wall", true, false) as Node3D
	statue_node = blockout.find_child("f00_statue", true, false) as Node3D

# --- Tactical 3D Layers & Grid ----------------------------------------------

func _create_layers() -> void:
	grid_layer = Node3D.new()
	grid_layer.name = "GridOverlay"
	add_child(grid_layer)

	highlight_layer = Node3D.new()
	highlight_layer.name = "HighlightLayer"
	add_child(highlight_layer)

	rubble_layer = Node3D.new()
	rubble_layer.name = "RubbleLayer"
	add_child(rubble_layer)

	path_mesh_inst = MeshInstance3D.new()
	path_mesh_inst.name = "PathRibbon"
	var p_mat := StandardMaterial3D.new()
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.albedo_color = Color(1.0, 0.88, 0.35, 0.92)
	p_mat.no_depth_test = true
	path_mesh_inst.material_override = p_mat
	add_child(path_mesh_inst)

	cursor_mesh_inst = MeshInstance3D.new()
	cursor_mesh_inst.name = "HoverCursor"
	cursor_mesh_inst.visible = false
	var c_mat := StandardMaterial3D.new()
	c_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c_mat.albedo_color = Color(1.0, 0.95, 0.55, 0.55)
	cursor_mesh_inst.mesh = tile_quad_mesh
	cursor_mesh_inst.material_override = c_mat
	add_child(cursor_mesh_inst)

func _build_grid_overlay() -> void:
	for child in grid_layer.get_children():
		child.queue_free()

	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.82, 0.88, 0.98, 0.16)

	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for row in board.height:
		for col in board.width:
			var sym := board.effective_symbol(Vector2i(col, row))
			if sym in ["x", "c"]:
				continue
			var y := board.get_tile_surface_y(col, row) + 0.018
			var pitch := board.get_tile_pitch_rad(col, row)
			var dy_half := 0.5 * tan(pitch)
			var y_n := y + dy_half
			var y_s := y - dy_half
			var p00 := Vector3(col + 0.02, y_n, row + 0.02)
			var p10 := Vector3(col + 0.98, y_n, row + 0.02)
			var p11 := Vector3(col + 0.98, y_s, row + 0.98)
			var p01 := Vector3(col + 0.02, y_s, row + 0.98)
			for seg in [[p00, p10], [p10, p11], [p11, p01], [p01, p00]]:
				im.surface_add_vertex(seg[0])
				im.surface_add_vertex(seg[1])
	im.surface_end()

	var inst := MeshInstance3D.new()
	inst.mesh = im
	grid_layer.add_child(inst)

func _spawn_units() -> void:
	for i in board.units.size():
		var u: Dictionary = board.units[i]
		var pid: String = u.get("punit_id", "")
		var pos: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
		if not board.in_bounds(pos):
			continue
		var vis := F00UnitVisual.new()
		vis.setup(u, board.tile_world_center(pos, 0.01), i)
		vis.move_finished.connect(_on_unit_move_finished)
		add_child(vis)
		unit_visuals[pid] = vis

func _spawn_enemies() -> void:
	for i in board.enemies.size():
		var e: Dictionary = board.enemies[i]
		var eid: String = e.get("enemy_id", "")
		var pos: Vector2i = board.enemy_positions.get(eid, Vector2i(-1, -1))
		if not board.in_bounds(pos):
			continue
		var vis := F00UnitVisual.new()
		vis.setup_enemy(e, board.tile_world_center(pos, 0.01), i)
		add_child(vis)
		enemy_visuals[eid] = vis

func _on_unit_move_finished(_pid: String) -> void:
	_refresh_highlights()
	_refresh_hud()

# --- Selection, Reachability & Highlights -----------------------------------

func _select_unit(idx: int) -> void:
	if board.units.is_empty():
		return
	selected_unit_index = clamp(idx, 0, board.units.size() - 1)
	var sel_unit: Dictionary = board.units[selected_unit_index]
	var sel_pid: String = sel_unit.get("punit_id", "")

	for i in board.units.size():
		var u: Dictionary = board.units[i]
		var pid: String = u.get("punit_id", "")
		var vis: F00UnitVisual = unit_visuals.get(pid)
		if vis:
			vis.set_visual_state(pid == sel_pid, board.acted_this_turn.has(pid))

	reach_data = board.compute_reachability(sel_unit)
	_refresh_highlights()
	_refresh_hud()

func _refresh_highlights() -> void:
	for child in highlight_layer.get_children():
		child.queue_free()
	if board.units.is_empty():
		return

	var unit: Dictionary = board.units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var cur_pos: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
	var has_acted := board.acted_this_turn.has(pid)
	var has_moved := moved_this_turn.has(pid)
	var can_move := (not has_acted) and (not has_moved)

	var origin_mat := _make_tile_mat(Color(1.0, 0.85, 0.25, 0.56))
	var move_mat := _make_tile_mat(Color(0.24, 0.58, 1.0, 0.42))
	var seize_mat := _make_tile_mat(Color(1.0, 0.78, 0.18, 0.52))
	var atk_mat := _make_tile_mat(Color(0.95, 0.25, 0.22, 0.55))

	_place_tile_highlight(cur_pos, origin_mat, 0.024)

	var candidate_origins: Array[Vector2i] = [cur_pos]
	var can_reach_statue_adj := board.is_adjacent_to_statue(cur_pos)

	if can_move:
		var costs: Dictionary = reach_data.get("costs", {})
		var stoppable: Dictionary = reach_data.get("stoppable", {})
		for pos: Vector2i in costs:
			if pos == cur_pos:
				continue
			if not stoppable.get(pos, false):
				continue
			candidate_origins.append(pos)
			var show_seize := (pid == "pu_sargath" and board.statue_destroyed and board.is_routed() and pos == F00Board.SEIZE_POS)
			_place_tile_highlight(pos, seize_mat if show_seize else move_mat, 0.022)
			if board.is_adjacent_to_statue(pos):
				can_reach_statue_adj = true

	if not has_acted:
		if not board.statue_destroyed and int(unit.get("dmg_vs_statue", 0)) > 0 and can_reach_statue_adj:
			_place_tile_highlight(F00Board.STATUE_POS, atk_mat, 0.026)

		# Highlight enemies in range from cur_pos (or from any reachable tile if not moved yet)
		for e in board.enemies:
			var eid: String = e.get("enemy_id", "")
			if not board.enemy_alive.get(eid, false):
				continue
			var e_pos: Vector2i = board.enemy_positions[eid]
			var threatened := false
			for orig in candidate_origins:
				if board.can_unit_attack_enemy(unit, e, orig):
					threatened = true
					break
			if threatened:
				_place_tile_highlight(e_pos, atk_mat, 0.026)

	_update_path_preview()

func _place_tile_highlight(pos: Vector2i, mat: StandardMaterial3D, y_off: float) -> void:
	if not board.in_bounds(pos):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = tile_quad_mesh
	mi.material_override = mat
	mi.position = board.tile_world_center(pos, y_off)
	mi.rotation.x = board.get_tile_pitch_rad(pos.x, pos.y)
	highlight_layer.add_child(mi)

func _make_tile_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	return mat

func _update_path_preview() -> void:
	var im := ImmediateMesh.new()
	path_mesh_inst.mesh = im
	if board.units.is_empty() or not board.in_bounds(hovered_tile):
		return
	var unit: Dictionary = board.units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if board.acted_this_turn.has(pid) or moved_this_turn.has(pid):
		return
	var costs: Dictionary = reach_data.get("costs", {})
	var stoppable: Dictionary = reach_data.get("stoppable", {})
	if not costs.has(hovered_tile) or not stoppable.get(hovered_tile, false):
		return
	var start: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
	if hovered_tile == start:
		return
	var path := board.reconstruct_path(reach_data.get("parents", {}), start, hovered_tile)
	if path.size() < 2:
		return

	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for tile in path:
		im.surface_add_vertex(board.tile_world_center(tile, 0.06))
	im.surface_end()

# --- Actions: Move, Attack Enemy, Attack Statue, Seize, Enemy Phase ---------

func _find_attack_vantage_tile(unit: Dictionary, target_enemy: Dictionary) -> Vector2i:
	var pid: String = unit.get("punit_id", "")
	var cur_pos: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
	if board.can_unit_attack_enemy(unit, target_enemy, cur_pos):
		return cur_pos
	if moved_this_turn.has(pid):
		return Vector2i(-1, -1)

	var costs: Dictionary = reach_data.get("costs", {})
	var stoppable: Dictionary = reach_data.get("stoppable", {})
	var best_tile := Vector2i(-1, -1)
	var best_cost := 999999
	for pos: Vector2i in costs:
		if not stoppable.get(pos, false):
			continue
		if board.can_unit_attack_enemy(unit, target_enemy, pos):
			var c: int = costs[pos]
			if c < best_cost:
				best_cost = c
				best_tile = pos
	return best_tile

func _handle_tile_click(tile: Vector2i) -> void:
	if not board.in_bounds(tile):
		return

	var occupant := board.unit_at(tile)
	if not occupant.is_empty():
		var occ_pid: String = occupant.get("punit_id", "")
		for i in board.units.size():
			if board.units[i].get("punit_id", "") == occ_pid and i != selected_unit_index:
				_select_unit(i)
				return

	var unit: Dictionary = board.units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")

	# Clicking an enemy attacks directly if in range (or walks to closest vantage tile first)
	var enemy := board.enemy_at(tile)
	if not enemy.is_empty():
		if board.acted_this_turn.has(pid):
			_show_toast("%s has already acted this turn." % unit.get("name"))
			return
		var vantage := _find_attack_vantage_tile(unit, enemy)
		if vantage == Vector2i(-1, -1):
			_show_toast("%s cannot reach %s from here." % [unit.get("name"), enemy.get("name")])
			return
		var cur_pos: Vector2i = board.unit_positions[pid]
		if vantage != cur_pos:
			_move_unit_immediately(pid, vantage)
		_attack_enemy(unit, enemy)
		return

	# Clicking directly on the statue attacks if adjacent
	if tile == F00Board.STATUE_POS and not board.statue_destroyed:
		_attack_statue()
		return

	if board.acted_this_turn.has(pid):
		_show_toast("%s has already acted this turn." % unit.get("name"))
		return
	if moved_this_turn.has(pid):
		_show_toast("%s already moved (Right-Click to undo, [A] to attack, [N] next turn)." % unit.get("name"))
		return

	var costs: Dictionary = reach_data.get("costs", {})
	var stoppable: Dictionary = reach_data.get("stoppable", {})
	var start: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
	if tile != start and costs.has(tile) and stoppable.get(tile, false):
		var path := board.reconstruct_path(reach_data.get("parents", {}), start, tile)
		var world_pts: Array[Vector3] = []
		for p in path:
			world_pts.append(board.tile_world_center(p, 0.01))
		moved_this_turn[pid] = start
		board.unit_positions[pid] = tile
		var vis: F00UnitVisual = unit_visuals.get(pid)
		if vis:
			vis.move_along_path(world_pts)
		_refresh_highlights()
		_refresh_hud()

func _move_unit_immediately(pid: String, dest: Vector2i) -> void:
	var start: Vector2i = board.unit_positions[pid]
	moved_this_turn[pid] = start
	board.unit_positions[pid] = dest
	var vis: F00UnitVisual = unit_visuals.get(pid)
	if vis:
		vis.position = board.tile_world_center(dest, 0.01)

func _undo_selected_move() -> void:
	if board.units.is_empty():
		return
	var unit: Dictionary = board.units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	if board.acted_this_turn.has(pid) or not moved_this_turn.has(pid):
		return
	var old_pos: Vector2i = moved_this_turn[pid]
	moved_this_turn.erase(pid)
	board.unit_positions[pid] = old_pos
	var vis: F00UnitVisual = unit_visuals.get(pid)
	if vis:
		vis.position = board.tile_world_center(old_pos, 0.01)
	reach_data = board.compute_reachability(unit)
	_refresh_highlights()
	_refresh_hud()

func _attack_action() -> void:
	if board.units.is_empty():
		return
	var unit: Dictionary = board.units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var cur_pos: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
	if not board.acted_this_turn.has(pid):
		# Prefer an enemy in range from current position
		for e in board.enemies:
			if board.can_unit_attack_enemy(unit, e, cur_pos):
				_attack_enemy(unit, e)
				return
	_attack_statue()

func _attack_enemy(unit: Dictionary, enemy: Dictionary) -> void:
	var pid: String = unit.get("punit_id", "")
	var eid: String = enemy.get("enemy_id", "")
	var cur_pos: Vector2i = board.unit_positions[pid]
	var e_pos: Vector2i = board.enemy_positions[eid]
	var fc := board.forecast_combat(unit, enemy, cur_pos)

	var u_vis: F00UnitVisual = unit_visuals.get(pid)
	var e_vis: F00UnitVisual = enemy_visuals.get(eid)
	if u_vis:
		u_vis.play_attack_lunge(board.tile_world_center(e_pos, 0.01))

	var total_dmg := int(fc["u_dmg"]) * int(fc["u_hits"])
	var new_ehp: int = max(0, int(board.enemy_hp[eid]) - total_dmg)
	board.enemy_hp[eid] = new_ehp
	board.acted_this_turn[pid] = true
	moved_this_turn.erase(pid)

	if new_ehp == 0:
		board.enemy_alive[eid] = false
		if e_vis:
			e_vis.queue_free()
			enemy_visuals.erase(eid)
		if int(enemy.get("is_boss", 0)) == 1:
			var quote := String(enemy.get("death_quote", "As you wish, so it shall be."))
			_show_toast("%s: \"%s\"  (Boss defeated — %d enemies left)" % [enemy.get("name"), quote, board.living_enemy_count()])
		else:
			var left := board.living_enemy_count()
			var rout_note := "ALL ENEMIES ROUTED!" if left == 0 else ("%d enemies left" % left)
			_show_toast("%s (%s) defeats %s for %d dmg! (%s)" % [
				unit.get("name"), unit.get("weapon_name"), enemy.get("name"), total_dmg, rout_note
			])
	else:
		if e_vis:
			e_vis.update_enemy_hp(new_ehp, int(enemy.get("max_hp", 36)))
		var counter_txt := ""
		if fc["can_counter"]:
			var cdmg := int(fc["e_dmg"])
			board.unit_hp[pid] = max(1, int(board.unit_hp[pid]) - cdmg)
			counter_txt = " | Counter: %d dmg" % cdmg
		_show_toast("%s hits %s for %d! (%d/%s HP%s)" % [
			unit.get("name"), enemy.get("name"), total_dmg, new_ehp, enemy.get("max_hp"), counter_txt
		])

	_select_unit(selected_unit_index)

func _attack_statue() -> void:
	if board.units.is_empty():
		return
	var unit: Dictionary = board.units[selected_unit_index]
	var pid: String = unit.get("punit_id", "")
	var check := board.can_unit_attack_statue(unit)
	if not check.get("ok", false):
		_show_toast(check.get("reason", "Cannot attack."))
		return

	var dmg := int(check["dmg"])
	board.statue_hp = max(0, board.statue_hp - dmg)
	board.acted_this_turn[pid] = true
	moved_this_turn.erase(pid)

	_flash_statue_hit()
	if board.statue_hp == 0:
		board.statue_destroyed = true
		if statue_node:
			statue_node.visible = false
		_spawn_statue_rubble_and_shadow()
		_build_grid_overlay()
		_show_toast("The patron's image shatters into rubble. Its shadow lingers across the terrace.")
	else:
		_show_toast("%s strikes the image for %d! (%d/%d HP left)" % [unit.get("name"), dmg, board.statue_hp, board.statue_max_hp])

	_select_unit(selected_unit_index)

func _seize_temple() -> void:
	if board.units.is_empty():
		return
	var unit: Dictionary = board.units[selected_unit_index]
	if not board.can_seize(unit):
		if not board.is_routed():
			_show_toast("Rout all remaining garrison defenders (%d left) and shatter the image before Seizing." % board.living_enemy_count())
		elif not board.statue_destroyed:
			_show_toast("Shatter the patron's image at (9,1) before Sargath can Seize.")
		else:
			_show_toast("Move Sargath onto the gold seal (9,2) and press [Z] to Seize.")
		return
	board.seized = true
	board.acted_this_turn["pu_sargath"] = true
	_show_toast("VICTORY (F0) — Garrison routed, image shattered. Nashar writes the patron into the Register; the name is never shown.")
	_refresh_hud()

func _next_turn() -> void:
	# Run brief Enemy Phase before advancing player turn
	var enemy_notes: Array[String] = []
	if board.turn >= 1:
		for e in board.enemies:
			var eid: String = e.get("enemy_id", "")
			if not board.enemy_alive.get(eid, false):
				continue
			var e_pos: Vector2i = board.enemy_positions[eid]
			var min_r := int(e.get("min_range", 1))
			var max_r := int(e.get("max_range", 1))
			for u in board.units:
				var pid: String = u.get("punit_id", "")
				var u_pos: Vector2i = board.unit_positions[pid]
				var dist := board.manhattan(e_pos, u_pos)
				if dist >= min_r and dist <= max_r:
					if int(e.get("is_boss", 0)) == 1:
						enemy_notes.append("%s raises his cracked rod, then lets it fall (0 dmg)." % e.get("name"))
					else:
						var e_magic := board.is_magic_weapon(String(e.get("weapon_type", "lance")))
						var u_def := int(u.get("res", 15)) if e_magic else int(u.get("def", 15))
						var dmg: int = max(0, int(e.get("atk", 15)) - u_def)
						board.unit_hp[pid] = max(1, int(board.unit_hp[pid]) - dmg)
						var e_vis: F00UnitVisual = unit_visuals.get(pid)
						var en_vis: F00UnitVisual = enemy_visuals.get(eid)
						if en_vis and e_vis:
							en_vis.play_attack_lunge(e_vis.position)
						enemy_notes.append("%s swings at %s (%d dmg)" % [e.get("name"), u.get("name"), dmg])
					break

	board.turn += 1
	board.acted_this_turn.clear()
	moved_this_turn.clear()

	if board.turn == 1 and not board.wall_destroyed:
		board.wall_destroyed = true
		if wall_node:
			wall_node.visible = false
		_spawn_wall_rubble()
		_build_grid_overlay()
		_show_toast("Turn 1 — Enmet casts Tzitzimitl's Corrosion! 40 tiles of masonry crumble in one breath.")
	elif not enemy_notes.is_empty():
		_show_toast("Turn %d — Enemy Phase: %s" % [board.turn, enemy_notes[0]])
	else:
		_show_toast("Turn %d begins." % board.turn)

	_select_unit(selected_unit_index)

func _flash_statue_hit() -> void:
	if statue_node == null:
		return
	var base_pos := statue_node.position
	var tw := create_tween()
	tw.tween_property(statue_node, "position", base_pos + Vector3(0.08, 0.0, -0.05), 0.04)
	tw.tween_property(statue_node, "position", base_pos - Vector3(0.08, 0.0, 0.05), 0.04)
	tw.tween_property(statue_node, "position", base_pos, 0.04)

func _spawn_wall_rubble() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("5a3220")
	mat.roughness = 0.85
	var box := BoxMesh.new()
	box.size = Vector3(0.24, 0.14, 0.22)
	for col in board.width:
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.material_override = mat
			mi.position = Vector3(col + 0.25 + k * 0.45, F00Board.Z_COURT + 0.05, 14.35 + (k % 2) * 0.3)
			mi.rotation = Vector3(0.2 * k, 0.6 * col, 0.15)
			rubble_layer.add_child(mi)

func _spawn_statue_rubble_and_shadow() -> void:
	var basalt := StandardMaterial3D.new()
	basalt.albedo_color = Color("18161a")
	basalt.roughness = 0.72
	var box := BoxMesh.new()
	box.size = Vector3(0.26, 0.16, 0.24)
	for i in 6:
		var ang := float(i) * 1.05
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = basalt
		mi.position = Vector3(9.5 + cos(ang) * 0.34, F00Board.Z_TEMPLE_FLOOR + 0.48, 1.5 + sin(ang) * 0.34)
		mi.rotation = Vector3(0.25 * i, ang, 0.3)
		rubble_layer.add_child(mi)

	shadow_aura_mesh = MeshInstance3D.new()
	var sh := QuadMesh.new()
	sh.size = Vector2(1.4, 2.3)
	var sh_mat := StandardMaterial3D.new()
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.albedo_color = Color(0.02, 0.02, 0.05, 0.52)
	shadow_aura_mesh.mesh = sh
	shadow_aura_mesh.material_override = sh_mat
	shadow_aura_mesh.rotation.x = -PI * 0.5
	shadow_aura_mesh.position = Vector3(9.5, F00Board.Z_TEMPLE_FLOOR + 0.03, 2.15)
	rubble_layer.add_child(shadow_aura_mesh)

# --- HUD --------------------------------------------------------------------

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var top_panel := _make_hud_panel(Vector2(14, 14), Vector2(455, 98))
	layer.add_child(top_panel)
	hud_panels.append(top_panel)
	var top_vbox := VBoxContainer.new()
	top_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	top_vbox.offset_left = 10
	top_vbox.offset_right = -10
	top_vbox.offset_top = 8
	top_vbox.offset_bottom = -8
	top_panel.add_child(top_vbox)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 14)
	top_vbox.add_child(status_label)

	hp_bar = ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = board.statue_max_hp
	hp_bar.value = board.statue_hp
	hp_bar.custom_minimum_size = Vector2(0, 18)
	top_vbox.add_child(hp_bar)

	var unit_panel := _make_hud_panel(Vector2(14, 0), Vector2(600, 100))
	unit_panel.anchor_top = 1.0
	unit_panel.anchor_bottom = 1.0
	unit_panel.offset_top = -114
	unit_panel.offset_bottom = -14
	layer.add_child(unit_panel)
	hud_panels.append(unit_panel)

	unit_label = Label.new()
	unit_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	unit_label.offset_left = 10
	unit_label.offset_right = -10
	unit_label.offset_top = 8
	unit_label.offset_bottom = -8
	unit_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	unit_label.add_theme_font_size_override("font_size", 13)
	unit_panel.add_child(unit_label)

	var act_panel := _make_hud_panel(Vector2(0, 0), Vector2(500, 100))
	act_panel.anchor_left = 1.0
	act_panel.anchor_right = 1.0
	act_panel.anchor_top = 1.0
	act_panel.anchor_bottom = 1.0
	act_panel.offset_left = -514
	act_panel.offset_right = -14
	act_panel.offset_top = -114
	act_panel.offset_bottom = -14
	layer.add_child(act_panel)
	hud_panels.append(act_panel)

	var act_vbox := VBoxContainer.new()
	act_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	act_vbox.offset_left = 10
	act_vbox.offset_right = -10
	act_vbox.offset_top = 8
	act_vbox.offset_bottom = -8
	act_panel.add_child(act_vbox)

	tile_label = Label.new()
	tile_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	tile_label.add_theme_font_size_override("font_size", 13)
	act_vbox.add_child(tile_label)

	var btn_row := HBoxContainer.new()
	act_vbox.add_child(btn_row)

	btn_attack = Button.new()
	btn_attack.text = "[A] Attack"
	btn_attack.focus_mode = Control.FOCUS_NONE
	btn_attack.pressed.connect(_attack_action)
	btn_row.add_child(btn_attack)

	btn_seize = Button.new()
	btn_seize.text = "[Z] Seize"
	btn_seize.focus_mode = Control.FOCUS_NONE
	btn_seize.pressed.connect(_seize_temple)
	btn_row.add_child(btn_seize)

	btn_next_turn = Button.new()
	btn_next_turn.text = "[N] Next Turn"
	btn_next_turn.focus_mode = Control.FOCUS_NONE
	btn_next_turn.pressed.connect(_next_turn)
	btn_row.add_child(btn_next_turn)

	var hint := Label.new()
	hint.text = "[1-8] Unit  [Click] Move/Attack  [R-Click] Undo  [Q/E] Orbit  [G] Grid"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	act_vbox.add_child(hint)

	toast_label = Label.new()
	toast_label.anchor_left = 0.0
	toast_label.anchor_right = 1.0
	toast_label.offset_left = 484
	toast_label.offset_right = -14
	toast_label.offset_top = 18
	toast_label.offset_bottom = 58
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	toast_label.add_theme_font_size_override("font_size", 14)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	layer.add_child(toast_label)

func _make_hud_panel(pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.custom_minimum_size = size
	p.size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.13, 0.84)
	sb.border_color = Color(0.55, 0.48, 0.34, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _show_toast(msg: String) -> void:
	if toast_label:
		toast_label.text = msg

func _refresh_hud() -> void:
	if status_label == null or board.units.is_empty():
		return
	var wall_txt := "BREACHED" if board.wall_destroyed else "Standing"
	var statue_txt := "RUBBLE" if board.statue_destroyed else "%d/%d" % [board.statue_hp, board.statue_max_hp]
	var enemies_left := board.living_enemy_count()
	var turn_txt := "SEIZED" if board.seized else "Turn %d" % board.turn
	status_label.text = "Ur-Nashet (F0: Rout & Seize) | %s\nEnemies: %d/%d  |  Wall: %s  |  Image: %s" % [
		turn_txt, enemies_left, board.enemies.size(), wall_txt, statue_txt
	]
	hp_bar.value = board.statue_hp

	var u: Dictionary = board.units[selected_unit_index]
	var pid: String = u.get("punit_id", "")
	var pos: Vector2i = board.unit_positions.get(pid, Vector2i(-1, -1))
	var state_txt := "Acted" if board.acted_this_turn.has(pid) else ("Moved" if moved_this_turn.has(pid) else "Ready")
	var rng_txt := "%s-%s" % [u.get("weapon_min_range"), u.get("weapon_max_range")]
	if int(u.get("weapon_max_range", 0)) == 0:
		rng_txt = "--"
	unit_label.text = "%d. %s  Lv%s (%s)  [%s]\nHP %s/%s | Str %s Mag %s Spd %s Def %s Res %s | Move %s (%s)\nEquipped [LOCKED]: %s (Mt %s, Rng %s) — %s" % [
		selected_unit_index + 1,
		u.get("name"),
		u.get("level", 45),
		u.get("role"),
		state_txt,
		board.unit_hp.get(pid, u.get("hp")),
		u.get("hp"),
		u.get("str", 30), u.get("mag", 10), u.get("spd", 28), u.get("def", 20), u.get("res", 20),
		u.get("move"), u.get("movement_type"),
		u.get("weapon_name", "Relic"), u.get("weapon_mt", 0), rng_txt,
		u.get("what_they_do"),
	]

	var has_acted := board.acted_this_turn.has(pid)
	var enemy_in_range := false
	if not has_acted:
		for e in board.enemies:
			if board.can_unit_attack_enemy(u, e, pos):
				enemy_in_range = true
				break
	var atk_check := board.can_unit_attack_statue(u)
	btn_attack.disabled = (not enemy_in_range) and (not atk_check.get("ok", false))
	btn_seize.disabled = not board.can_seize(u)

	if board.in_bounds(hovered_tile):
		var en := board.enemy_at(hovered_tile)
		if not en.is_empty():
			var eid: String = en.get("enemy_id", "")
			var ehp: int = board.enemy_hp.get(eid, en.get("hp"))
			var vantage := _find_attack_vantage_tile(u, en)
			var fc_txt := "Out of reach"
			if vantage != Vector2i(-1, -1) and not has_acted:
				var fc := board.forecast_combat(u, en, vantage)
				var lethal_tag := " [LETHAL]" if fc["kills"] else ""
				fc_txt = "Forecast: %d x%d (%d%%)%s | Counter: %d" % [
					fc["u_dmg"], fc["u_hits"], fc["u_hit_pct"], lethal_tag, fc["e_dmg"]
				]
			tile_label.text = "%s (%s) — HP %d/%s | %s\n%s" % [
				en.get("name"), en.get("role"), ehp, en.get("max_hp"), en.get("weapon_name"), fc_txt
			]
		else:
			var mtype: String = u.get("movement_type", "infantry")
			var cost := board.terrain_cost(hovered_tile, mtype)
			var cost_str := "Impassable" if cost >= F00Board.IMPASSABLE else ("Cost %d (wet)" % cost)
			var occ := board.unit_at(hovered_tile)
			var occ_str := (" — " + String(occ.get("name"))) if not occ.is_empty() else ""
			tile_label.text = "Tile (%d, %d): %s  |  %s%s" % [
				hovered_tile.x, hovered_tile.y, board.terrain_name(hovered_tile), cost_str, occ_str
			]
	else:
		tile_label.text = "Hover any enemy or tile to inspect combat forecast & terrain cost."

# --- Mouse Ray-Picking & Camera Input ---------------------------------------

## The character drawn under the mouse, as the tile they stand on ((-1,-1) if none).
func _pick_character(ray_o: Vector3, ray_d: Vector3) -> Vector2i:
	var best_t := INF
	var best_tile := Vector2i(-1, -1)
	var tiles: Array[Vector2i] = []
	for pid in board.unit_positions:
		tiles.append(board.unit_positions[pid])
	for eid in board.enemy_positions:
		if board.enemy_alive.get(eid, false):
			tiles.append(board.enemy_positions[eid])
	for tile in tiles:
		if not board.in_bounds(tile):
			continue
		var feet := board.tile_world_center(tile)
		var body := AABB(feet - Vector3(BODY_SIZE.x * 0.5, 0.0, BODY_SIZE.z * 0.5), BODY_SIZE)
		var hit = body.intersects_ray(ray_o, ray_d)
		if hit != null and ray_o.distance_to(hit) < best_t:
			best_t = ray_o.distance_to(hit)
			best_tile = tile
	return best_tile

func _pick_tile_under_mouse(screen_pos: Vector2) -> Vector2i:
	if camera == null:
		return Vector2i(-1, -1)
	var ray_o := camera.project_ray_origin(screen_pos)
	var ray_d := camera.project_ray_normal(screen_pos)
	if abs(ray_d.y) < 1e-5:
		return Vector2i(-1, -1)

	var character := _pick_character(ray_o, ray_d)
	if character != Vector2i(-1, -1):
		return character

	var best_t := INF
	var best_tile := Vector2i(-1, -1)

	if not board.statue_destroyed:
		var statue_box := AABB(Vector3(9.05, F00Board.Z_TEMPLE_FLOOR, 1.05), Vector3(0.9, 3.1, 0.9))
		var hit_pos = statue_box.intersects_ray(ray_o, ray_d)
		if hit_pos != null:
			best_t = ray_o.distance_to(hit_pos)
			best_tile = F00Board.STATUE_POS

	for row in board.height:
		for col in board.width:
			var y := board.get_tile_surface_y(col, row)
			var t := (y - ray_o.y) / ray_d.y
			if t <= 0.0 or t >= best_t:
				continue
			var hit := ray_o + ray_d * t
			if hit.x >= float(col) and hit.x <= float(col + 1) and hit.z >= float(row) and hit.z <= float(row + 1):
				best_t = t
				best_tile = Vector2i(col, row)
	return best_tile

func _process(delta: float) -> void:
	elapsed += delta
	for item in flicker_lights:
		var light: OmniLight3D = item["light"]
		var base: float = item["base"]
		var ph: float = item["phase"]
		var mod := 1.0 + 0.08 * sin(elapsed * 7.3 + ph) + 0.05 * sin(elapsed * 13.1 + ph * 2.0)
		light.light_energy = base * mod

	var move_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT):
		move_dir.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		move_dir.x += 1.0
	if Input.is_key_pressed(KEY_UP):
		move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN):
		move_dir.y += 1.0

	var dirty := false
	if move_dir != Vector2.ZERO:
		var forward := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
		var world_move := (right * move_dir.x - forward * move_dir.y).normalized()
		cam_target += world_move * 10.0 * delta
		cam_target.x = clamp(cam_target.x, 0.0, 24.0)
		cam_target.z = clamp(cam_target.z, 0.0, 16.0)
		dirty = true

	if Input.is_key_pressed(KEY_Q):
		cam_yaw -= 1.2 * delta
		dirty = true
	if Input.is_key_pressed(KEY_E):
		cam_yaw += 1.2 * delta
		dirty = true

	if dirty:
		camera_touched = true
		_update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if dragging_pan:
			var mm := event as InputEventMouseMotion
			var forward := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
			var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
			var scale_pan := cam_dist * 0.0014
			cam_target += (-right * mm.relative.x + forward * mm.relative.y) * scale_pan
			cam_target.x = clamp(cam_target.x, 0.0, 24.0)
			cam_target.z = clamp(cam_target.z, 0.0, 16.0)
			camera_touched = true
			_update_camera()
		else:
			var tile := _pick_tile_under_mouse(event.position)
			if tile != hovered_tile:
				hovered_tile = tile
				if board.in_bounds(tile):
					cursor_mesh_inst.visible = true
					cursor_mesh_inst.position = board.tile_world_center(tile, 0.03)
					cursor_mesh_inst.rotation.x = board.get_tile_pitch_rad(tile.x, tile.y)
				else:
					cursor_mesh_inst.visible = false
				_update_path_preview()
				_refresh_hud()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging_pan = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = max(7.0, cam_dist - 1.5)
			camera_touched = true
			_update_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = min(MAX_DIST, cam_dist + 1.5)
			camera_touched = true
			_update_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var tile := _pick_tile_under_mouse(mb.position)
			if board.in_bounds(tile):
				_handle_tile_click(tile)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			_undo_selected_move()

	elif event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_R:
			_frame_map()
		elif key.keycode == KEY_G and grid_layer:
			grid_layer.visible = not grid_layer.visible
		elif key.keycode == KEY_A:
			_attack_action()
		elif key.keycode == KEY_Z:
			_seize_temple()
		elif key.keycode == KEY_N or key.keycode == KEY_ENTER:
			_next_turn()
		elif key.keycode == KEY_BACKSPACE:
			_undo_selected_move()
		else:
			var idx := key.keycode - KEY_1
			if idx >= 0 and idx < board.units.size():
				_select_unit(idx)

func _on_window_resized() -> void:
	if not camera_touched:
		_frame_map()

## The opening view: as close as the camera can come with every tile that can be stood on clear of the info panels.
func _frame_map() -> void:
	camera_touched = false
	cam_target = DEFAULT_TARGET
	cam_yaw = DEFAULT_YAW
	cam_pitch = DEFAULT_PITCH
	cam_dist = DEFAULT_DIST
	while cam_dist < MAX_DIST:
		for step in 17:
			cam_target.z = DEFAULT_TARGET.z + step * 0.4
			_update_camera()
			if _map_is_clear():
				return
		cam_dist += 1.0
	cam_target = DEFAULT_TARGET          # a window too small to fit it all: the plain view
	cam_dist = DEFAULT_DIST
	_update_camera()

func _map_is_clear() -> bool:
	var view := get_viewport().get_visible_rect().grow(-4.0)
	for row in board.height:
		for col in board.width:
			var tile := Vector2i(col, row)
			if board.raw_symbol(tile) in ["x", "c"]:
				continue
			for up in [0.0, BODY_SIZE.y]:
				var p := camera.unproject_position(board.tile_world_center(tile, up))
				if not view.has_point(p):
					return false
				for panel in hud_panels:
					if panel.get_global_rect().has_point(p):
						return false
	return true

func _update_camera() -> void:
	if camera == null:
		return
	var offset := Vector3(
		sin(cam_yaw) * cos(cam_pitch),
		sin(cam_pitch),
		cos(cam_yaw) * cos(cam_pitch)
	) * cam_dist
	camera.position = cam_target + offset
	camera.look_at(cam_target, Vector3.UP)
