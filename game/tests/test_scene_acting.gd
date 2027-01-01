extends SceneTree
## Headless checks for acting in scenes: reading stage directions, what each one does on the stage, and how the scene screen
## plays them between the lines. Scenes without directions must play just as before.
##   godot --headless --path game --script res://tests/test_scene_acting.gd

const D := preload("res://scripts/stage_directions.gd")
const TRYOUTS := "res://dialogue/tryouts/"

var _failures: int = 0
var _checks: int = 0
var _s: Node
var _gs: Node

func check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	_s = root.get_node("Scenes")
	_gs = root.get_node("GameState")
	await process_frame
	_reading()
	_every_script()
	_acting()
	_pillar()
	await _screen()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _key(k: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	return ev

func _stage() -> Node:
	var st: Node = load("res://scripts/scene_stage.gd").new()
	root.add_child(st)
	return st

func _play(st: Node, lines: Array) -> void:
	st.play(lines.map(func(l): return D.parse_beat(l)))

func _reading() -> void:
	check(D.parse_beat("@ walk Garrison guard to 4,4  4,6") == [{"verb": "walk", "who": "Garrison guard", "path": "4,4  4,6"}], "a walk, with a name of two words and a corner")
	check(D.tiles("4,4  4, 6") == [Vector2i(4, 4), Vector2i(4, 6)] and D.tile("Jost") == null, "tiles are read, names are not tiles")
	check(D.parse_beat("@ place Jost at 1,2 facing east & camera follow Jost close from west over 2") == [
		{"verb": "place", "who": "Jost", "at": "1,2", "facing": "east"},
		{"verb": "camera", "how": "follow", "to": "Jost", "size": "close", "side": "west", "over": 2.0}], "two in one beat, and a time")
	check(D.parse_beat("@ camera on Jost")[0]["to"] == "Jost" and D.parse_beat("@ fall Jost")[0].get("at") == null, "the optional parts are optional")
	for bad in ["@ dance Jost", "@ walk Jost", "@ place Jost at the door", "@ pause", "@"]:
		check(D.parse_beat(bad)[0].has("error"), "'%s' is refused" % bad)
	check(D.names_in(D.parse_beat("@ place Jost at 1,2 facing Kest")[0]) == ["Jost", "Kest"] and D.names_in(D.parse_beat("@ turn Jost to north")[0]) == ["Jost"], "who a direction names")

	var lines: Array = _s.read_lines("# a note\n@ stage plain\n@ pause 1\nJost: Well.\n> Wind.\n@ pause 2", {"Jost": "u_jost"})
	check(lines.size() == 3 and lines[0]["text"] == "Well." and lines[0]["stage"].size() == 2, "directions go with the line after them")
	check(lines[1] == {"speaker_id": "", "name": "", "text": "Wind."}, "a line without any is what it always was")
	check(lines[2]["text"] == "" and lines[2]["stage"].size() == 1, "directions after the last line come last, with no words")
	_gs.epilogue = {"deaths": {"u_jost": {}}}
	lines = _s.read_lines("@ place Jost at 1,1\n@ turn Kest to Jost & pause 1\nKest: Well.", {"Jost": "u_jost", "Kest": "u_kest"})
	check(lines.size() == 1 and lines[0]["stage"] == [[{"verb": "pause", "seconds": "1"}]], "the fallen don't act, and nobody acts toward them")
	_gs.epilogue = {}

## Every script in the game: its directions can all be read and followed.
func _every_script() -> void:
	var files: Array = []
	for dir in ["res://dialogue/", TRYOUTS]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".txt"):
				files.append(dir + f)
	check(files.size() > 24, "scripts found (%d)" % files.size())
	for f in files:
		var beats: Array = []
		for l in _s.read_lines(FileAccess.get_file_as_string(f), {}):
			beats.append_array(l.get("stage", []))
		if beats.is_empty():
			continue
		var st := _stage()
		st.play(beats)
		st.settle()
		check(st.problems.is_empty(), "%s: %s" % [f, ", ".join(st.problems)])
		st.free()

