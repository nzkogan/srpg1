extends Control
## The map gallery (M on the overworld): every template map (canon maps.template = 'yes') with a painted preview, its
## palette, objective and design note. Enter (or a double click) plays the highlighted one as a try-out; Escape goes
## back to the overworld.
##
## Templates are starting points for real chapter maps: generic ground (forest crossing, town, castle, gorge, port,
## medina, kasbah, cave) to copy, edit and give to a chapter. Playing one never touches the campaign: the playthrough
## is held aside first (SaveGame.hold) and put back when the overworld opens again (SaveGame.release), and the
## autosave is left alone meanwhile.

const OVERWORLD_SCENE := "res://scenes/overworld.tscn"
const MapPainterScript := preload("res://scripts/map_painter.gd")
const PREVIEW_SCALE := 0.8
const VERBS := {"seize": "Seize the marked tile", "defend": "Hold the marked tile", "survive": "Survive",
	"escape": "Reach the exit", "escort": "Bring the wagons out", "rout": "Defeat every enemy", "beat_bosses": "Bring down every boss", "retrieve": "Take the prize and get out, or slay its guardian"}

## Tests switch this off so a launch doesn't swap the scene mid-check.
var leave_on_launch := true

var templates: Array = []      # maps rows, template = 'yes', sorted by map_id
var _index := 0
var _list: ItemList
var _detail: RichTextLabel
var _preview_box: Control
var _preview: Node2D = null

## What the preview painter reads: the grid as written, and the map's id for its brush seed.
class Preview:
	extends Node
	var grid: Array[String] = []
	var map_id := ""

static func template_rows() -> Array:
	var out: Array = []
	for r in Canon.get_table("maps"):
		if str(r.get("template", "no")) == "yes":
			out.append(r)
	out.sort_custom(func(a, b): return str(a["map_id"]) < str(b["map_id"]))
	return out

static func load_grid(map_id: String) -> Array[String]:
	var rows: Array[String] = []
	var f := FileAccess.open("res://data/maps/%s.txt" % map_id, FileAccess.READ)
	if f == null:
		return rows
	while not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("#") or line.strip_edges().is_empty():
			continue
		rows.append(line)
	return rows

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	templates = template_rows()
	_build_ui()
	for r in templates:
		_list.add_item("%s   (%s)" % [str(r.get("title", r["map_id"])).trim_prefix("Template: "), r.get("palette", "")])
	if not templates.is_empty():
		select(0)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1d1b19")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)
	var title := Label.new()
	title.text = "Map gallery: templates to build chapters from"
	title.add_theme_font_size_override("font_size", 20)
	page.add_child(title)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	page.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	body.add_child(left)
	_list = ItemList.new()
	_list.focus_mode = Control.FOCUS_NONE
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(select)
	_list.item_activated.connect(func(i): select(i); launch())
	left.add_child(_list)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = true
	_detail.custom_minimum_size = Vector2(380, 150)
	left.add_child(_detail)
	_preview_box = Control.new()
	_preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_box.clip_contents = true
	body.add_child(_preview_box)
	var footer := Label.new()
	footer.text = "Up/Down choose, Enter plays it as a try-out (the campaign is untouched), Escape returns to the overworld."
	footer.modulate = Color("a8a49c")
	page.add_child(footer)

func select(i: int) -> void:
	if templates.is_empty():
		return
	_index = clampi(i, 0, templates.size() - 1)
	_list.select(_index)
	var r: Dictionary = templates[_index]
	var verb := str(r.get("objective_verb", ""))
	var goal: String = VERBS.get(verb, verb.capitalize())
	if int(r.get("turn_limit", 0)) > 0:
		goal += " (%d turns)" % int(r["turn_limit"])
	_detail.text = "[b]%s[/b]\n%s palette, %dx%d\n%s\n\n[color=#b8b2a6]%s[/color]" % [
		str(r.get("title", "")).trim_prefix("Template: ").capitalize(), str(r.get("palette", "")).capitalize(),
		int(r.get("width", 0)), int(r.get("height", 0)), goal, str(r.get("design_note", "")).trim_prefix("DRAFTED 2026-11-30 (template). ")]
	_show_preview(str(r["map_id"]), str(r.get("palette", "balkan")))

func _show_preview(map_id: String, palette: String) -> void:
	if _preview != null:
		_preview.queue_free()
		_preview = null
	var src := Preview.new()
	src.grid = load_grid(map_id)
	src.map_id = map_id
	var painter: Node2D = MapPainterScript.new()
	painter.setup(src, palette)
	painter.add_child(src)           # owned by the painter, freed with it
	painter.scale = Vector2(PREVIEW_SCALE, PREVIEW_SCALE)
	painter.z_index = 0
	_preview_box.add_child(painter)
	_preview = painter

## Plays the highlighted template, the playthrough held aside until the overworld opens again.
func launch() -> String:
	if templates.is_empty():
		return ""
	var path := "res://scenes/%s.tscn" % templates[_index]["map_id"]
	if not ResourceLoader.exists(path):
		return ""
	SaveGame.hold()
	if leave_on_launch:
		get_tree().change_scene_to_file(path)
	return path

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match (event as InputEventKey).keycode:
		KEY_UP:
			select(_index - 1)
		KEY_DOWN:
			select(_index + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			launch()
		KEY_ESCAPE:
			get_tree().change_scene_to_file(OVERWORLD_SCENE)
