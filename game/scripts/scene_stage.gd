extends Node3D
## The stage behind a scene's words: a small 3D set where people walk, turn, strike and fall as the script directs
## (scripts/stage_directions.gd reads the "@" lines; docs/design/SCENE_ACTING_DESIGN.md says how to write them).
## The scene screen hands it beats with play(), moves it on with advance(), and can jump to the end of them with settle().
## Nothing here touches the battle rules or the save. It runs on its own clock, so a scene plays the same way every time.

const Directions := preload("res://scripts/stage_directions.gd")
const Actor := preload("res://scripts/stage_actor.gd")
const Pillar := preload("res://scripts/stage_pillar.gd")
const F00Board := preload("res://scripts/f00_board.gd")

const WALK_SPEED := 2.2             # tiles a second
const DISTANCE := {"close": 3.6, "middle": 6.5, "far": 10.5}
const PITCH := deg_to_rad(28.0)
const SIDE_YAW := {"south": 0.0, "east": PI / 2.0, "north": PI, "west": -PI / 2.0}
const FACING := {"south": Vector3.BACK, "north": Vector3.FORWARD, "east": Vector3.RIGHT, "west": Vector3.LEFT}

var ids := {}                       # a name in the script -> the speaker's id, so they wear the right model
var actors := {}                    # name -> stage_actor
var props := {}                     # name -> stage_pillar
var problems: Array[String] = []    # directions that couldn't be followed; the tests want this empty

var _size := Vector2i(9, 9)
var _board: RefCounted = null       # the prologue's heights, on its set
var _scenery: Node3D
var _beats: Array = []              # beats still to play
var _clips: Array = []              # the beat playing now: {"dur", "step": Callable(seconds), "end": Callable}
var _clock := 0.0

var _camera: Camera3D
var _focus := Vector3.ZERO
var _dist: float = DISTANCE["middle"]
var _yaw := 0.0
var _follow := ""
var _camera_set := false
var _shake := 0.0

func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 40.0
	add_child(_camera)
	_camera.make_current()

# --- Playing ------------------------------------------------------------------------------------------------------------

func play(beats: Array) -> void:
	_beats.append_array(beats)
	if _clips.is_empty():
		_next_beat()

func busy() -> bool:
	return not _clips.is_empty() or not _beats.is_empty()

func advance(delta: float) -> void:
	_shake = 0.0
	var left := delta
	while not _clips.is_empty():
		var longest := 0.0
		for c in _clips:
			longest = maxf(longest, c["dur"])
		var step := minf(left, longest - _clock)
		_clock += step
		left -= step
		for c in _clips:
			c["step"].call(minf(_clock, c["dur"]))
		if _clock < longest:
			break
		for c in _clips:
			c["end"].call()
		_clips = []
		_next_beat()
	_aim(delta)

## Jumps to how everything stands once all the waiting beats are done.
func settle() -> void:
	while busy():
		advance(1000.0)
	_shake = 0.0
	_aim(1000.0)

func _next_beat() -> void:
	_clock = 0.0
	while _clips.is_empty() and not _beats.is_empty():
		for d in _beats.pop_front():
			if d.has("error"):
				_problem(d["error"])
				continue
			if _scenery == null and d["verb"] != "stage":
				_do_stage({"set": "plain"})
			var c: Dictionary = call("_do_" + d["verb"], d)
			if not c.is_empty():
				_clips.append(c)

func _clip(d: Dictionary, seconds: float, step: Callable, end: Callable = func(): pass) -> Dictionary:
	var dur: float = d.get("over", seconds)
	var natural := maxf(seconds, 0.001)
	# a step is always told where it is in its natural length, whatever "over" stretches it to
	return {"dur": dur, "end": end, "step": func(s: float): step.call(natural if dur <= 0.0 else s / dur * natural)}

func _problem(why: String) -> void:
	problems.append(why)
	push_warning("stage direction: " + why)

func _actor(who: String) -> Node3D:
	if not actors.has(who):
		_problem("%s isn't on the stage" % who)
		return null
	return actors[who]

# --- The set ------------------------------------------------------------------------------------------------------------

