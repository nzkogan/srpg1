extends Control
## The scene screen (canon scenes tab): the scenes the Scenes autoload has queued, then on to wherever it was told (the
## chapter's map, or back to the overworld). A scene with a script (game/dialogue/<scene_id>.txt) plays line by line,
## each with its speaker's name and portrait; a scene without one shows its summary as a card. Enter, Space or a click
## goes on; Escape skips what is left, but never past a choice (Scenes.CHOICES), which waits for an answer: click a button,
## press its number, or pick with the arrows and Enter. A scene is marked seen when it is shown, so it plays once.
## A line with stage directions is acted first, on a 3D stage (scene_stage.gd) in place of the backdrop, with the words out of the
## way; Enter skips to the end of the acting. A script with no directions never makes a stage.

const PortraitScript := preload("res://scripts/portrait.gd")
const StageScript := preload("res://scripts/scene_stage.gd")
const BACKDROP_DIR := "res://art/backdrops/"       # <chapter_id>.png (or .jpg / .webp): the painted scene behind the dialogue

var _ids: Array = []
var _index := 0                 # which scene
var _lines: Array = []          # the current scene's script ([] for a summary card)
var _line := 0                  # which line of it

## A script to play by itself, for trying out directions (scenes/acting_demo.tscn): nothing is marked seen or saved, and it
## starts again when it ends.
@export_file("*.txt") var try_script := ""

var _stage: Node3D = null       # the 3D stage, only once a scene has directions
var _acting := false            # the stage is moving and the words are waiting
var _bg: ColorRect
var _box: PanelContainer
var _margin: MarginContainer
var _title: Label
var _speakers: Label
var _body: RichTextLabel
var _footer: Label
var _portrait: Control
var _name: Label
var _backdrop: TextureRect
var _choices: HBoxContainer
var _choosing: Dictionary = {}   # the choice being asked, {} when none is
var _picked := -1                # the option the arrows are on; none at first, so a hurried Enter answers nothing

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.085, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_bg = bg
	_backdrop = TextureRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	_ids = [try_script] if try_script != "" else Scenes.queue.duplicate()
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	_margin = margin
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	page.add_child(_title)
	_speakers = Label.new()
	_speakers.add_theme_font_size_override("font_size", 13)
	_speakers.modulate = Color(0.75, 0.72, 0.65)
	page.add_child(_speakers)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	# the dialogue box: portrait on the left, the speaker's name over the line
	var box := PanelContainer.new()
	_box = box
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.13, 0.12, 0.96)
	style.border_color = Color(0.85, 0.75, 0.45, 0.7)
	style.set_border_width_all(1)
	style.set_content_margin_all(14)
	box.add_theme_stylebox_override("panel", style)
	box.custom_minimum_size = Vector2(0, 196)
	page.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_portrait = PortraitScript.new()
	row.add_child(_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 17)
	_name.modulate = Color(0.95, 0.82, 0.5)
	col.add_child(_name)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 17)
	_body.add_theme_font_size_override("italics_font_size", 17)
	col.add_child(_body)
	_choices = HBoxContainer.new()
	_choices.add_theme_constant_override("separation", 12)
	_choices.visible = false
	page.add_child(_choices)
	_footer = Label.new()
	_footer.add_theme_font_size_override("font_size", 12)
	_footer.modulate = Color(0.6, 0.6, 0.62)
	page.add_child(_footer)
	mouse_filter = Control.MOUSE_FILTER_IGNORE       # or the panels swallow the click that goes on; the choice buttons come later
	for c in find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open_scene()

## Starts the scene at _index (or finishes when there are none left).
func _open_scene() -> void:
	if _index >= _ids.size():
		finish()
		return
	var id: String = _ids[_index]
	_drop_stage()
	if try_script != "":
		_lines = Scenes.read_lines(FileAccess.get_file_as_string(try_script), {})
		_line = 0
		_set_stage({})
		_show()
		return
	Scenes.mark_seen(id)
	var c := Scenes.card(id)
	_title.text = c["title"]
	_speakers.text = ("Speaking: %s" % c["speakers"]) if c["speakers"] != "" else ""
	_backdrop.texture = backdrop_for(str(Scenes.row(id).get("chapter_id", "")))
	_lines = Scenes.script(id)
	_line = 0
	_set_stage(Scenes.speaker_ids(id))
	_show()

## A stage for the current scene, if its script has any directions.
func _set_stage(ids: Dictionary) -> void:
	if not _lines.any(func(l): return l.has("stage")):
		return
	_stage = StageScript.new()
	_stage.ids = ids
	add_child(_stage)
	_bg.visible = false             # the 3D world is drawn behind everything
	_backdrop.visible = false

func _drop_stage() -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	_acting = false
	_margin.visible = true
	_bg.visible = true
	_backdrop.visible = true

func _process(delta: float) -> void:
	if _stage == null:
		return
	_stage.advance(delta)
	if _acting and not _stage.busy():
		_end_acting()

func _end_acting() -> void:
	_stage.settle()
	_acting = false
	_margin.visible = true

## Shows the current line, acting out its directions first.
func _show() -> void:
	_show_words()
	if _stage != null and not _lines.is_empty() and _lines[_line].has("stage"):
		_acting = true
		_margin.visible = false
		_stage.play(_lines[_line]["stage"])

