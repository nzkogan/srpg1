extends Control
## Support conversation viewer & post-chapter "Evening in Camp" screen.
## Pick a unit, pick one of their 17 partners, sit together to spend one of
## the chapter's finite talks (Supports.talk), and read any unlocked scenes.
##
## Keeps all public methods and T/N/R/Esc hotkeys compatible with
## res://tests/test_support_viewer.gd while adding camp atmosphere, portrait
## frames (with placeholders), clear can_talk reasons, and a confirm prompt
## on the Sit & Talk button.

const OVERWORLD_SCENE := "res://scenes/overworld.tscn"
const PORTRAIT_DIR := "res://art/portraits"
const COLUMN_UNITS := 0
const COLUMN_PARTNERS := 1
const INACTIVE_TINT := Color(1, 1, 1, 0.68)
const LOCKED_COLOR := "#8a8a92"
const NEW_COLOR := "#e8c14a"
const EFFECT_COLOR := "#7fc8a0"
const ROMANCE_COLOR := "#e89ab0"

var unit_ids: Array[String] = []
var _unit_names: Dictionary = {}
var _partner_chains: Array[String] = []   # chain ids for the selected unit, in list order

var reveal_all := false
var notice := ""   # the last talk's result, shown above the controls
var _column := COLUMN_UNITS
var _unit_index := 0
var _partner_index := 0
var _rank_paragraph: Dictionary = {}   # rank -> paragraph index of its header in the detail text
var _pending_confirm_chain := ""

var _title: Label
var _talks_badge: Label
var _units_list: ItemList
var _partners_list: ItemList
var _portrait_a: Control
var _portrait_b: Control
var _pair_status_label: Label
var _talk_btn: Button
var _confirm_bar: HBoxContainer
var _confirm_label: Label
var _detail: RichTextLabel
var _footer: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for row in Canon.get_table("units"):
		unit_ids.append(row["unit_id"])
		_unit_names[row["unit_id"]] = row.get("name", row["unit_id"])
	_build_ui()
	select_unit(0)
	if GameState.support_focus != "":
		focus_chain(GameState.support_focus)
		GameState.support_focus = ""

func _build_ui() -> void:
	# Evening-in-camp twilight backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.065, 0.075, 0.105, 1.0)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	# Header: Camp title + Talks Left pill
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	page.add_child(header)

	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 21)
	_title.add_theme_color_override("font_color", Color(0.95, 0.91, 0.82))
	header.add_child(_title)

	_talks_badge = Label.new()
	_talks_badge.add_theme_font_size_override("font_size", 14)
	header.add_child(_talks_badge)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	page.add_child(body)

	_units_list = _make_list(body, "Company", 175)
	_partners_list = _make_list(body, "Companions", 335)
	_units_list.item_selected.connect(func(i: int) -> void: _on_list_clicked(COLUMN_UNITS, i))
	_partners_list.item_selected.connect(func(i: int) -> void: _on_list_clicked(COLUMN_PARTNERS, i))

	# Right pane: Portraits + Talk action bar + Confirm bar + Scene text
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.105, 0.145, 0.95), Color(0.42, 0.35, 0.25, 0.85)))
	body.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 10)
	right_panel.add_child(right_vbox)

	var top_card := HBoxContainer.new()
	top_card.add_theme_constant_override("separation", 12)
	right_vbox.add_child(top_card)

	_portrait_a = _make_portrait_slot()
	_portrait_b = _make_portrait_slot()
	top_card.add_child(_portrait_a)
	top_card.add_child(_portrait_b)

	var status_col := VBoxContainer.new()
	status_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_col.add_theme_constant_override("separation", 6)
	top_card.add_child(status_col)

	_pair_status_label = Label.new()
	_pair_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_pair_status_label.add_theme_font_size_override("font_size", 13)
	status_col.add_child(_pair_status_label)

	_talk_btn = Button.new()
	_talk_btn.text = "Sit & Talk [T]"
	_talk_btn.focus_mode = Control.FOCUS_NONE
	_talk_btn.custom_minimum_size = Vector2(150, 32)
	_talk_btn.pressed.connect(_on_talk_button_pressed)
	status_col.add_child(_talk_btn)

	_confirm_bar = HBoxContainer.new()
	_confirm_bar.visible = false
	_confirm_bar.add_theme_constant_override("separation", 8)
	right_vbox.add_child(_confirm_bar)

	_confirm_label = Label.new()
	_confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_label.add_theme_font_size_override("font_size", 13)
	_confirm_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	_confirm_bar.add_child(_confirm_label)

	var btn_yes := Button.new()
	btn_yes.text = "Confirm"
	btn_yes.focus_mode = Control.FOCUS_NONE
	btn_yes.pressed.connect(_confirm_talk)
	_confirm_bar.add_child(btn_yes)

	var btn_no := Button.new()
	btn_no.text = "Cancel"
	btn_no.focus_mode = Control.FOCUS_NONE
	btn_no.pressed.connect(_cancel_confirm)
	_confirm_bar.add_child(btn_no)

	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(_detail)

	_footer = Label.new()
	_footer.add_theme_font_size_override("font_size", 12)
	_footer.add_theme_color_override("font_color", Color(0.76, 0.78, 0.84))
	page.add_child(_footer)

	for u in unit_ids:
		_units_list.add_item(_unit_names[u])