func _do_stage(d: Dictionary) -> Dictionary:
	if _scenery != null:                                      # everyone and everything on it goes too
		_scenery.queue_free()
	actors = {}
	props = {}
	_board = null
	_follow = ""
	_camera_set = false
	match d["set"].to_lower():
		"prologue":
			_board = F00Board.new()
			_board.load_data()
			_size = Vector2i(_board.width, _board.height)
			_scenery = (load("res://scenes/f00_diorama.tscn") as PackedScene).instantiate()
			_scenery.set_script(null)                          # the set only: no battle, no units, no HUD
		"plain":
			_size = Vector2i(int(d.get("w", 9)), int(d.get("h", 9)))
			_scenery = _plain_set()
		_:
			_problem("no stage called \"%s\" (plain, prologue)" % d["set"])
			_scenery = _plain_set()
	add_child(_scenery)
	_camera.make_current()
	_focus = Vector3(_size.x * 0.5, _ground(Vector2i(_size.x / 2, _size.y / 2)) + 0.5, _size.y * 0.5)
	_dist = DISTANCE["far"]
	_yaw = 0.0
	return {}

func _plain_set() -> Node3D:
	var out := Node3D.new()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.17, 0.20)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.66, 0.78)
	env.environment.ambient_light_energy = 0.55
	out.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	out.add_child(sun)
	var slab := BoxMesh.new()
	slab.size = Vector3(0.98, 0.3, 0.98)
	var mats: Array = []
	for shade in [0.0, 0.07]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.47, 0.41, 0.32).darkened(shade)
		mat.roughness = 1.0
		mats.append(mat)
	var bed := MeshInstance3D.new()                       # fills the cracks between the tiles
	var bed_box := BoxMesh.new()
	bed_box.size = Vector3(_size.x - 0.04, 0.27, _size.y - 0.04)
	bed.mesh = bed_box
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color(0.33, 0.28, 0.22)
	bed.material_override = bed_mat
	bed.position = Vector3(_size.x * 0.5, -0.165, _size.y * 0.5)
	out.add_child(bed)
	for x in _size.x:
		for y in _size.y:
			var mi := MeshInstance3D.new()
			mi.mesh = slab
			mi.material_override = mats[(x + y) % 2]
			mi.position = Vector3(x + 0.5, -0.15, y + 0.5)
			out.add_child(mi)
	return out

func _inside(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < _size.x and t.y < _size.y

func _ground(t: Vector2i) -> float:
	return _board.get_tile_surface_y(t.x, t.y) if _board != null and _inside(t) else 0.0

func _spot(t: Vector2i) -> Vector3:
	if not _inside(t):
		_problem("%d,%d is off the stage (%d by %d)" % [t.x, t.y, _size.x, _size.y])
	return Vector3(t.x + 0.5, _ground(t), t.y + 0.5)

func _tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))

## Where a name, a tile or null stands, as a point. Compass sides are relative to `from`.
func _where(text: String, from: Vector3 = Vector3.ZERO) -> Variant:
	if FACING.has(text.to_lower()):
		return from + FACING[text.to_lower()]
	var t = Directions.tile(text)
	if t != null:
		return _spot(t)
	if props.has(text):
		return props[text].position
	var a := _actor(text)
	return a.position if a != null else null

# --- Acting -------------------------------------------------------------------------------------------------------------

func _yaw_to(from: Vector3, to: Vector3, now: float) -> float:
	var v := to - from
	if Vector2(v.x, v.z).length() < 0.01:
		return now
	return now + wrapf(atan2(v.x, v.z) - now, -PI, PI)

func _do_place(d: Dictionary) -> Dictionary:
	var a: Node3D = actors.get(d["who"])
	if a == null:
		a = Actor.new()
		_scenery.add_child(a)
		a.setup(str(ids.get(d["who"], "")), d["who"])
		actors[d["who"]] = a
	a.visible = true
	a.stand()
	a.position = _spot(Directions.tile(d["at"]))
	if d.has("facing"):
		var to = _where(d["facing"], a.position)
		if to != null:
			a.rotation.y = _yaw_to(a.position, to, 0.0)
	return {}

