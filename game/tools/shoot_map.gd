extends SceneTree
## Saves a screenshot of a battle map after its first turn begins (needs a display; xvfb-run works):
##   godot --path game --rendering-driver opengl3 --script res://tools/shoot_map.gd -- map_d01 /tmp/out.png [select=1] [move=x,y]
## A look check for drawing changes; not part of the test run.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map_id: String = args[0]
	var out: String = args[1]
	root.get_node("GameState").reset()
	var m: Node = load("res://scenes/%s.tscn" % map_id).instantiate()
	root.add_child(m)
	for i in 3:
		await process_frame
	if m.turn == 0:
		m._next_turn()
	for a in args.slice(2):
		if a.begins_with("select="):
			m._select_unit(int(a.trim_prefix("select=")))
		elif a.begins_with("move="):
			var p := a.trim_prefix("move=").split(",")
			m._try_move_to(Vector2i(int(p[0]), int(p[1])))
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
