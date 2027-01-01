extends SceneTree
## Plays a scene script and saves every frame as a picture, to make a video of it (needs a display; xvfb-run works):
##   godot --path game --rendering-driver opengl3 --resolution 1280x720 --script res://tools/film_scene.gd -- res://dialogue/tryouts/pillar.txt /tmp/frames [fps=24]
##   ffmpeg -framerate 24 -i /tmp/frames/%04d.jpg -pix_fmt yuv420p out.mp4
## It films the acting; where there are words it holds each line for two seconds. Not part of the test run.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var fps := 24
	for a in args.slice(2):
		if a.begins_with("fps="):
			fps = int(a.trim_prefix("fps="))
	DirAccess.make_dir_recursive_absolute(args[1])
	var k: Node = load("res://scenes/acting_demo.tscn").instantiate()
	k.try_script = args[0]
	root.add_child(k)
	await process_frame
	k.set_process(false)                 # this tool moves the stage, one frame's worth at a time
	var n := 0
	var held := 0
	while true:
		k._process(1.0 / fps)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [args[1], n], 0.95)
		n += 1
		if k._acting:
			continue
		held += 1
		if held >= fps * 2:
			held = 0
			if k._line + 1 >= k._lines.size():
				break
			k.advance()
	print("%d frames" % n)
	for p in k._stage.problems if k._stage != null else []:
		print("PROBLEM: ", p)
	quit()