func _make_panel_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _make_portrait_slot() -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(76, 94)
	frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.15, 0.21, 1.0), Color(0.50, 0.43, 0.31, 0.9)))
	var tex := TextureRect.new()
	tex.name = "Tex"
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(tex)
	var lbl := Label.new()
	lbl.name = "Placeholder"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	frame.add_child(lbl)
	return frame

func _set_portrait(slot: Control, unit_id: String) -> void:
	var tex_rect := slot.get_node("Tex") as TextureRect
	var ph := slot.get_node("Placeholder") as Label
	var loaded: Texture2D = null
	for ext in ["png", "jpg", "webp"]:
		var path := "%s/%s.%s" % [PORTRAIT_DIR, unit_id, ext]
		if ResourceLoader.exists(path):
			loaded = load(path) as Texture2D
			break
	if loaded != null:
		tex_rect.texture = loaded
		tex_rect.visible = true
		ph.visible = false
	else:
		tex_rect.texture = null
		tex_rect.visible = false
		ph.visible = true
		var uname := _name_of(unit_id)
		ph.text = uname.substr(0, 1).to_upper() if uname != "" else "?"

## One column: a small caption over an ItemList. Keyboard focus stays off the
## lists on purpose -- _unhandled_input drives them, so there is one set of keys.
func _make_list(parent: Node, caption: String, width: int) -> ItemList:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(width, 0)
	parent.add_child(col)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.82, 0.77, 0.66))
	col.add_child(label)
	var list := ItemList.new()
	list.focus_mode = Control.FOCUS_NONE
	list.select_mode = ItemList.SELECT_SINGLE
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(list)
	return list

# ------------------------------------------------------------- selection

func select_unit(index: int) -> void:
	_unit_index = clampi(index, 0, unit_ids.size() - 1)
	_units_list.select(_unit_index)
	_units_list.ensure_current_is_visible()
	_rebuild_partners()
	select_partner(0)

func select_partner(index: int) -> void:
	_cancel_confirm()
	if _partner_chains.is_empty():
		_partner_index = 0
		_refresh()
		return
	_partner_index = clampi(index, 0, _partner_chains.size() - 1)
	_partners_list.select(_partner_index)
	_partners_list.ensure_current_is_visible()
	_refresh()

## Jumps to a chain: selects its first unit, then the partner row, and scrolls
## the detail pane to the newest rank reached. False if there is no such chain.
func focus_chain(chain_id: String) -> bool:
	var row: Dictionary = Supports.get_chain_by_id(chain_id)
	if row.is_empty():
		return false
	select_unit(unit_ids.find(row["unit_a_id"]))
	var idx := _partner_chains.find(chain_id)
	_column = COLUMN_PARTNERS
	select_partner(maxi(idx, 0))
	var newest: String = Supports.current_rank(chain_id)
	if _rank_paragraph.has(newest):
		_detail.call_deferred("scroll_to_paragraph", _rank_paragraph[newest])
	return true