func _show_words() -> void:
	var id: String = _ids[_index]
	if _lines.is_empty():
		var c := Scenes.card(id)
		_box.visible = true
		_portrait.show_speaker("", "")
		_name.text = ""
		_body.text = "%s\n\n[color=#8a8a92]%s[/color]" % [c["text"], c["note"]]
		_footer.text = "Scene %d of %d    Enter continue   Esc skip" % [_index + 1, _ids.size()]
		return
	var l: Dictionary = _lines[_line]
	_box.visible = str(l["text"]) != ""          # nothing more to say: directions after the last line
	_portrait.show_speaker(str(l["speaker_id"]), str(l["name"]))
	_name.text = str(l["name"])
	_body.text = ("[i]%s[/i]" % l["text"]) if l["name"] == "" else str(l["text"])
	_footer.text = "Scene %d of %d, line %d of %d    Enter continue   Esc skip" % [_index + 1, _ids.size(), _line + 1, _lines.size()]
	if str(l["text"]) == "":
		_footer.text = "Enter continue"

## The painted backdrop for a chapter's scenes, or null until one is added.
static func backdrop_for(chapter_id: String) -> Texture2D:
	for ext in ["png", "jpg", "webp"]:
		var path := "%s%s.%s" % [BACKDROP_DIR, chapter_id, ext]
		if chapter_id != "" and ResourceLoader.exists(path):
			return load(path)
	return null

## The next line, or the next scene, or on to the next screen. Returns true when everything has been shown.
func advance() -> bool:
	if not _choosing.is_empty():
		return false
	if _acting:
		_end_acting()
		return false
	if not _lines.is_empty() and _line + 1 < _lines.size():
		_line += 1
		_show()
		return false
	if _ask():
		return false
	_index += 1
	_open_scene()
	return _index >= _ids.size()

## Shows the current scene's choice, if it has one to ask. Returns whether it does.
func _ask() -> bool:
	_choosing = Scenes.open_choice(_ids[_index])
	if _choosing.is_empty():
		return false
	_picked = -1
	for i in _choosing["options"].size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, _choosing["options"][i]["label"]]
		b.disabled = not Scenes.can_afford(_choosing["options"][i])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(choose.bind(i))
		_choices.add_child(b)
	_choices.visible = true
	_footer.text = "You have %d gold.    Click, press a number, or use the arrows and Enter" % GameState.gold
	return true

## Answers the choice and goes on: to any scene the answer has opened, then whatever was next.
func choose(i: int) -> bool:
	if _choosing.is_empty() or i < 0 or i >= _choosing["options"].size() or not Scenes.choose(_ids[_index], i):
		return false
	var flag: String = _choosing["flag"]
	_choosing = {}
	for b in _choices.get_children():
		b.queue_free()
	_choices.visible = false
	var r := Scenes.row(_ids[_index])
	var opened := Scenes.pending(str(r.get("chapter_id", "")), str(r.get("type", ""))).filter(func(id):
		return not _ids.has(id) and flag in str(Scenes.row(id).get("depends_on_flags")))
	for k in opened.size():
		_ids.insert(_index + 1 + k, opened[k])
	_index += 1
	_open_scene()
	return true

func _pick(step: int) -> void:
	var n: int = _choosing["options"].size()
	var at := _picked if _picked >= 0 else (-1 if step > 0 else 0)
	for k in n:
		at = posmod(at + step, n)
		if Scenes.can_afford(_choosing["options"][at]):
			break
	_picked = at
	for k in n:
		_choices.get_child(k).modulate = Color(1.0, 0.85, 0.45) if k == _picked else Color.WHITE

func skip() -> void:
	if not _choosing.is_empty():
		return
	if try_script != "":
		_index = _ids.size()
		finish()
		return
	for i in range(_index, _ids.size()):
		Scenes.mark_seen(_ids[i])
		if not Scenes.open_choice(_ids[i]).is_empty():
			if i != _index:
				_index = i
				_open_scene()
			if _stage != null:
				for l in _lines.slice(_line + 1):      # everyone to where the scene leaves them
					_stage.play(l.get("stage", []))
				_end_acting()
			_line = maxi(_lines.size() - 1, 0)
			_show_words()
			_ask()
			return
	_index = _ids.size()
	finish()

func finish() -> void:
	if try_script != "":
		if is_inside_tree() and get_tree().current_scene == self:
			get_tree().reload_current_scene()
		return
	var dest: String = Scenes.next_path
	Scenes.queue = []
	Scenes.next_path = Scenes.OVERWORLD
	if is_inside_tree() and get_tree().current_scene == self:
		SaveGame.autosave()
		get_tree().change_scene_to_file(dest)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		return
	if not (event is InputEventKey and event.pressed):
		return
	var key: int = (event as InputEventKey).keycode
	if not _choosing.is_empty():
		match key:
			KEY_1, KEY_KP_1:
				choose(0)
			KEY_2, KEY_KP_2:
				choose(1)
			KEY_LEFT, KEY_UP:
				_pick(-1)
			KEY_RIGHT, KEY_DOWN:
				_pick(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				choose(_picked)
		return
	match key:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			advance()
		KEY_ESCAPE:
			skip()