func _do_leave(d: Dictionary) -> Dictionary:
	var a := _actor(d["who"])
	if a != null:
		actors.erase(d["who"])
		a.visible = false
	return {}

func _do_pause(d: Dictionary) -> Dictionary:
	return _clip(d, float(d["seconds"]), func(_s): pass)

func _do_turn(d: Dictionary) -> Dictionary:
	var a := _actor(d["who"])
	if a == null:
		return {}
	var to = _where(d["to"], a.position)
	if to == null:
		return {}
	var from_yaw := a.rotation.y
	var to_yaw := _yaw_to(a.position, to, from_yaw)
	return _clip(d, 0.3, func(s): a.rotation.y = lerpf(from_yaw, to_yaw, smoothstep(0.0, 0.3, s)))

func _do_walk(d: Dictionary) -> Dictionary:
	var a := _actor(d["who"])
	if a == null:
		return {}
	# a point on every tile along the way, so steps up and down are followed
	var points: Array[Vector3] = [a.position]
	for t in Directions.tiles(d["path"]):
		var corner := _spot(t)
		var last: Vector3 = points.back()
		var n := maxi(1, ceili(Vector2(corner.x - last.x, corner.z - last.z).length()))
		for i in range(1, n + 1):
			var p := last.lerp(corner, float(i) / n)
			p.y = _ground(_tile_of(p))
			points.append(p)
	var marks: Array[float] = [0.0]
	for i in range(1, points.size()):
		marks.append(marks[i - 1] + Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z).length() / WALK_SPEED)
	var total: float = marks.back()
	a.walk()
	var step := func(s: float):
		var i := 1
		while i < points.size() - 1 and s > marks[i]:
			i += 1
		var span := marks[i] - marks[i - 1]
		var t := clampf((s - marks[i - 1]) / span, 0.0, 1.0) if span > 0.0 else 1.0
		a.position = points[i - 1].lerp(points[i], t)
		if not a.has_model:
			a.body.position.y = absf(sin(s * 9.0)) * 0.05
		a.rotation.y = lerp_angle(a.rotation.y, _yaw_to(points[i - 1], points[i], a.rotation.y), 0.25 if s < total else 1.0)
	return _clip(d, total, step, func():
		a.body.position.y = 0.0
		a.idle())

## A blow: they turn, lift the arm and bring it down, and whoever is hit rocks back. From further than the next tile, something
## small flies across instead.
func _do_strike(d: Dictionary) -> Dictionary:
	var a := _actor(d["who"])
	var to = _where(d["to"], a.position) if a != null else null
	if to == null:
		return {}
	var hit: Node3D = actors.get(d["to"])
	var home: Vector3 = a.position
	var flat := Vector3(to.x - home.x, 0, to.z - home.z)
	var far := flat.length() > 1.6
	var lunge := Vector3.ZERO if far else flat.normalized() * 0.3
	var from_yaw: float = a.rotation.y
	var to_yaw := _yaw_to(home, to, from_yaw)
	var lands := 0.62 + (flat.length() / 12.0 if far else 0.0)
	var total := lands + 0.45
	var hit_home: Vector3 = hit.position if hit != null else Vector3.ZERO
	var bolt: MeshInstance3D = null
	if far:
		bolt = _ball(0.05, Color(0.9, 0.85, 0.7))
		bolt.visible = false
	a.hold()
	var step := func(s: float):
		a.rotation.y = lerpf(from_yaw, to_yaw, smoothstep(0.0, 0.2, s))
		a.swing(2.5 * smoothstep(0.05, 0.42, s) - 2.0 * smoothstep(0.5, 0.62, s) - 0.5 * smoothstep(0.72, total, s))
		a.position = home + lunge * (smoothstep(0.45, 0.62, s) - smoothstep(0.72, total, s))
		if bolt != null:
			bolt.visible = s > 0.6 and s < lands
			bolt.position = home.lerp(to, clampf((s - 0.6) / (lands - 0.6), 0.0, 1.0)) + Vector3(0, 0.6, 0)
		if hit != null and not hit.fallen:
			var rock := smoothstep(lands, lands + 0.08, s) - smoothstep(lands + 0.12, total, s)
			hit.position = hit_home + flat.normalized() * 0.12 * rock
			hit.tip(0.16 * rock)
	return _clip(d, total, step, func():
		if bolt != null:
			bolt.queue_free()
		a.idle())