## Chains raised by the last won map, in a stable order.
func recent_chains() -> Array:
	var ids: Array = GameState.support_recent.keys()
	ids.sort()
	return ids

## N: the next NEW scene after the current selection, wrapping round.
func next_recent() -> void:
	var ids := recent_chains()
	if ids.is_empty():
		return
	var cur := ids.find(selected_chain())
	focus_chain(ids[(cur + 1) % ids.size()])

func selected_unit() -> String:
	return unit_ids[_unit_index] if not unit_ids.is_empty() else ""

func selected_chain() -> String:
	return _partner_chains[_partner_index] if _partner_index < _partner_chains.size() else ""

func _on_list_clicked(column: int, index: int) -> void:
	_column = column
	if column == COLUMN_UNITS:
		select_unit(index)
	else:
		select_partner(index)

func _rebuild_partners() -> void:
	var unit := selected_unit()
	var rows: Array = []
	for chain_id in Supports.chains_for(unit):
		var can := Supports.can_talk(chain_id)
		rows.append({
			"chain": chain_id,
			"name": _name_of(Supports.partner_of(chain_id, unit)),
			"can_talk": bool(can.get("ok", false)),
			"rank_idx": Supports.RANKS.find(Supports.current_rank(chain_id)),
			"points": Supports.points(chain_id),
		})
	# Talkable pairs first when talks remain, then furthest-along bonds, then points, then alphabetical
	rows.sort_custom(func(a, b):
		if a["can_talk"] != b["can_talk"]:
			return a["can_talk"]
		if a["rank_idx"] != b["rank_idx"]:
			return a["rank_idx"] > b["rank_idx"]
		if a["points"] != b["points"]:
			return a["points"] > b["points"]
		return a["name"] < b["name"]
	)
	_partner_chains.clear()
	_partners_list.clear()
	for r in rows:
		_partner_chains.append(r["chain"])
		_partners_list.add_item(partner_row_text(r["chain"], selected_unit()))

## "Maren   B  8 pts   romance" -- rank (or "--"), banked points, and a romance tag.
func partner_row_text(chain_id: String, unit_id: String) -> String:
	var rank := Supports.current_rank(chain_id)
	var text := "%s   %s   %d pts" % [_name_of(Supports.partner_of(chain_id, unit_id)),
		rank if rank != "" else "--", Supports.points(chain_id)]
	if Supports.is_romance_eligible(chain_id):
		text += "   romance"
	if GameState.support_recent.has(chain_id):
		text += "   NEW"
	return text

func _name_of(unit_id: String) -> String:
	return _unit_names.get(unit_id, unit_id)

# ---------------------------------------------------------------- display

func _refresh() -> void:
	_units_list.modulate = Color.WHITE if _column == COLUMN_UNITS else INACTIVE_TINT
	_partners_list.modulate = Color.WHITE if _column == COLUMN_PARTNERS else INACTIVE_TINT
	_title.text = "Evening in Camp -- %s" % _name_of(selected_unit())

	var left := Supports.talks_left()
	_talks_badge.text = "%d / %d Talks Left" % [left, Supports.TALKS_PER_CHAPTER]
	_talks_badge.add_theme_color_override("font_color", Color(0.95, 0.80, 0.36) if left > 0 else Color(0.55, 0.57, 0.62))

	var chain_id := selected_chain()
	if chain_id != "":
		var row: Dictionary = Supports.get_chain_by_id(chain_id)
		_set_portrait(_portrait_a, String(row.get("unit_a_id", "")))
		_set_portrait(_portrait_b, String(row.get("unit_b_id", "")))
		var can: Dictionary = Supports.can_talk(chain_id)
		var rom_tag := "  |  Romance-eligible" if Supports.is_romance_eligible(chain_id) else ""
		if can.get("ok", false):
			_pair_status_label.text = "Ready to sit together (+%d pts)%s" % [Supports.TALK_POINTS, rom_tag]
			_pair_status_label.add_theme_color_override("font_color", Color(0.52, 0.82, 0.64))
			_talk_btn.disabled = false
		else:
			_pair_status_label.text = "%s%s" % [can.get("reason", "Cannot talk right now."), rom_tag]
			_pair_status_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.66))
			_talk_btn.disabled = true
	else:
		_pair_status_label.text = ""
		_talk_btn.disabled = true

	_detail.text = view_text(chain_id)
	_detail.scroll_to_line(0)
	var new_hint := "   N next new scene (%d)" % GameState.support_recent.size() if not GameState.support_recent.is_empty() else ""
	var controls := "Up/Down choose   Left/Right switch column   T talk (%d left)%s   PgUp/PgDn scroll   R reveal all: %s   Esc back" % \
		[left, new_hint, "ON" if reveal_all else "off"]
	_footer.text = controls if notice == "" else notice + "\n" + controls