func _acting() -> void:
	var st := _stage()
	_play(st, ["stage plain 9x9", "place A at 2,2 facing east & place B at 6,2"])
	var a: Node3D = st.actors["A"]
	var b: Node3D = st.actors["B"]
	check(a.position == Vector3(2.5, 0, 2.5) and is_equal_approx(a.rotation.y, PI / 2), "placed on a tile, facing east")
	check(not a.has_model and not st.busy(), "no model, so a stand-in; placing takes no time")
	_play(st, ["walk A to 4,2 4,5"])
	st.advance(2.0 / st.WALK_SPEED)
	check(a.position.is_equal_approx(Vector3(4.5, 0, 2.5)) and st.busy(), "halfway, at the corner (%s)" % a.position)
	st.advance(10.0)
	check(a.position.is_equal_approx(Vector3(4.5, 0, 5.5)) and not st.busy() and absf(wrapf(a.rotation.y, -PI, PI)) < 0.01, "then at the end, facing the way they walked")
	_play(st, ["turn A to B"])
	st.settle()
	check(absf(wrapf(a.rotation.y - atan2(2.0, -3.0), -PI, PI)) < 0.01, "turned to someone")
	_play(st, ["pause 1", "pause 1"])
	st.advance(1.5)
	check(st.busy(), "beats wait their turn")
	st.advance(0.6)
	check(not st.busy(), "and time left over from one goes to the next")

	_play(st, ["place A at 5,2", "strike A at B"])
	st.advance(0.66)
	check(a.position.x > 5.6 and b.position.x > 6.5, "a blow: one leans in, the other rocks back")
	st.settle()
	check(a.position.is_equal_approx(Vector3(5.5, 0, 2.5)) and b.position.is_equal_approx(Vector3(6.5, 0, 2.5)) and not b.fallen, "and both are back where they were")
	_play(st, ["place A at 1,2", "strike A at B"])
	st.advance(0.7)
	check(is_equal_approx(a.position.x, 1.5), "from far off, they stay where they are")
	st.settle()
	_play(st, ["fall B"])
	st.settle()
	check(b.fallen and is_equal_approx(b.body.rotation.x, -PI / 2) and b.position.is_equal_approx(Vector3(6.5, 0, 2.5)), "fallen, on their back")
	_play(st, ["place B at 6,2"])
	check(not b.fallen and b.body.rotation.x == 0.0, "placed again, they stand")
	_play(st, ["camera on B close", "camera on 2,2 far over 0"])
	st.settle()
	check(is_equal_approx(st._camera.position.distance_to(Vector3(2.5, 0.5, 2.5)), st.DISTANCE["far"]), "the camera ends where it was sent")
	_play(st, ["camera follow A close", "walk A to 7,7"])
	st.settle()
	check(st._focus.distance_to(a.position + Vector3(0, 0.5, 0)) < 0.01, "and follows")
	_play(st, ["leave B"])
	check(not st.actors.has("B") and not b.visible and st.problems.is_empty(), "gone, and nothing went wrong")
	_play(st, ["walk B to 1,1", "walk A to 20,20", "dance A"])
	st.settle()
	check(st.problems.size() == 3, "someone missing, a tile off the stage and a bad line are each reported, and it goes on (%s)" % str(st.problems))
	st.free()

	st = _stage()
	st.ids = {"The king": "pu_sargath"}
	_play(st, ["stage prologue", "place The king at 9,15 & place Garrison guard at 11,15"])
	check(st.actors["The king"].has_model and st.actors["Garrison guard"].has_model, "the prologue's two models are worn, by id or by name")
	check(st.actors["The king"].position.y > 0.1 and st._scenery.get_script() == null, "on the 3D prologue's ground, with no battle running")
	st.free()

