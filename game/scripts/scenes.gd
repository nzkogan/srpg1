extends Node
## Autoload singleton: the scene pipeline (canon scenes tab). Register after Flashback.
##
## Canon lists its scenes by chapter: 'pre-battle' scenes (shown before the map), 'post-battle' scenes (after
## the win) and one 'narrative' scene (the Kaisareia Trial, which is a screen of its own). Each has speakers, a
## summary, and optional conditions: depends_on_flags (the flags it reads, or "flag=value" for one answer, "flag=this,that" for either -- flag_deaths is the
## epilogue record, always there), depends_on_named ("named_id=slain" or "named_id=alive": what became of a great beast), depends_on_won
## ("map_id", or "map_id=no" for a map that hasn't been won: this is how a scene knows which road the company took) and depends_on_units (a scene featuring them: shown if ANY of them has joined the company and is alive -- a guest counts while with it or once gone).
## A scene's SCRIPT, when it has one, is game/dialogue/<scene_id>.txt ("Name: line" for speech, "> text" for narration,
## "@" for stage directions, "#" for notes) and the scene screen plays it line by line; a scene without one shows its canon summary as a card,
## and says so. A scene is shown once
## (GameState.scenes_seen). The overworld stages pre-battle scenes before a chapter's map, and a won map stages its
## post-battle scenes on the way out.

const SCREEN := "res://scenes/scene_screen.tscn"
const DIALOGUE_DIR := "res://dialogue/"
const StageDirections := preload("res://scripts/stage_directions.gd")
## The one choice in a scene (Nick, 2026-12-31: an exception to the systems freeze, for this scene only; ledger Q471, Q472).
## Asked after the scene's last line; the answer is saved in the flag. The labels are DRAFTED.
const CHOICES := {"sc_d02_post": {"flag": "flag_kest_terms", "options": [
	{"value": "paid", "label": "Pay the 200 gold", "cost": 200},
	{"value": "refused", "label": "Don't pay", "cost": 0}]}}
const OVERWORLD := "res://scenes/overworld.tscn"

func rows() -> Array:
	return Canon.get_table("scenes").filter(func(r): return str(r.get("scene_id", "")).begins_with("sc_"))

func row(scene_id: String) -> Dictionary:
	for r in rows():
		if r["scene_id"] == scene_id:
			return r
	return {}

func _list(v) -> Array:
	var out: Array = []
	if v == null:
		return out
	for part in str(v).split("|"):
		out.append(part.strip_edges())
	return out

## Whether the scene's conditions hold: every flag it reads is set, and (if it names units) one of them has joined.
func available(r: Dictionary) -> bool:
	for f in _list(r.get("depends_on_flags")):
		var value = GameState.get_flag(f.get_slice("=", 0))
		if f != "flag_deaths" and (value == null or ("=" in f and not str(value) in f.get_slice("=", 1).split(","))):
			return false
	for cond in _list(r.get("depends_on_named")):
		if GameState.named_slain.has(cond.get_slice("=", 0)) != (cond.get_slice("=", 1) == "slain"):
			return false
	for cond in _list(r.get("depends_on_won")):
		if GameState.won_maps.has(cond.get_slice("=", 0)) == cond.ends_with("=no"):
			return false
	var units := _list(r.get("depends_on_units"))
	if not units.is_empty():
		var any := false
		for u in units:
			if (Defections.guest_met(u) if Defections.is_guest(u) else Defections.joined(u) and not Epilogue.has_died(u)):      # a guest is "met" while with the company, or after
				any = true
		if not any:
			return false
	return true

func seen(scene_id: String) -> bool:
	return GameState.scenes_seen.has(scene_id)

func mark_seen(scene_id: String) -> void:
	GameState.scenes_seen[scene_id] = true

## The scenes of `kind` ('pre-battle' / 'post-battle') waiting for a chapter: available and not yet shown, in table order.
func pending(chapter_id: String, kind: String) -> Array:
	var out: Array = []
	for r in rows():
		if r.get("chapter_id") == chapter_id and r.get("type") == kind and not seen(r["scene_id"]) and available(r):
			out.append(r["scene_id"])
	return out

## What a scene still has to ask: {"flag", "options"}, or {} if it asks nothing or has been answered.
func open_choice(scene_id: String) -> Dictionary:
	var c: Dictionary = CHOICES.get(scene_id, {})
	return {} if c.is_empty() or GameState.has_flag(c["flag"]) else c

func can_afford(option: Dictionary) -> bool:
	return GameState.gold >= int(option["cost"])

## Answers a scene's choice: takes the gold and saves the answer. False (and nothing happens) if it can't be paid or was answered.
func choose(scene_id: String, option_index: int) -> bool:
	var c := open_choice(scene_id)
	if c.is_empty() or not can_afford(c["options"][option_index]):
		return false
	GameState.gold -= int(c["options"][option_index]["cost"])
	GameState.set_flag(c["flag"], c["options"][option_index]["value"])
	return true