## BBCode for one chain: names, signs, progress, then each rank's scene --
## the text if reached (or reveal_all), otherwise a locked line with the
## points it needs. Public so tests can read exactly what the player would see.
func view_text(chain_id: String) -> String:
	if chain_id == "":
		return ""
	var row: Dictionary = Supports.get_chain_by_id(chain_id)
	var a: String = row.get("unit_a_id", "")
	var b: String = row.get("unit_b_id", "")
	var lines: Array[String] = []
	_rank_paragraph.clear()
	lines.append("[b]%s & %s[/b]" % [_esc(_name_of(a)), _esc(_name_of(b))])
	var signs: Array = Supports.sign_names(chain_id)
	if signs.size() == 2 and signs[0] != "" and signs[1] != "":
		lines.append("[i]%s and %s[/i]" % [_esc(signs[0]), _esc(signs[1])])
	lines.append(_progress_line(chain_id))
	lines.append("")

	var reached := Supports.RANKS.find(Supports.current_rank(chain_id))
	var top := Supports.RANKS.find(Supports.max_rank(chain_id))
	for i in range(0, top + 1):
		var rank: String = Supports.RANKS[i]
		var text: String = Supports.scene_text(chain_id, rank)
		if text == "":
			continue
		if i <= reached or reveal_all:
			var tag := "" if i <= reached else "  [color=%s](not reached yet)[/color]" % LOCKED_COLOR
			var is_new: bool = GameState.support_recent.get(chain_id, "") == rank
			if is_new:
				tag = "  [color=%s]NEW[/color]" % NEW_COLOR
			_rank_paragraph[rank] = lines.size()
			lines.append("[b]Rank %s[/b]%s" % [rank, tag])
			lines.append(_effect_line(rank))
			lines.append(_esc(text))
		else:
			lines.append("[color=%s]Rank %s -- locked (%d points)%s[/color]" % [
				LOCKED_COLOR, rank, Supports.POINTS_FOR_RANK[rank], _effect_suffix(rank)])
		lines.append("")
	return "\n".join(lines).strip_edges()

## "Effect: +5 hit/avoid, +1 crit/dodge within 2 tiles" under a rank's header.
func _effect_line(rank: String) -> String:
	var text := Supports.effect_text(Supports.rank_effect(rank))
	if text == "":
		return "[color=%s]Effect: none at this rank[/color]" % LOCKED_COLOR
	return "[color=%s]Effect: %s within %d tiles[/color]" % [EFFECT_COLOR, text, Supports.EFFECT_RANGE]

func _effect_suffix(rank: String) -> String:
	var text := Supports.effect_text(Supports.rank_effect(rank))
	return " -- %s" % text if text != "" else ""

