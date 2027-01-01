extends Node2D
## The battle map's 2D drawing: the painted ground, the image, unit and enemy tokens, the move-range tint, the Huma's
## shadow, mine markers, the status and message lines, the forecast panel and the action menu.
##
## It owns no rules. The battle (map_grid.gd) decides what happens and tells the view through the calls below; the
## view reads the battle's state to draw it and never changes it. A 3D board (or any other look) can stand in for
## this script by answering the same calls. The battle runs without a view at all (a map that never entered the tree),
## which is what keeps the rules testable on their own.
##
## The one handle the view keeps on the battle's data is each enemy's `token` slot (enemy instances are the battle's
## dictionaries; the slot holds this view's nodes for that enemy, and the battle never reads it).

const CELL_SIZE := 32
const MAP_MARGIN := 48.0             # where every map scene puts its top left corner in the 1152x648 window
const FORECAST_X_GAP := 36

const ForecastView := preload("res://scripts/forecast_view.gd")
const MapPainterScript := preload("res://scripts/map_painter.gd")
const ImageFigureScript := preload("res://scripts/image_figure.gd")
const ActionMenuScript := preload("res://scripts/action_menu.gd")

## Combined legend across every map's symbol vocabulary -- each map only ever uses its own subset. The painter draws
## the ground; these plain colours stay on the hidden tile rects for tools and tests.
const LEGEND := {
	".": Color("cac6bc"), # court (f00)
	"a": Color("b8b4a8"), # the span, one tile (f00)
	"T": Color("8b8377"), # high terrace (f00)
	"x": Color("3d3a35"), # wall face / temple, impassable (f00)
	"W": Color("a0623c"), # the wall, Enmet turn 1 (f00)
	"g": Color("5e8c5a"), # planted terrace (f00)
	"t": Color("aca89c"), # stair (f00)
	"S": Color("2a2723"), # the image / statue (f00)
	"*": Color("d1a851"), # seize, Sargath only (f00)
	"c": Color("4a7fa3"), # channel (f00)
	"r": Color("6b5d4f"), # rooftop, flying only (a02)
	"b": Color("4a4740"), # building, impassable (a02)
	"d": Color("9c9484"), # wide street (a02)
	"s": Color("7d7568"), # narrow street, foot only (a02)
	"p": Color("b5a892"), # crowd plaza / deploy zone (a02)
	"D": Color("c4443a"), # defend point (a02)
	"i": Color("5c5850"), # cloister, indoor (a03)
	"o": Color("8fa3a8"), # open ward, cold (a03)
	"u": Color("6e655a"), # rubble, cold (a03)
	"R": Color("d4af37"), # reliquary (a03)
	"E": Color("4a8f5c"), # escape tile (a03)
	"v": Color("7a6c5c"), # a breach: a wall a Sapper has brought down
	"f": Color("3f5e3a"), # forest or grove: slow going, cover (templates)
	"z": Color("d9bf8a"), # sand: slow for horses (templates)
	"F": Color("6f9aa8"), # ford: foot and wings only
	"h": Color("4f6e3f"), # hedgerow: no horses
	"k": Color("a9906c"), # arcade or souk: covered, no wings
	"m": Color("6f6b62"), # miasma: hurts to stand in
	"n": Color("c9dbe0"), # ice
}

const REACHABLE_TINT := Color(0.35, 0.65, 1.0, 0.45)
const ORIGIN_TINT := Color(1.0, 0.9, 0.3, 0.7)
const TOKEN_COLOR := Color(0.15, 0.15, 0.18, 0.9)
const TOKEN_SELECTED_COLOR := Color(1.0, 0.85, 0.2, 0.95)
const TOKEN_MOVED_COLOR := Color(0.35, 0.35, 0.4, 0.9)
const FORM_ANGEL_COLOR := Color(0.78, 0.62, 0.15, 0.95)     # a bearer in the angel's form
const FORM_DEMON_COLOR := Color(0.55, 0.1, 0.14, 0.95)      # ... and in the demon's
const SHADOW_TINT := Color(0.25, 0.1, 0.4, 0.35)       # the Huma's shadow
const ENEMY_TOKEN_COLOR := Color(0.55, 0.12, 0.12, 0.95)
const NEUTRAL_TOKEN_COLOR := Color(0.62, 0.55, 0.18, 0.95) # a bribed enemy: stood down for the map
const MINE_COLOR := Color("c4443a")
const SURVEYOR_COLOR := Color(0.91, 0.76, 0.29, 0.95)
const VISIT_COLOR := Color(0.95, 0.78, 0.25)
const HEAD_COLOR := Color("d8d3c4")                       # stand-ins for the shrine's stone heads, its door and the saint
const HEAD_SPOKEN_COLOR := Color("77736a")
const DOOR_COLOR := Color("6a4a2c")
const CAPTIVE_COLOR := Color(0.86, 0.84, 0.74, 0.95)

