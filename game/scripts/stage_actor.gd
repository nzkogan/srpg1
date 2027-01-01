extends Node3D
## Someone on a scene's stage. Wears their 3D model when game/assets/chars has one; until then a plain stand-in figure in the
## speaker's portrait colour. Either way they can walk, swing an arm and lie down. Faces +Z when rotation.y is 0.

const CHARS := "res://assets/chars/%s.glb"
const PortraitScript := preload("res://scripts/portrait.gd")

var key := ""                       # the model's file name: "sargath", "garrison_guard"
var has_model := false
var fallen := false
var body: Node3D                    # tips over when they fall; this node only stands where they stand
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _arm_bone := -1
var _arm: Node3D                    # the stand-in's right arm

func setup(id: String, display_name: String) -> void:
	name = display_name.validate_node_name()
	body = Node3D.new()
	add_child(body)
	for k in [id.trim_prefix("pu_").trim_prefix("u_"), display_name.to_lower().replace(" ", "_")]:
		if k != "" and ResourceLoader.exists(CHARS % k):
			key = k
			_wear_model(load(CHARS % k))
			break
	if not has_model and display_name.begins_with("Cat"):
		_build_cat()
	elif not has_model:
		_build_stand_in(PortraitScript.tint_for(id if id != "" else display_name))
	idle()

func _wear_model(packed: PackedScene) -> void:
	var model := packed.instantiate() as Node3D
	body.add_child(model)
	has_model = true
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton != null:
		_arm_bone = _skeleton.find_bone("arm_r")
		var rig := _skeleton.get_parent() as Node3D       # some files keep the figure off to one side; bring it to the middle
		model.position = -Vector3(rig.position.x, 0, rig.position.z)

func _mesh(mesh: Mesh, colour: Color, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi

func _build_stand_in(colour: Color) -> void:
	var robe := CylinderMesh.new()
	robe.top_radius = 0.11
	robe.bottom_radius = 0.21
	robe.height = 0.66
	robe.radial_segments = 8
	_mesh(robe, colour, Vector3(0, 0.33, 0), body)
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.24
	head.radial_segments = 8
	head.rings = 4
	_mesh(head, Color(0.80, 0.66, 0.53), Vector3(0, 0.79, 0), body)
	var nose := BoxMesh.new()                             # so it is plain which way they face
	nose.size = Vector3(0.05, 0.05, 0.07)
	_mesh(nose, Color(0.70, 0.55, 0.43), Vector3(0, 0.78, 0.13), body)
	var sleeve := BoxMesh.new()
	sleeve.size = Vector3(0.08, 0.34, 0.09)
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.15 * side, 0.62, 0)
		shoulder.rotation.z = 0.22 * side
		body.add_child(shoulder)
		_mesh(sleeve, colour.darkened(0.2), Vector3(0, -0.15, 0), shoulder)
		if side < 0:                                      # their right hand, seen facing +Z
			_arm = shoulder

## A cat, sitting. A stand-in like the robed figure; "Cat", "Cat two" and so on are cats on any stage.
func _build_cat() -> void:
	var fur := Color("5a5148") if name.length() % 3 == 0 else Color("b98a55")
	var seat := SphereMesh.new()
	seat.radius = 0.11
	seat.height = 0.24
	_mesh(seat, fur, Vector3(0, 0.11, 0), body)
	var skull := SphereMesh.new()
	skull.radius = 0.07
	skull.height = 0.13
	_mesh(skull, fur, Vector3(0, 0.27, 0.05), body)
	var ear := CylinderMesh.new()
	ear.top_radius = 0.0
	ear.bottom_radius = 0.025
	ear.height = 0.06
	for side in [-1.0, 1.0]:
		_mesh(ear, fur, Vector3(0.04 * side, 0.35, 0.05), body)
	var tail := BoxMesh.new()
	tail.size = Vector3(0.03, 0.03, 0.2)
	_mesh(tail, fur, Vector3(0.08, 0.03, -0.14), body)

func _play(which: String) -> void:
	if _anim == null:
		return
	var clip := "%s_%s" % [key, which]
	if _anim.has_animation(clip):
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_anim.play(clip)

func idle() -> void:
	_play("idle")

func walk() -> void:
	_play("walk")

## Freezes the model's own animation, so a pose set here stays.
func hold() -> void:
	if _anim != null:
		_anim.pause()

## The sword arm swung up by `angle` (0 hangs as usual, 2.5 is over the head).
func swing(angle: float) -> void:
	if _arm != null:
		_arm.rotation.x = -angle
	elif _arm_bone >= 0:
		var rest := _skeleton.get_bone_rest(_arm_bone).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(_arm_bone, Quaternion(Vector3.RIGHT, -angle) * rest)

## Tips the body over: 1 is flat on the back, -1 flat on the face.
func tip(amount: float) -> void:
	body.rotation.x = -amount * PI / 2.0
	body.position.y = absf(amount) * 0.14             # lying down, they rest on the ground instead of in it

func stand() -> void:
	fallen = false
	tip(0.0)
	swing(0.0)
	idle()
