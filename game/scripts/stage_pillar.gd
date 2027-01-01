extends Node3D
## A plain stone pillar for a scene's stage. It stands in drums. When it goes, it cracks and shudders, leans, and breaks from the
## top down into uneven pieces that fall, bounce and settle into a heap.
## The whole collapse is worked out beforehand from a fixed seed, so a scene plays the same way every time.

const RADIUS := 0.42
const DRUM := 0.5
const STONE := Color(0.72, 0.68, 0.60)
const DUST := Color(0.70, 0.65, 0.56)
const GRAVITY := 7.0
const SHUDDER := 1.1                # seconds of cracking before it starts to lean
const LEAN := 0.40                  # how fast the lean grows
const FIRST_BREAK := 0.72           # seconds into the lean before the top gives way
const BREAK_GAP := 0.13             # and then each drum below it
const CELL := 0.1                   # the heap's height is kept on a grid this fine

var height := 4.0
var crumbled := false
var covered_at := 0.0               # when whatever lies under the heap can no longer be seen
var _rng := RandomNumberGenerator.new()
var _drums: Array = []              # {"node", "y", "breaks"}
var _stump := 0                     # how many drums at the bottom stay standing
var _lean_axis := Vector3.ZERO
var _cracks: Array = []             # {"node", "at"}
var _blocks: Array = []             # {"node", "size", "arcs": [{"t", "p", "v", "r", "w"}], "rest_t", "rest_p", "rest_r"}
var _puffs: Array = []              # {"node", "at", "way", "start", "life", "size"}
var _thuds: Array = []              # [when, how hard]
var _heap := {}                     # cell -> how high the rubble is there

func setup(h: float) -> void:
	height = h
	_rng.seed = 7
	var n := maxi(1, roundi(height / DRUM))
	for i in n:
		var c := CylinderMesh.new()
		c.top_radius = RADIUS * _rng.randf_range(0.94, 1.0)
		c.bottom_radius = RADIUS * _rng.randf_range(0.97, 1.04)
		c.height = height / n
		c.radial_segments = 9
		c.rings = 1
		var y := (i + 0.5) * height / n
		var mi := _stone(c, Vector3(0, y, 0))
		mi.rotation.y = _rng.randf() * TAU
		_drums.append({"node": mi, "y": y, "turn": mi.rotation.y, "breaks": INF})

