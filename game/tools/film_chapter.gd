extends SceneTree
## Plays one chapter from start to finish and saves it as pictures for a video: the scenes before the battle, the battle played by the
## auto-player, then the scenes after it. Everything is the game's own (the scene screen, the map, the win that leads on). Needs a display:
##   xvfb-run -a godot --path game --rendering-driver opengl3 --resolution 1280x720 --script res://tools/film_chapter.gd -- ch_p_pambo /tmp/film \
##     [won=map_d03,map_d07] [level=12] [seed=1]
##   ffmpeg -f concat -i /tmp/film/list.txt -vf fps=24 -c:v libx264 -pix_fmt yuv420p -movflags +faststart out.mp4
## Not part of the test run.

const Autoplay := preload("res://tools/autoplay.gd")
const FPS := 24

var _dir := ""
var _n := 0
var _list: PackedStringArray = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var opt := {"won": "", "level": "12", "seed": "1"}
	for a in args.slice(2):
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_dir = args[1]
	DirAccess.make_dir_recursive_absolute(_dir)
	await process_frame
	var gs: Node = root.get_node("GameState")
	var scenes: Node = root.get_node("Scenes")
	gs.reset()
	for w in opt["won"].split(",", false):
		gs.won_maps[w] = true
	var chapter: Dictionary = root.get_node("Canon").find_by("chapters", "chapter_id", args[0])
	await _film_scenes(scenes.pending(args[0], "pre-battle"))
	var m: Node = load("res://scenes/%s.tscn" % chapter["map_id"]).instantiate()
	for uid in m.deploy_unit_ids:
		var p: Node = root.get_node("Progression")
		p.ensure(uid)
		p._apply_expected_levels(uid, int(opt["level"]) - p.level(uid))
	root.add_child(m)
	await process_frame
	await _film_battle(m, int(opt["seed"]))
	var won: bool = m.map_won
	print("won" if won else "NOT WON", ", turn ", m.turn, ", fallen: ", m.units.filter(func(u): return not m.unit_positions.has(u["punit_id"])).map(func(u): return u["name"]))
	m.queue_free()
	await process_frame
	if won:
		await _film_scenes(scenes.pending(args[0], "post-battle"))
	_list.append(_list[-2])                       # the concat reader drops the last duration unless the file is named again
	FileAccess.open(_dir + "/list.txt", FileAccess.WRITE).store_string("\n".join(_list) + "\n")
	print("%d pictures" % _n)
	quit()

## One picture, shown for `seconds`.
func _shoot(seconds: float) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [_dir, _n], 0.93)
	_list.append("file '%05d.jpg'" % _n)
	_list.append("duration %.4f" % seconds)
	_n += 1

func _film_scenes(ids: Array) -> void:
	if ids.is_empty():
		return
	root.get_node("Scenes").stage(ids, "")
	var k: Node = load("res://scenes/scene_screen.tscn").instantiate()
	root.add_child(k)
	await process_frame
	k.set_process(false)                          # one frame's worth at a time
	while k._index < k._ids.size():
		k._process(1.0 / FPS)
		if k._acting:
			await _shoot(1.0 / FPS)
			continue
		var text: String = "" if k._lines.is_empty() else str(k._lines[k._line]["text"])
		if text != "":
			await _shoot(1.0 + 0.045 * text.length())
		k.advance()
	k.queue_free()
	await process_frame

func _film_battle(m: Node, seed_value: int) -> void:
	var ap := Autoplay.new()
	ap.m = m
	m.rng_override = RandomNumberGenerator.new()
	m.rng_override.seed = seed_value
	m._next_turn()
	await _shoot(4.0)
	while not m.map_won and not m.map_lost and m.turn <= 30:
		for i in m.units.size():
			var pid: String = m.units[i]["punit_id"]
			if m.map_won or m.map_lost or not m.unit_positions.has(pid):
				continue
			var heard: int = m.heads_spoken.size()
			m._select_unit(i)
			ap._act(m.units[i], pid)
			await _shoot(1.6 if m.heads_spoken.size() > heard else 0.3)
		if not m.map_won and not m.map_lost:
			m._next_turn()
			await _shoot(0.9)
	await process_frame
	await _shoot(3.0)