## The scene screen's hand-off (not saved): the scene ids still to show and where to go afterwards.
var queue: Array = []
var next_path: String = OVERWORLD

## Gets the next screen ready: the queue of scene ids to show and where to go afterwards. Returns the screen's path.
func stage(ids: Array, after: String) -> String:
	queue = ids.duplicate()
	next_path = after
	return SCREEN

## "Jost, the church surveyor": a scene's speakers by name, without the fallen.
func speakers(r: Dictionary) -> String:
	var names: Array[String] = []
	for sp in _list(r.get("speaker_ids")):
		if Epilogue.has_died(sp):
			continue
		var u = Canon.find_by("units", "unit_id", sp)
		if u != null:
			names.append(str(u.get("name")))
			continue
		var g = Canon.find_by("guest_units", "guest_id", sp)
		if g != null:
			names.append(str(g.get("name")))
			continue
		names.append(speaker_name(sp))
	return ", ".join(names)

## One speaker id's display name: a unit, a guest, a troupe NPC, or someone in a memory.
func speaker_name(sp: String) -> String:
	for t in [["units", "unit_id"], ["guest_units", "guest_id"], ["npcs", "npc_id"], ["prologue_roster", "punit_id"]]:
		var r = Canon.find_by(t[0], t[1], sp)
		if r != null:
			return str(r.get("name"))
	return sp

## Whether the scene has a script yet (a dialogue file with at least one line).
func has_script(r: Dictionary) -> bool:
	return not script(str(r.get("scene_id", ""))).is_empty()

## A scene's speakers as {name: id}.
func speaker_ids(scene_id: String) -> Dictionary:
	var ids := {}
	for sp in _list(row(scene_id).get("speaker_ids")):
		ids[speaker_name(sp)] = sp
	return ids

## A scene's script as lines: [{"speaker_id", "name", "text"}] -- narration has speaker_id "" and name "".
## A speaker's name is matched to the scene's speaker_ids (so a portrait can be found); [] when there is no script.
## A line whose speaker has fallen is left out. Stage directions ("@ walk Jost to 4,5") go with the line they come before, as its
## "stage": a list of beats (stage_directions.gd). Any after the last line make a last entry with no text.
func script(scene_id: String) -> Array:
	var path := DIALOGUE_DIR + scene_id + ".txt"
	if not FileAccess.file_exists(path):
		return []
	var ids := speaker_ids(scene_id)
	for sp in ids.values():
		# a scene that makes no sense without someone can have a second script for when they have died
		var without: String = DIALOGUE_DIR + scene_id + ".without_" + sp + ".txt"
		if Epilogue.has_died(sp) and FileAccess.file_exists(without):
			path = without
	return read_lines(FileAccess.get_file_as_string(path), ids)

## The same for any script's text. `ids` is {name: speaker_id}.
func read_lines(text: String, ids: Dictionary) -> Array:
	var out: Array = []
	var beats: Array = []
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("@"):
			var beat: Array = StageDirections.parse_beat(line).filter(func(d):      # the fallen don't act, either
				return not StageDirections.names_in(d).any(func(n): return Epilogue.has_died(str(ids.get(n, "")))))
			if not beat.is_empty():
				beats.append(beat)
			continue
		var entry := {"speaker_id": "", "name": "", "text": line}
		var colon := line.find(":")
		if line.begins_with(">"):
			entry["text"] = line.trim_prefix(">").strip_edges()
		elif colon > 0:
			var name := line.substr(0, colon).strip_edges()
			if Epilogue.has_died(str(ids.get(name, ""))):
				continue
			entry = {"speaker_id": str(ids.get(name, "")), "name": name, "text": line.substr(colon + 1).strip_edges()}
		if not beats.is_empty():
			entry["stage"] = beats
			beats = []
		out.append(entry)
	if not beats.is_empty():
		out.append({"speaker_id": "", "name": "", "text": "", "stage": beats})
	return out

func chapter_title(chapter_id: String) -> String:
	var c = Canon.find_by("chapters", "chapter_id", chapter_id)
	return str(c.get("title")) if c != null else chapter_id

## The card for a scene: {"title", "speakers", "text", "note"}.
func card(scene_id: String) -> Dictionary:
	var r := row(scene_id)
	var when := "before the battle" if r.get("type") == "pre-battle" else "after the battle"
	return {"title": "%s -- %s" % [chapter_title(str(r.get("chapter_id"))), when], "speakers": speakers(r), "text": str(r.get("summary", "")),
		"note": "" if has_script(r) else "(This scene is drafted but has no script yet; this is its summary.)"}