func _stone(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = STONE.darkened(_rng.randf_range(0.0, 0.22))
	mat.roughness = 1.0
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi

## A rough lump of stone: a box with its corners knocked about.
func _lump(size: Vector3) -> ArrayMesh:
	var c: Array[Vector3] = []
	for i in 8:
		var corner := Vector3(-1 if i & 1 == 0 else 1, -1 if i & 2 == 0 else 1, -1 if i & 4 == 0 else 1) * 0.5
		c.append(corner * size * Vector3(_rng.randf_range(0.62, 1.1), _rng.randf_range(0.7, 1.1), _rng.randf_range(0.62, 1.1)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		for k in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(c[f[k]])
	st.generate_normals()
	return st.commit()

# --- Working out the collapse -------------------------------------------------------------------------------------------

## Gets the collapse ready. `heap` is the middle of where it should come down and `along` is half the length of whatever is to be
## buried there (both in this node's space; zero if nothing is). Returns how long it will take, in seconds.
func prepare_crumble(heap: Vector3, along := Vector3.ZERO) -> float:
	crumbled = true
	var flat := Vector3(heap.x, 0, heap.z)
	_lean_axis = Vector3.UP.cross(flat.normalized()) if flat.length() > 0.3 else Vector3.ZERO
	_stump = 1 if _drums.size() > 3 and _lean_axis != Vector3.ZERO else 0
	for i in _drums.size():
		if i >= _stump:
			_drums[i]["breaks"] = SHUDDER + FIRST_BREAK + (_drums.size() - 1 - i) * BREAK_GAP
	_make_cracks()
	if along != Vector3.ZERO:
		for k in 9:
			_heap[_cell(heap + along * (k - 4) / 4.0)] = heap.y + 0.26
	_drop_grit(heap.y)

	var falling: Array = []
	for i in range(_drums.size() - 1, _stump - 1, -1):
		var level := float(i) / maxf(_drums.size() - 1, 1)
		# two or three big pieces, then middling ones, then bits
		for size in [0.56, 0.48, 0.44, 0.34, 0.31, 0.28, 0.25, 0.22, 0.15, 0.13, 0.11, 0.09]:
			var s: float = size * _rng.randf_range(0.88, 1.12)
			var box := Vector3(s, s * _rng.randf_range(0.55, 0.85), s * _rng.randf_range(0.7, 1.05))
			var a := _rng.randf() * TAU
			var inside := Vector3(cos(a), 0, sin(a)) * RADIUS * (1.0 - s) * 0.85 + Vector3(0, _rng.randf_range(-0.2, 0.2), 0)
			var start: float = _drums[i]["breaks"] + _rng.randf() * 0.05
			var from := _leaning(start) * (Vector3(0, _drums[i]["y"], 0) + inside)
			# the low drums can't reach as far, so they trail back toward the stump
			var reach := clampf(level * 2.2 + _rng.randf_range(-0.15, 0.25), 0.35, 1.0)
			var b := _rng.randf() * TAU
			var to := flat * reach + along * _rng.randf_range(-1.1, 1.1) + Vector3(cos(b), 0, sin(b)) * sqrt(_rng.randf()) * (0.55 if s > 0.2 else 0.8)
			falling.append({"s": s, "box": box, "t": start, "from": from, "to": to})
	# the biggest pieces of the top go straight onto what lies there
	var aimed := 0
	for f in falling:
		if along != Vector3.ZERO and f["s"] > 0.38 and aimed < 7:
			f["to"] = flat + along * [0.0, 0.9, -0.7, 0.45, -0.3, 1.15, 0.1][aimed]
			aimed += 1
	for f in falling:
		f["air"] = maxf(0.3, sqrt(2.0 * maxf(f["from"].y - heap.y - 0.2, 0.1) / GRAVITY) + _rng.randf_range(-0.04, 0.1))
	falling.sort_custom(func(x, y): return x["t"] + x["air"] < y["t"] + y["air"])      # lowest stones down first

	var last := 0.0
	for k in falling.size():
		var f: Dictionary = falling[k]
		var lands: float = f["t"] + f["air"]
		_blocks.append(_throw(f, flat, heap.y))
		last = maxf(last, _blocks.back()["rest_t"])
		if f["s"] > 0.38:
			_thuds.append([lands, 0.5 if f["s"] < 0.5 else 1.0])
			_puff(Vector3(f["to"].x, heap.y + 0.35, f["to"].z), lands, 1.7)
		if f["s"] > 0.2:
			covered_at = maxf(covered_at, lands)
	return last + 1.8                                    # the dust clears, and it is quiet

## One piece's whole way down: the fall, a bounce or two that lose most of their strength, and a last roll to somewhere lower.
func _throw(f: Dictionary, middle: Vector3, floor_y: float) -> Dictionary:
	var s: float = f["s"]
	var spin := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (1.1 / maxf(s, 0.15))
	var arcs: Array = []
	var t: float = f["t"]
	var p: Vector3 = f["from"]
	var r := Vector3.ZERO
	var to: Vector3 = f["to"]
	var air: float = f["air"]
	for hop in 3:
		if hop > 0:
			var out := Vector3(to.x - middle.x, 0, to.z - middle.z).normalized().rotated(Vector3.UP, _rng.randf_range(-0.9, 0.9))
			var far := (0.1 if s > 0.38 else 0.22 if s > 0.2 else 0.5) * _rng.randf_range(0.4, 1.2) / hop
			to = _downhill(p + out * far, floor_y)
			air = (0.16 if s > 0.38 else 0.26 if s > 0.2 else 0.36) * _rng.randf_range(0.85, 1.2) / sqrt(hop)
			spin *= 0.6
		to.y = _top(to, s, floor_y) + f["box"].y * 0.42
		var v := (to - p) / air + Vector3(0, 0.5 * GRAVITY * air, 0)
		arcs.append({"t": t, "p": p, "v": v, "r": r, "w": spin})
		t += air
		p = to
		r += spin * air
	# it now holds up whatever lands on it
	var half := int(ceil(s * 0.36 / CELL))
	var c := _cell(p)
	for x in range(-half, half + 1):
		for z in range(-half, half + 1):
			if Vector2(x, z).length() <= half + 0.3:
				var at := c + Vector2i(x, z)
				_heap[at] = maxf(_heap.get(at, floor_y), p.y + f["box"].y * 0.3)
	var node := _stone(_lump(f["box"]), f["from"])
	node.visible = false
	return {"node": node, "size": s, "arcs": arcs, "rest_t": t, "rest_p": p, "rest_r": r}

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))

## How high the rubble is under a piece of size `s`: the average under it, so it beds in among the others.
func _top(p: Vector3, s: float, floor_y: float) -> float:
	var sum := 0.0
	var reach := s * 0.3
	var spots := [Vector3.ZERO, Vector3(reach, 0, 0), Vector3(-reach, 0, 0), Vector3(0, 0, reach), Vector3(0, 0, -reach)]
	for o in spots:
		sum += _heap.get(_cell(p + o), floor_y)
	return sum / spots.size()

## Rolls off anything steep.
func _downhill(p: Vector3, floor_y: float) -> Vector3:
	for i in 3:
		var best := p
		for k in 8:
			var q := p + Vector3(0.28, 0, 0).rotated(Vector3.UP, k * TAU / 8.0)
			if _top(q, 0.2, floor_y) < _top(best, 0.2, floor_y) - (0.2 if best == p else 0.0):
				best = q
		if best == p:
			break
		p = best
	return p

## How high the heap stands at a point, in this node's space.
func heap_height(p: Vector3) -> float:
	return _heap.get(_cell(p), 0.0)

func _make_cracks() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.12)
	mat.roughness = 1.0
	for i in 9:
		var a := -PI / 2.0 + (i * 0.37 - 1.4) * 1.1 + PI      # most of them round the front, where they're seen
		var y := height * (0.93 - 0.09 * i)
		for k in 4:
			var bit := BoxMesh.new()
			bit.size = Vector3(0.018, 0.17, 0.03)
			var mi := MeshInstance3D.new()
			mi.mesh = bit
			mi.material_override = mat
			var lean := 0.65 if k % 2 == 0 else -0.5
			mi.position = Vector3(cos(a), 0, sin(a)) * RADIUS * 0.985 + Vector3(0, y - k * 0.13, 0)
			mi.basis = Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.BACK, lean)
			mi.visible = false
			add_child(mi)
			var drum := clampi(floori(mi.position.y / (height / _drums.size())), 0, _drums.size() - 1)
			_cracks.append({"node": mi, "home": mi.transform, "drum": drum, "at": 0.08 + i * 0.085 + k * 0.04})
			a += 0.1 * signf(lean)

