extends Node3D
## A plain stone pillar for a scene's stage: it stands in drums, and comes apart into blocks that land in a heap.
## Everything is worked out from a fixed seed, so a scene plays the same way every time.

const RADIUS := 0.42
const DRUM := 0.5
const STONE := Color(0.72, 0.68, 0.60)
const GRAVITY := 7.0

var height := 4.0
var crumbled := false
var _rng := RandomNumberGenerator.new()
var _drums: Node3D
var _blocks: Array = []             # {"node", "from", "to", "hop", "start", "dur", "spin"}

func setup(h: float) -> void:
	height = h
	_rng.seed = 7
	_drums = Node3D.new()
	add_child(_drums)
	var n := maxi(1, roundi(height / DRUM))
	for i in n:
		var c := CylinderMesh.new()
		c.top_radius = RADIUS * _rng.randf_range(0.94, 1.0)
		c.bottom_radius = RADIUS * _rng.randf_range(0.97, 1.04)
		c.height = height / n
		c.radial_segments = 9
		c.rings = 1
		_stone(c, _drums, Vector3(0, (i + 0.5) * height / n, 0)).rotation.y = _rng.randf() * TAU

func _stone(mesh: Mesh, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = STONE.darkened(_rng.randf_range(0.0, 0.22))
	mat.roughness = 1.0
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi

## Gets the blocks ready to fall into a heap at `heap` (in this node's space). Returns how long it will take, in seconds.
func prepare_crumble(heap: Vector3) -> float:
	crumbled = true
	_drums.visible = false
	var longest := 0.0
	var count := roundi(height / DRUM) * 9
	for i in count:
		var level := (i + 0.5) / count
		var a := _rng.randf() * TAU
		var from := Vector3(cos(a) * RADIUS * 0.6, level * height, sin(a) * RADIUS * 0.6)
		# the heap: blocks nearer the middle lie higher, and the first to land (from low down) are at the bottom
		var r := sqrt(_rng.randf()) * 1.05
		var b := _rng.randf() * TAU
		var to := heap + Vector3(cos(b) * r, 0.1 + level * 0.62 * (1.0 - r / 1.25), sin(b) * r)
		var box := BoxMesh.new()
		box.size = Vector3(_rng.randf_range(0.24, 0.42), _rng.randf_range(0.18, 0.32), _rng.randf_range(0.24, 0.42))
		var hop := _rng.randf_range(0.2, 1.2)
		var drop := from.y - to.y
		var dur := (hop + sqrt(maxf(hop * hop + 2.0 * GRAVITY * drop, 0.01))) / GRAVITY
		var start := level * 0.45 + _rng.randf() * 0.12
		_blocks.append({"node": _stone(box, self, from), "from": from, "to": to, "hop": hop, "start": start, "dur": dur,
			"spin": Vector3(_rng.randf_range(-4, 4), _rng.randf_range(-4, 4), _rng.randf_range(-4, 4))})
		longest = maxf(longest, start + dur)
	return longest

## The fall, `seconds` in.
func crumble_at(seconds: float) -> void:
	for b in _blocks:
		var t := clampf(seconds - b["start"], 0.0, b["dur"])
		var p: Vector3 = b["from"].lerp(b["to"], t / b["dur"])
		p.y = b["from"].y + b["hop"] * t - 0.5 * GRAVITY * t * t
		b["node"].position = p if t < b["dur"] else b["to"]
		b["node"].rotation = b["spin"] * t