func _progress_line(chain_id: String) -> String:
	var rank := Supports.current_rank(chain_id)
	var pts := Supports.points(chain_id)
	var left := Supports.points_to_next(chain_id)
	var kind := "romance-eligible (can reach S)" if Supports.is_romance_eligible(chain_id) \
		else "platonic (tops out at A)"
	var status := "No rank yet" if rank == "" else "Rank %s" % rank
	var now := Supports.effect_text(Supports.rank_effect(rank))
	var effect := "\nIn battle now: %s within %d tiles of each other" % [now, Supports.EFFECT_RANGE] if now != "" \
		else "\nIn battle now: no bonus yet"
	if left < 0:
		return "%s -- maximum reached, %d points banked -- %s%s" % [status, pts, kind, effect]
	return "%s -- %d points banked, %d to rank %s -- %s%s" % [status, pts, left, Supports.next_rank(chain_id), kind, effect]

## BBCode would read a "[" in scene text as a tag; escape it.
func _esc(text: String) -> String:
	return text.replace("[", "[lb]")

# ------------------------------------------------------------------ input

func _on_talk_button_pressed() -> void:
	var chain_id := selected_chain()
	if chain_id == "":
		return
	var can: Dictionary = Supports.can_talk(chain_id)
	if not can.get("ok", false):
		notice = can.get("reason", "")
		_refresh()
		return
	var row: Dictionary = Supports.get_chain_by_id(chain_id)
	var who := "%s & %s" % [_name_of(row.get("unit_a_id", "")), _name_of(row.get("unit_b_id", ""))]
	_pending_confirm_chain = chain_id
	_confirm_label.text = "Spend 1 of %d talks on %s?" % [Supports.talks_left(), who]
	_confirm_bar.visible = true

func _confirm_talk() -> void:
	var chain_id := _pending_confirm_chain
	_pending_confirm_chain = ""
	_confirm_bar.visible = false
	if chain_id != "":
		talk()

func _cancel_confirm() -> void:
	_pending_confirm_chain = ""
	if _confirm_bar:
		_confirm_bar.visible = false

## T: spend a talk on the selected pair.
func talk() -> void:
	var chain_id := selected_chain()
	if chain_id == "":
		return
	var row: Dictionary = Supports.get_chain_by_id(chain_id)
	var who := "%s and %s" % [_name_of(row.get("unit_a_id", "")), _name_of(row.get("unit_b_id", ""))]
	var r: Dictionary = Supports.talk(chain_id)
	if not r["ok"]:
		notice = r["reason"]
	elif r["rank"] != "":
		notice = "%s talk. Rank %s reached: a new scene to read." % [who, r["rank"]]
	else:
		notice = "%s talk. +%d points." % [who, Supports.TALK_POINTS]
	_rebuild_partners()
	_partner_index = maxi(0, _partner_chains.find(chain_id))
	_partners_list.select(_partner_index)
	_refresh()
	if r["ok"] and r["rank"] != "" and _rank_paragraph.has(r["rank"]):
		_detail.call_deferred("scroll_to_paragraph", _rank_paragraph[r["rank"]])

func toggle_reveal() -> void:
	reveal_all = not reveal_all
	_refresh()

func move(delta: int) -> void:
	if _column == COLUMN_UNITS:
		select_unit(wrapi(_unit_index + delta, 0, unit_ids.size()))
	elif not _partner_chains.is_empty():
		select_partner(wrapi(_partner_index + delta, 0, _partner_chains.size()))

func switch_column(column: int) -> void:
	_column = column
	_refresh()

func leave() -> void:
	get_tree().change_scene_to_file(OVERWORLD_SCENE)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match (event as InputEventKey).keycode:
		KEY_UP: move(-1)
		KEY_DOWN: move(1)
		KEY_LEFT: switch_column(COLUMN_UNITS)
		KEY_RIGHT: switch_column(COLUMN_PARTNERS)
		KEY_PAGEUP: _scroll(-1)
		KEY_PAGEDOWN: _scroll(1)
		KEY_N: next_recent()
		KEY_T: talk()
		KEY_R: toggle_reveal()
		KEY_ESCAPE: leave()
		_: return
	get_viewport().set_input_as_handled()

func _scroll(direction: int) -> void:
	var bar := _detail.get_v_scroll_bar()
	bar.value += direction * _detail.size.y * 0.8