## Chips that come off while it shudders.
func _drop_grit(floor_y: float) -> void:
	for i in 16:
		var a := _rng.randf() * TAU
		var way := Vector3(cos(a), 0, sin(a))
		var from := way * RADIUS + Vector3(0, height * _rng.randf_range(0.35, 1.0), 0)
		var s := _rng.randf_range(0.05, 0.11)
		_blocks.append(_throw({"s": s, "box": Vector3(s, s, s), "t": 0.2 + i * 0.06, "from": from, "to": way * _rng.randf_range(0.6, 0.95),
			"air": sqrt(2.0 * from.y / GRAVITY)}, Vector3.ZERO, floor_y))

func _puff(at: Vector3, start: float, size: float) -> void:
	for i in 3:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mi.mesh = q
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = _soft()
		mat.albedo_color = DUST.darkened(_rng.randf_range(0.0, 0.18))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		var a := _rng.randf() * TAU
		_puffs.append({"node": mi, "at": at, "way": Vector3(cos(a), _rng.randf_range(0.25, 0.7), sin(a)) * _rng.randf_range(0.5, 1.0) * size,
			"start": start + i * 0.03, "life": _rng.randf_range(1.4, 2.2), "size": size * _rng.randf_range(0.9, 1.4)})

static var _soft_dot: GradientTexture2D
static func _soft() -> GradientTexture2D:
	if _soft_dot == null:
		_soft_dot = GradientTexture2D.new()
		_soft_dot.gradient = Gradient.new()
		_soft_dot.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_soft_dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_soft_dot.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot.fill_from = Vector2(0.5, 0.5)
		_soft_dot.fill_to = Vector2(1.0, 0.5)
		_soft_dot.width = 64
		_soft_dot.height = 64
	return _soft_dot