var map: Node2D = null                 # the battle (map_grid.gd)
var tile_rects: Dictionary = {}        # Vector2i -> ColorRect: each tile's plain colour, hidden under the painter
var painter: Node2D = null             # the painted ground (map_painter.gd)
var image_figure: Node2D = null        # THE IMAGE on the maps where canon shows it (maps.image_*)
var shadow_layer: Node2D = null        # the Huma's shadow
var highlight_layer: Node2D = null     # the selected unit's move range
var unit_tokens: Dictionary = {}       # punit_id -> {container: Node2D, bg: ColorRect}
var mine_markers: Dictionary = {}      # Vector2i -> the marker node
var visit_markers: Dictionary = {}     # Vector2i -> the frame round a door to knock on
var head_markers: Dictionary = {}      # Vector2i (where to stand) -> the giant head's stand-in, on the tile above
var door_markers: Array = []           # the closed door's stand-ins
var info_label: Label = null           # the message line: what just happened
var status_label: Label = null         # the status line: turn, objective, controls
var forecast_label: RichTextLabel = null
var action_menu: PanelContainer = null  # Space / right-click: the selected unit's actions as a list (see action_menu.gd)

func setup(owner_map: Node2D) -> void:
	map = owner_map

# ------------------------------------------------------------------ building

## The ground, the axis numbers, the image, and the two tint layers, in that order (later children draw on top).
func build_ground() -> void:
	painter = MapPainterScript.new()
	var pal = map.map_row.get("palette")
	painter.setup(map, "balkan" if pal == null else str(pal))
	add_child(painter)
	var grid: Array = map.grid
	for row in grid.size():
		var line: String = grid[row]
		for col in line.length():
			var rect := _flat_rect()
			rect.color = LEGEND.get(line[col], Color.MAGENTA)     # magenta = unmapped symbol, should never show
			rect.size = Vector2(CELL_SIZE - 1, CELL_SIZE - 1)
			rect.position = Vector2(col * CELL_SIZE, row * CELL_SIZE)
			rect.visible = false            # the painter shows the ground; the rect keeps the tile's plain colour for tools and tests
			add_child(rect)
			tile_rects[Vector2i(col, row)] = rect
	var width: int = grid[0].length() if not grid.is_empty() else 0
	for col in width:
		_add_label(str(col), Vector2(col * CELL_SIZE + 6, -20))
	for row in grid.size():
		_add_label(str(row), Vector2(-24, row * CELL_SIZE + 4))
	_build_image()
	shadow_layer = Node2D.new()
	add_child(shadow_layer)
	highlight_layer = Node2D.new()
	add_child(highlight_layer)

## A plain coloured rectangle the mouse passes through. A ColorRect takes clicks by default, so without this the tints and
## tokens would swallow every click meant for the tile under them.
func _flat_rect() -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _build_image() -> void:
	var stage = map.map_row.get("image_stage")
	if stage == null:
		return
	var row: Dictionary = map.map_row
	var fig: Node2D = ImageFigureScript.new()
	fig.stage = int(stage)
	fig.size = Vector2(int(row["image_w"]) * CELL_SIZE, int(row["image_h"]) * CELL_SIZE)
	fig.position = Vector2(int(row["image_col"]) * CELL_SIZE, int(row["image_row"]) * CELL_SIZE)
	add_child(fig)
	image_figure = fig