## They go down where they stand, on their back. Given a tile, or standing on something, they fall to it face first.
func _do_fall(d: Dictionary) -> Dictionary:
	var a := _actor(d["who"])
	if a == null:
		return {}
	var from: Vector3 = a.position
	var to := from
	var drops := from.y - _ground(_tile_of(from)) > 0.3
	if d.has("at"):
		to = _spot(Directions.tile(d["at"]))
	elif drops:
		to = _spot(_tile_of(from + Basis(Vector3.UP, a.rotation.y) * Vector3.BACK))
	a.fallen = true
	a.hold()
	if to.is_equal_approx(from):
		return _clip(d, 0.7, func(s): a.tip(smoothstep(0.0, 1.0, pow(s / 0.7, 2.0))))
	var drop := maxf(from.y - to.y, 0.0)
	var lean := 0.7                                       # a slow tip over the edge, then the drop
	var air := maxf(sqrt(2.0 * drop / 7.0), 0.35)
	var total := lean + air + 0.5
	var dust := _dust(to, 10, 0.6)
	a.rotation.y = _yaw_to(from, to, a.rotation.y)
	var edge := from.lerp(to, 0.18)
	edge.y = from.y
	var step := func(s: float):
		var l := clampf(s / lean, 0.0, 1.0)
		var t := clampf((s - lean) / air, 0.0, 1.0)
		if s <= lean:
			a.position = from.lerp(edge, l * l)
			a.tip(-0.35 * l * l)
		else:
			a.position = edge.lerp(to, t)
			a.position.y = lerpf(from.y, to.y, t * t)
			a.tip(-lerpf(0.35, 1.0, t))
			a.swing(2.2 * t)
		_blow(dust, (s - lean - air) / 0.5)
		if s > lean + air:
			_shake = 0.05 * (1.0 - (s - lean - air) / 0.5)
	return _clip(d, total, step, func(): _sweep(dust))

# --- The pillar ---------------------------------------------------------------------------------------------------------

## A stone pillar comes up out of the ground, and lifts whoever is standing on that tile.
func _do_raise(d: Dictionary) -> Dictionary:
	var t: Vector2i = Directions.tile(d["at"])
	var base := _spot(t)
	if props.has(d["who"]):
		props[d["who"]].queue_free()
	var p := Pillar.new()
	p.setup(float(d.get("height", 4.0)))
	props[d["who"]] = p
	_scenery.add_child(p)
	var riders: Array = actors.values().filter(func(a): return _tile_of(a.position) == t)
	var dust := _dust(base, 14, 0.9)
	p.position = base - Vector3(0, p.height + 0.1, 0)
	var step := func(s: float):
		var up := smoothstep(0.0, 1.0, s / 2.4)
		p.position = base - Vector3(0, p.height * (1.0 - up) + 0.1 * (1.0 - up), 0)
		for a in riders:
			a.position.y = base.y + p.height * up
		_shake = 0.045 * sin(PI * clampf(s / 2.4, 0.0, 1.0))
		_blow(dust, s / 2.4)
	return _clip(d, 2.4, step, func(): _sweep(dust))

## The pillar comes apart into a heap: where it stood, or on top of someone, who is buried.
func _do_crumble(d: Dictionary) -> Dictionary:
	var p: Node3D = props.get(d["who"])
	if p == null or p.crumbled:
		_problem("there is no %s standing to crumble" % d["who"])
		return {}
	var to: Vector3 = p.position
	if d.has("to"):
		var spot = _where(d["to"], p.position)
		if spot == null:
			return {}
		to = spot
	var buried: Node3D = actors.get(d.get("to", ""))
	var under := _tile_of(p.position)
	for a in actors.values():                             # anyone still standing on top comes down with it
		if _tile_of(a.position) == under and a.position.y > p.position.y + 0.3:
			a.position.y = p.position.y
	# someone lying down stretches away from the tile they fell on: bury all of them, not just the feet
	var along := Vector3.ZERO
	if buried != null:
		var head: Vector3 = buried.transform * (buried.body.transform * Vector3(0, 0.9, 0))
		along = Vector3(head.x - to.x, 0, head.z - to.z) * 0.5
		to += along
	var total: float = p.prepare_crumble(to - p.position, along)
	return _clip(d, total, func(s):
		p.crumble_at(s)
		_shake = 0.075 * p.shake_at(s)
		if buried != null and s >= p.covered_at:
			buried.visible = false)