# --- Playing it -----------------------------------------------------------------------------------------------------------

## How the pillar above the stump stands at a moment: trembling, then leaning further and further.
func _leaning(s: float) -> Transform3D:
	if _lean_axis == Vector3.ZERO:
		return Transform3D.IDENTITY
	var t := maxf(s - SHUDDER * 0.8, 0.0)
	var hinge := Vector3(0, _stump * height / _drums.size(), 0)
	var turn := Basis(_lean_axis, LEAN * t * t)
	return Transform3D(turn, hinge - turn * hinge)

## The collapse, `s` seconds in.
func crumble_at(s: float) -> void:
	var tremble := 0.028 * smoothstep(0.0, SHUDDER, s)
	var lean := _leaning(s)
	for i in _drums.size():
		var d: Dictionary = _drums[i]
		var n: Node3D = d["node"]
		n.visible = s < d["breaks"]
		if i >= _stump:
			var jolt := Vector3(sin(s * 53.0 + i * 1.9), 0, sin(s * 61.0 + i * 2.7)) * tremble
			n.transform = lean * Transform3D(Basis(Vector3.UP, d["turn"]), Vector3(0, d["y"], 0) + jolt)
	for c in _cracks:
		c["node"].visible = s > c["at"] and s < _drums[c["drum"]]["breaks"]
		if c["drum"] >= _stump:
			c["node"].transform = lean * c["home"]
	for b in _blocks:
		var n: Node3D = b["node"]
		n.visible = s >= b["arcs"][0]["t"]
		if s >= b["rest_t"]:
			n.position = b["rest_p"]
			n.rotation = b["rest_r"]
			continue
		for arc in b["arcs"]:
			if s >= arc["t"]:
				var t: float = s - arc["t"]
				n.position = arc["p"] + arc["v"] * t - Vector3(0, 0.5 * GRAVITY * t * t, 0)
				n.rotation = arc["r"] + arc["w"] * t
	for p in _puffs:
		var t: float = (s - p["start"]) / p["life"]
		var on := t > 0.0 and t < 1.0
		p["node"].visible = on
		if on:
			p["node"].position = p["at"] + p["way"] * (1.0 - pow(1.0 - t, 2.5))
			p["node"].scale = Vector3.ONE * p["size"] * (0.5 + 1.1 * sqrt(t))
			p["node"].material_override.albedo_color.a = 0.8 * minf(t * 9.0, 1.0) * pow(1.0 - t, 1.4)

## How hard the ground is shaking then, 0 to 1.
func shake_at(s: float) -> float:
	var out := 0.22 * smoothstep(0.0, SHUDDER, s) * (1.0 - smoothstep(SHUDDER, SHUDDER + 0.6, s))
	for thud in _thuds:
		if s >= thud[0]:
			out += 0.45 * thud[1] * exp(-7.0 * (s - thud[0]))
	return minf(out, 1.0)