func _add_label(text: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", 12)
	add_child(label)

## The status line under the map; the forecast panel beside it, with the message line below that (under the map, the
## message fell off the bottom of the window on any map 14 tiles tall); and the action menu.
func build_hud() -> void:
	var grid: Array = map.grid
	var hud := VBoxContainer.new()
	hud.position = Vector2(0, grid.size() * CELL_SIZE + 16)
	hud.custom_minimum_size = Vector2(maxf(grid[0].length() * CELL_SIZE, 640.0), 0)
	hud.add_theme_constant_override("separation", 6)
	add_child(hud)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.custom_minimum_size = Vector2(hud.custom_minimum_size.x, 0)
	status_label.text = map.status_text
	hud.add_child(status_label)

	forecast_label = RichTextLabel.new()
	forecast_label.bbcode_enabled = true
	forecast_label.scroll_active = false
	forecast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	forecast_label.position = Vector2(grid[0].length() * CELL_SIZE + FORECAST_X_GAP, 0)
	forecast_label.size = Vector2(maxf(300.0, 1152.0 - MAP_MARGIN - forecast_label.position.x - 8.0), 440)
	forecast_label.visible = false
	add_child(forecast_label)

	# the message sits at the bottom of the window, right of the map and the controls, and grows upwards
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(maxf(forecast_label.position.x, hud.custom_minimum_size.x + FORECAST_X_GAP), 0)
	box.size = Vector2(1152.0 - MAP_MARGIN - 8.0 - box.position.x, 648.0 - MAP_MARGIN - 8.0)
	add_child(box)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_label.add_theme_font_size_override("font_size", 14)
	info_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	info_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_label.text = map.info_text
	box.add_child(info_label)

	action_menu = ActionMenuScript.new()
	action_menu.chosen.connect(func(key: int): map._press(key))
	add_child(action_menu)

# ------------------------------------------------------------------ text

func show_info(text: String) -> void:
	if info_label != null:
		info_label.text = text

func show_status(text: String) -> void:
	if status_label != null:
		status_label.text = text

## The forecast panel for one exchange (map_grid's _forecast_info), or hidden when `info` is empty.
func show_forecast(info: Dictionary) -> void:
	if forecast_label == null:
		return
	if info.is_empty():
		forecast_label.visible = false
		return
	forecast_label.text = ForecastView.bbcode(info)
	forecast_label.visible = true

# ------------------------------------------------------------------ the ground

## Recolours every tile from the battle's current terrain (a fallen wall, a breach, the broken statue) and repaints.
func refresh_ground() -> void:
	for pos in tile_rects:
		tile_rects[pos].color = LEGEND.get(map._effective_symbol(pos), Color.MAGENTA)
	if painter != null:
		painter.repaint()

## The image breaks: the same silhouette, fallen.
func break_image() -> void:
	if image_figure != null:
		image_figure.broken = true
		image_figure.queue_redraw()

## The selected unit's reach (map.current_reachable), the tile they stand on marked.
func show_reachable() -> void:
	if highlight_layer == null:
		return
	for child in highlight_layer.get_children():
		child.queue_free()
	for pos in map.current_reachable:
		var rect := _flat_rect()
		rect.color = ORIGIN_TINT if pos == map.origin else REACHABLE_TINT
		rect.size = Vector2(CELL_SIZE - 1, CELL_SIZE - 1)
		rect.position = _tile_px(pos)
		highlight_layer.add_child(rect)

## The Huma's shadow over these tiles (an empty list clears it).
func show_shadow(tiles: Array) -> void:
	if shadow_layer == null:
		return
	for child in shadow_layer.get_children():
		child.queue_free()
	for tile in tiles:
		var rect := _flat_rect()
		rect.color = SHADOW_TINT
		rect.size = Vector2(CELL_SIZE - 1, CELL_SIZE - 1)
		rect.position = _tile_px(tile)
		shadow_layer.add_child(rect)

func add_mine(tile: Vector2i) -> void:
	var marker := _flat_rect()
	marker.color = MINE_COLOR
	marker.size = Vector2(12, 12)
	marker.position = Vector2(tile.x * CELL_SIZE + (CELL_SIZE - 12) / 2.0, tile.y * CELL_SIZE + (CELL_SIZE - 12) / 2.0)
	add_child(marker)
	mine_markers[tile] = marker

func remove_mine(tile: Vector2i) -> void:
	if mine_markers.has(tile):
		mine_markers[tile].queue_free()
		mine_markers.erase(tile)

func clear_mines() -> void:
	for marker in mine_markers.values():
		marker.queue_free()
	mine_markers.clear()

## A door to knock on (maps.visits): a plain gold frame until someone has called.
func add_visit(tile: Vector2i) -> void:
	var mark := ReferenceRect.new()
	mark.editor_only = false
	mark.border_color = VISIT_COLOR
	mark.border_width = 3.0
	mark.size = Vector2(CELL_SIZE - 3, CELL_SIZE - 3)
	mark.position = _tile_px(tile) + Vector2(1, 1)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	visit_markers[tile] = mark

func remove_visit(tile: Vector2i) -> void:
	if visit_markers.has(tile):
		visit_markers[tile].queue_free()
		visit_markers.erase(tile)

## The heads, the closed door and whoever is behind it (maps.heads, door_tiles, captive). Plain stand-ins.
func build_shrine() -> void:
	for tile in map.head_tiles:
		var face := _flat_rect()
		face.color = HEAD_COLOR
		face.size = Vector2(CELL_SIZE - 4, CELL_SIZE - 2)
		face.position = _tile_px(tile + Vector2i(0, -1)) + Vector2(2, 1)
		for part in [Rect2(6, 9, 5, 4), Rect2(17, 9, 5, 4), Rect2(13, 12, 3, 7), Rect2(8, 22, 12, 4)]:      # eyes, nose, mouth
			var dark := _flat_rect()
			dark.color = Color(0.16, 0.15, 0.13)
			dark.position = part.position
			dark.size = part.size
			face.add_child(dark)
		add_child(face)
		head_markers[tile] = face
		add_visit(tile)
	for tile in map.door_tiles:
		var leaf := _flat_rect()
		leaf.color = DOOR_COLOR
		leaf.size = Vector2(CELL_SIZE - 2, CELL_SIZE - 2)
		leaf.position = _tile_px(tile) + Vector2(1, 1)
		add_child(leaf)
		door_markers.append(leaf)
	if map.captive() != "":
		_token(map.seize_pos, map.captive(), CAPTIVE_COLOR).container.get_child(1).add_theme_color_override("font_color", Color.BLACK)

func mark_head_spoken(tile: Vector2i) -> void:
	remove_visit(tile)
	head_markers[tile].color = HEAD_SPOKEN_COLOR

func open_door() -> void:
	for leaf in door_markers:
		leaf.queue_free()
	door_markers.clear()

## The crown's surveyor at the camp (writ maps).
func add_surveyor(tile: Vector2i) -> void:
	var mark := _flat_rect()
	mark.size = Vector2(10, 10)
	mark.position = Vector2(tile.x * CELL_SIZE + CELL_SIZE - 14, tile.y * CELL_SIZE + 4)
	mark.color = SURVEYOR_COLOR
	add_child(mark)

# ------------------------------------------------------------------ tokens

## One token per placed unit at their current position, drawn after highlight_layer so movement-range tints never
## hide who's who. Each token is a small container Node2D so moving a unit only means updating one .position.
func draw_unit_tokens() -> void:
	for unit in map.units:
		var pid = unit.get("punit_id")
		if map.unit_positions.has(pid):
			add_unit_token(unit)

func add_unit_token(unit: Dictionary) -> void:
	var pid = unit.get("punit_id")
	var t := _token(map.unit_positions[pid], String(unit.get("name", "?")), TOKEN_COLOR)
	if not map._is_flashback() and Progression.is_known_unit(pid):
		var birth := Patrons.birth_of_unit(pid)
		var sg := Patrons.make_sigil(Patrons.patron_for(str(birth["sign"]), int(birth["day"])), Patrons.side_of(Patrons.lean_of_unit(pid)), 5.0)
		if sg != null:
			sg.position = Vector2(CELL_SIZE - 9, 9)         # the pact mark: their patron's seal, in the hand of the side they lean to
			t.container.add_child(sg)
	unit_tokens[pid] = t

func move_unit_token(pid: String) -> void:
	var token = unit_tokens.get(pid)
	if token and map.unit_positions.has(pid):
		token.container.position = _tile_px(map.unit_positions[pid])

func remove_unit_token(pid: String) -> void:
	var token = unit_tokens.get(pid)
	if token:
		token.container.queue_free()
	unit_tokens.erase(pid)

## A unit's token colour: selected, in a patron's form, spent for the turn, or ready.
func refresh_unit_token(idx: int) -> void:
	if idx < 0 or idx >= map.units.size():
		return
	var pid = map.units[idx].get("punit_id", "")
	var token = unit_tokens.get(pid)
	if token == null:
		return
	if idx == map.selected_unit_index:
		token.bg.color = TOKEN_SELECTED_COLOR
	elif map.morphs.has(pid):
		token.bg.color = FORM_ANGEL_COLOR if map.morphs[pid]["side"] == "angel" else FORM_DEMON_COLOR
	elif map.moved_this_turn.has(pid):
		token.bg.color = TOKEN_MOVED_COLOR
	else:
		token.bg.color = TOKEN_COLOR

## Mirrors the unit tokens for one enemy instance, in ENEMY_TOKEN_COLOR (NEUTRAL_TOKEN_COLOR once bribed).
func add_enemy_token(inst: Dictionary) -> void:
	var t := _token(inst.pos, String(inst.archetype.get("name", "?")), ENEMY_TOKEN_COLOR)
	if not map._is_flashback() and (inst.kind == "boss" or inst.archetype.get("named_id") != null or inst.archetype.get("patron_id") != null):
		var b := Patrons.birth_of_enemy(inst.archetype, map._enemy_key(inst))       # the pact-holders carry their patron's seal
		var sg := Patrons.make_sigil(Patrons.patron_for(str(b["sign"]), int(b["day"])), Patrons.side_of(Patrons.lean_of_enemy(b)), 5.0)
		if sg != null:
			sg.position = Vector2(CELL_SIZE - 9, 9)
			t.container.add_child(sg)
	inst.token = t
	if inst.get("neutral", false):
		t.bg.color = NEUTRAL_TOKEN_COLOR

func move_enemy_token(inst: Dictionary) -> void:
	if inst.token.has("container"):
		inst.token.container.position = _tile_px(inst.pos)

func remove_enemy_token(inst: Dictionary) -> void:
	if inst.token.has("container"):
		inst.token.container.queue_free()
	inst.token = {}

## A bribed enemy stands down: its token turns NEUTRAL_TOKEN_COLOR.
func mark_enemy_neutral(inst: Dictionary) -> void:
	if inst.token.has("bg"):
		inst.token.bg.color = NEUTRAL_TOKEN_COLOR

func _token(tile: Vector2i, name: String, color: Color) -> Dictionary:
	var container := Node2D.new()
	container.position = _tile_px(tile)
	add_child(container)
	var bg := _flat_rect()
	bg.size = Vector2(CELL_SIZE - 6, CELL_SIZE - 6)
	bg.position = Vector2(3, 3)
	bg.color = color
	container.add_child(bg)
	var label := Label.new()
	label.text = name.substr(0, 2)
	label.size = bg.size
	label.position = bg.position
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color.WHITE)
	container.add_child(label)
	return {"container": container, "bg": bg}

# ------------------------------------------------------------------ input help

## The tile under the mouse (may be off the map; the battle checks).
func tile_under_mouse() -> Vector2i:
	return tile_at(get_local_mouse_position())

## The tile a mouse event landed on.
func tile_of_event(event: InputEventMouse) -> Vector2i:
	return tile_at((make_input_local(event) as InputEventMouse).position)

func tile_at(local: Vector2) -> Vector2i:
	return Vector2i(int(floor(local.x / CELL_SIZE)), int(floor(local.y / CELL_SIZE)))

func menu_is_open() -> bool:
	return action_menu != null and action_menu.is_open()

func menu_key(keycode: int) -> void:
	action_menu.handle_key(keycode)

func close_menu() -> void:
	action_menu.close()

## Opens the action menu beside `tile`, or at the mouse when `at_mouse`.
func open_menu(entries: Array, tile: Vector2i, title: String, at_mouse: bool) -> void:
	if action_menu == null:
		return
	var at := get_local_mouse_position() if at_mouse else Vector2((tile.x + 1) * CELL_SIZE + 4, tile.y * CELL_SIZE)
	action_menu.open(entries, at, title)

func _tile_px(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * CELL_SIZE, tile.y * CELL_SIZE)