## Nick's scene: up with the pillar, off it, and under it.
func _pillar() -> void:
	var st := _stage()
	_play(st, ["place A at 4,4 & place B at 1,1", "raise pillar at 4,4 height 4"])
	var a: Node3D = st.actors["A"]
	st.advance(1.2)
	check(a.position.y > 0.5 and a.position.y < 3.5, "the pillar lifts whoever stands there")
	st.settle()
	check(is_equal_approx(a.position.y, 4.0) and st.actors["B"].position.y == 0.0, "to the top, and nobody else")
	_play(st, ["fall A to 6,4"])
	st.settle()
	check(a.position.is_equal_approx(Vector3(6.5, 0, 4.5)) and a.fallen and is_equal_approx(a.body.rotation.x, PI / 2), "down on the tile, on their face")
	_play(st, ["crumble pillar onto A"])
	st.advance(0.5)
	check(a.visible and st.props["pillar"]._drums.all(func(d): return d["node"].visible), "it cracks and shudders first, still whole")
	st.settle()
	var p: Node3D = st.props["pillar"]
	var heavy: Array = p._blocks.filter(func(b): return b["size"] > 0.38)
	check(heavy.size() > 10 and p._blocks.any(func(b): return b["size"] < 0.15), "it breaks into big pieces and small ones")
	check(p._blocks.all(func(b): return b["node"].position.y > 0.0 and b["node"].position.y < 1.6), "every piece ends in the heap, none in the air or the ground")
	var bare := []
	for k in 7:
		var spot: Vector3 = a.transform * (a.body.transform * Vector3(0, 0.15 * k, 0)) - p.position
		if p.heap_height(spot) < 0.34:
			bare.append(k)
	check(bare.is_empty(), "covered from feet to head (bare at %s)" % str(bare))
	check(p._drums[0]["node"].visible and not p._drums[1]["node"].visible, "only a stump is left standing")
	check(not a.visible, "buried")
	_play(st, ["crumble pillar"])
	check(st.problems.size() == 1, "it can only come down once")
	st.free()

	st = _stage()
	_play(st, ["place A at 4,4 facing east", "raise pillar at 4,4", "fall A"])
	st.settle()
	check(st.actors["A"].position.is_equal_approx(Vector3(5.5, 0, 4.5)), "with no tile given, they fall the way they face")
	st.free()

func _screen() -> void:
	# a scene without directions: no stage, as before
	_gs.reset()
	_s.stage(["sc_d01_pre"], "res://scenes/overworld.tscn")
	var k: Node = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(k)
	await process_frame
	check(k._stage == null and k._bg.visible and k._margin.visible and not k._acting, "a plain scene never makes a stage")
	k.queue_free()

	# Kest's scene with directions added, up to its choice
	_gs.reset()
	_gs.gold = 500
	_s.stage(["sc_d02_post"], "res://scenes/overworld.tscn")
	k = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(k)
	await process_frame
	k._lines[0]["stage"] = [D.parse_beat("place Kest at 1,1"), D.parse_beat("walk Kest to 5,1")]
	k._lines[2]["stage"] = [D.parse_beat("walk Kest to 5,5")]
	k._set_stage(_s.speaker_ids("sc_d02_post"))
	k._show()
	check(k._acting and not k._margin.visible and not k._bg.visible, "they act first, with the words out of the way")
	k._unhandled_input(_key(KEY_ENTER))
	check(k._line == 0 and not k._acting and k._margin.visible and k._stage.actors["Kest"].position.x == 5.5, "Enter skips to the end of the acting, not past the line")
	k.advance()
	check(k._line == 1 and not k._acting, "a line without directions is just said")
	k._unhandled_input(_key(KEY_ESCAPE))
	check(not k._choosing.is_empty() and k._margin.visible and k._stage.actors["Kest"].position.is_equal_approx(Vector3(5.5, 0, 5.5)), "Escape still stops at the choice, with everyone where the scene leaves them")
	k.choose(0)
	check(k._stage == null or k._index == 1, "then it's over")
	k.queue_free()
	await process_frame

	# a try-out leaves no trace
	_gs.reset()
	var before: Dictionary = _gs.to_dict()
	k = load("res://scenes/acting_demo.tscn").instantiate()
	root.add_child(k)
	await process_frame
	check(k._acting and k._stage.actors.has("Pintra"), "the try-out plays")
	for i in 800:
		k._process(0.05)
	check(not k._acting and k._margin.visible and not k._box.visible, "to its end, with no empty dialogue box")
	k.advance()
	check(_gs.to_dict() == before, "and nothing is marked seen or saved")
	k.queue_free()
	await process_frame