func _ball(radius: float, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 7
	s.rings = 4
	mi.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Puffs of dust round a spot, unseen until _blow() moves them (0 just raised, 1 settled and gone).
func _dust(at: Vector3, count: int, reach: float) -> Array:
	var out: Array = []
	for i in count:
		var a := TAU * i / count + 0.4 * sin(i * 2.3)
		var ball := _ball(0.22 + 0.1 * sin(i * 1.7), Color(0.66, 0.60, 0.50, 0.0))
		out.append({"node": ball, "at": at, "way": Vector3(cos(a), 0.25 + 0.2 * sin(i * 3.1), sin(a)) * reach * (0.8 + 0.25 * sin(i * 5.3))})
	return out

func _blow(dust: Array, t: float) -> void:
	for p in dust:
		var on := t > 0.0 and t < 1.0
		p["node"].visible = on
		if on:
			p["node"].position = p["at"] + p["way"] * (0.45 + 0.75 * sqrt(t))
			p["node"].scale = Vector3.ONE * (0.6 + 1.1 * t)
			p["node"].material_override.albedo_color.a = 0.5 * (1.0 - t) * minf(t * 8.0, 1.0)

func _sweep(dust: Array) -> void:
	for p in dust:
		p["node"].queue_free()

# --- The camera ---------------------------------------------------------------------------------------------------------

func _do_camera(d: Dictionary) -> Dictionary:
	var at = _where(d["to"], _focus)
	if at == null:
		return {}
	var from := _focus
	var from_dist := _dist
	var from_yaw := _yaw
	var to_dist: float = DISTANCE[d.get("size", "middle").to_lower()]
	var to_yaw := from_yaw + wrapf(SIDE_YAW[d["side"].to_lower()] - from_yaw, -PI, PI) if d.has("side") else from_yaw
	_follow = d["to"] if d["how"].to_lower() == "follow" and (actors.has(d["to"]) or props.has(d["to"])) else ""
	var name_or_tile: String = d["to"]
	var glide := 1.2 if _camera_set else 0.0              # the first shot of a scene is a cut
	_camera_set = true
	return _clip(d, glide, func(s):
		var t := smoothstep(0.0, 1.0, s / maxf(glide, 0.001))
		_focus = from.lerp(_look_at(name_or_tile, at), t)
		_dist = lerpf(from_dist, to_dist, t)
		_yaw = lerpf(from_yaw, to_yaw, t))

## The point to look at: someone's chest, or halfway up a pillar.
func _look_at(what: String, otherwise: Vector3) -> Vector3:
	if actors.has(what):
		return actors[what].position + Vector3(0, 0.5, 0)
	if props.has(what):
		return props[what].position + Vector3(0, props[what].height * 0.5, 0)
	return otherwise + Vector3(0, 0.5, 0)

func _aim(delta: float) -> void:
	if _camera == null:
		return
	if _follow != "" and (actors.has(_follow) or props.has(_follow)):
		_focus = _focus.lerp(_look_at(_follow, _focus), 1.0 - exp(-7.0 * delta))
	var back := Basis(Vector3.UP, _yaw) * (Basis(Vector3.RIGHT, -PITCH) * Vector3.BACK)
	_camera.position = _focus + back * _dist
	_camera.look_at_from_position(_camera.position, _focus)
	_camera.v_offset = -0.1 * _dist                      # a little high in the frame, over the dialogue box
	_camera.h_offset = _shake * sin(_clock * 61.0)
	_camera.v_offset += _shake * sin(_clock * 47.0)
