extends Node3D
## HD-2D billboard standee for prologue allies & garrison enemies: procedural
## pixel-art class silhouettes, faction ring, shadow disc, floating nameplate/HP,
## and step-by-step path movement tweening.

signal move_finished(unit_id: String)

var punit_id: String = ""
var unit_name: String = ""
var is_enemy := false
var is_boss := false
var is_selected := false
var has_acted := false
var is_moving := false

var sprite: Sprite3D
var model_root: Node3D
var anim_player: AnimationPlayer
var name_label: Label3D
var shadow_mesh: MeshInstance3D
var ring_mesh: MeshInstance3D
var ring_mat: StandardMaterial3D
var bob_phase := 0.0
var elapsed := 0.0
var move_tween: Tween

const ALLY_STYLES := {
	"pu_sargath":   {"cloak": Color("9b2d30"), "trim": Color("e3b84c"), "weapon": "sword", "crown": true},
	"pu_enmet":     {"cloak": Color("353b6e"), "trim": Color("6fc7ff"), "weapon": "staff_fire", "crown": false},
	"pu_tasme":     {"cloak": Color("a85d28"), "trim": Color("e8c476"), "weapon": "lance_mount", "crown": false},
	"pu_bel_iddin": {"cloak": Color("475766"), "trim": Color("b8c6d4"), "weapon": "shield_spear", "crown": false},
	"pu_sirru":     {"cloak": Color("3d6644"), "trim": Color("cfa768"), "weapon": "bow", "crown": false},
	"pu_kadar":     {"cloak": Color("7d3428"), "trim": Color("d48844"), "weapon": "axe", "crown": false},
	"pu_ilat":      {"cloak": Color("cad6d8"), "trim": Color("5bb8b2"), "weapon": "crozier", "crown": false},
	"pu_nashar":    {"cloak": Color("5c5548"), "trim": Color("e6d8b8"), "weapon": "scroll", "crown": false},
}

func setup(unit: Dictionary, world_pos: Vector3, idx: int) -> void:
	is_enemy = false
	is_boss = false
	punit_id = String(unit.get("punit_id", ""))
	unit_name = String(unit.get("name", "?"))
	var glb_name := punit_id.trim_prefix("pu_")
	_build_common(world_pos, idx, _build_ally_texture(punit_id), unit_name, 0.024, "res://assets/chars/%s.glb" % glb_name)

func setup_enemy(enemy: Dictionary, world_pos: Vector3, idx: int) -> void:
	is_enemy = true
	is_boss = int(enemy.get("is_boss", 0)) == 1
	punit_id = String(enemy.get("enemy_id", ""))
	unit_name = String(enemy.get("name", "Guard"))
	var hp := int(enemy.get("hp", 15))
	var max_hp := int(enemy.get("max_hp", 36))
	var label_txt := ("BOSS %d/%d" % [hp, max_hp]) if is_boss else ("%d/%d" % [hp, max_hp])
	var wtype := String(enemy.get("weapon_type", "lance"))
	var psize := 0.026 if is_boss else 0.022
	var glb_path := "res://assets/chars/cleric_boss.glb" if is_boss else "res://assets/chars/garrison_guard.glb"
	_build_common(world_pos, idx, _build_enemy_texture(wtype, is_boss), label_txt, psize, glb_path)
	if ring_mat:
		ring_mat.albedo_color = Color(0.92, 0.48, 0.96, 0.85) if is_boss else Color(0.88, 0.24, 0.22, 0.65)
	if name_label:
		name_label.modulate = Color(1.0, 0.72, 0.95, 0.98) if is_boss else Color(1.0, 0.62, 0.58, 0.92)

func update_enemy_hp(hp: int, max_hp: int) -> void:
	if name_label:
		name_label.text = ("BOSS %d/%d" % [hp, max_hp]) if is_boss else ("%d/%d" % [hp, max_hp])

func _build_common(world_pos: Vector3, idx: int, tex: ImageTexture, label_txt: String, pixel_size: float, glb_path: String = "") -> void:
	bob_phase = float(idx) * 0.85
	position = world_pos

	shadow_mesh = MeshInstance3D.new()
	var s_cyl := CylinderMesh.new()
	s_cyl.top_radius = 0.30
	s_cyl.bottom_radius = 0.30
	s_cyl.height = 0.012
	shadow_mesh.mesh = s_cyl
	var s_mat := StandardMaterial3D.new()
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.albedo_color = Color(0.02, 0.03, 0.05, 0.55)
	shadow_mesh.material_override = s_mat
	shadow_mesh.position = Vector3(0.0, 0.01, 0.0)
	add_child(shadow_mesh)

	ring_mesh = MeshInstance3D.new()
	var r_torus := TorusMesh.new()
	r_torus.inner_radius = 0.31
	r_torus.outer_radius = 0.37
	r_torus.rings = 24
	r_torus.ring_segments = 6
	ring_mesh.mesh = r_torus
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(0.75, 0.82, 0.92, 0.35)
	ring_mesh.material_override = ring_mat
	ring_mesh.position = Vector3(0.0, 0.02, 0.0)
	ring_mesh.scale = Vector3(1.0, 0.2, 1.0)
	add_child(ring_mesh)

	if glb_path != "" and ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			model_root = packed.instantiate() as Node3D
			model_root.scale = Vector3(1.15, 1.15, 1.15)
			if is_enemy:
				model_root.rotation.y = PI
			add_child(model_root)
			anim_player = model_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if anim_player != null:
				var anims := anim_player.get_animation_list()
				if anims.size() > 0:
					anim_player.play(anims[0])
	if model_root == null:
		sprite = Sprite3D.new()
		sprite.texture = tex
		sprite.pixel_size = pixel_size
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.position = Vector3(0.0, 0.62, 0.0)
		add_child(sprite)

	name_label = Label3D.new()
	name_label.text = label_txt
	name_label.font_size = 22
	name_label.outline_size = 8
	name_label.pixel_size = 0.0085
	name_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	name_label.no_depth_test = true
	name_label.modulate = Color(0.95, 0.96, 1.0, 0.95)
	name_label.position = Vector3(0.0, 1.30, 0.0)
	add_child(name_label)

func _process(delta: float) -> void:
	elapsed += delta
	if sprite and not is_moving:
		var amp := 0.032 if is_selected else (0.008 if is_enemy else 0.014)
		var speed := 4.5 if is_selected else (1.5 if is_enemy else 2.2)
		sprite.position.y = 0.62 + sin(elapsed * speed + bob_phase) * amp

func set_visual_state(selected: bool, acted: bool) -> void:
	is_selected = selected
	has_acted = acted
	if ring_mat and not is_enemy:
		if selected:
			ring_mat.albedo_color = Color(1.0, 0.85, 0.28, 0.95)
		elif acted:
			ring_mat.albedo_color = Color(0.35, 0.38, 0.44, 0.35)
		else:
			ring_mat.albedo_color = Color(0.60, 0.78, 0.96, 0.45)
	if sprite:
		sprite.modulate = Color(0.62, 0.64, 0.70, 1.0) if acted else Color(1.0, 1.0, 1.0, 1.0)
	if name_label and not is_enemy:
		name_label.modulate = Color(1.0, 0.90, 0.42, 1.0) if selected else (
			Color(0.65, 0.68, 0.72, 0.82) if acted else Color(0.95, 0.96, 1.0, 0.92)
		)

func move_along_path(points: Array[Vector3]) -> void:
	if points.size() <= 1:
		if points.size() == 1:
			position = points[0]
		move_finished.emit(punit_id)
		return
	if move_tween and move_tween.is_valid():
		move_tween.kill()
	is_moving = true
	move_tween = create_tween()
	for i in range(1, points.size()):
		var prev := points[i - 1]
		var nxt := points[i]
		var mid := 0.5 * (prev + nxt) + Vector3(0.0, 0.16, 0.0)
		move_tween.tween_property(self, "position", mid, 0.065).set_trans(Tween.TRANS_SINE)
		move_tween.tween_property(self, "position", nxt, 0.065).set_trans(Tween.TRANS_SINE)
	move_tween.finished.connect(func() -> void:
		is_moving = false
		move_finished.emit(punit_id)
	)

func play_attack_lunge(target_world: Vector3) -> void:
	var start := position
	var dir := (target_world - start)
	dir.y = 0.0
	if dir.length() > 0.01:
		dir = dir.normalized() * 0.32
	var tw := create_tween()
	tw.tween_property(self, "position", start + dir, 0.07)
	tw.tween_property(self, "position", start, 0.10)

func _build_ally_texture(pid: String) -> ImageTexture:
	var st: Dictionary = ALLY_STYLES.get(pid, {"cloak": Color("556677"), "trim": Color("cccccc"), "weapon": "sword", "crown": false})
	return _paint_humanoid(
		st["cloak"], st["trim"], String(st["weapon"]),
		bool(st.get("crown", false)),
		pid == "pu_enmet" or pid == "pu_ilat",
		false
	)

func _build_enemy_texture(wtype: String, boss: bool) -> ImageTexture:
	if boss:
		return _paint_humanoid(Color("4c2b59"), Color("d4a44a"), "crozier", true, true, true)
	var weapon_map := {"lance": "shield_spear", "sword": "sword", "axe": "axe", "bow": "bow", "faith": "crozier"}
	return _paint_humanoid(Color("7c2828"), Color("8d7a64"), weapon_map.get(wtype, "shield_spear"), false, false, true)

func _paint_humanoid(
	cloak: Color,
	trim: Color,
	weapon_type: String,
	crown: bool,
	hooded: bool,
	enemy_palette: bool,
) -> ImageTexture:
	var w := 36
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var skin := Color("bfa082") if enemy_palette else Color("d9b391")
	var dark := Color("181a24")
	var armor := Color("363038") if enemy_palette else Color("3b4252")

	if weapon_type == "lance_mount":
		_fill_rect(img, 6, 31, 22, 41, Color("61432b"))
		_fill_rect(img, 8, 37, 13, 44, Color("3c281a"))
		_fill_rect(img, 24, 34, 30, 44, Color("4d3625"))

	_fill_rect(img, 14, 36, 17, 44, armor)
	_fill_rect(img, 19, 36, 22, 44, armor)

	_fill_rect(img, 11, 20, 25, 37, cloak)
	_fill_rect(img, 13, 21, 23, 25, trim)
	_fill_rect(img, 14, 30, 22, 32, trim)

	_fill_rect(img, 14, 11, 22, 19, skin)
	if hooded:
		_fill_rect(img, 13, 9, 23, 15, cloak)
	elif enemy_palette:
		_fill_rect(img, 13, 9, 23, 14, armor) # garrison helm
	else:
		_fill_rect(img, 14, 9, 22, 13, Color("292320"))

	if crown:
		_fill_rect(img, 14, 6, 22, 10, trim)
		img.set_pixel(15, 5, trim)
		img.set_pixel(18, 5, trim)
		img.set_pixel(20, 5, trim)

	img.set_pixel(16, 15, dark)
	img.set_pixel(19, 15, dark)

	match weapon_type:
		"sword":
			_fill_rect(img, 26, 10, 28, 29, Color("d8dee9"))
			_fill_rect(img, 24, 27, 30, 29, trim)
		"staff_fire":
			_fill_rect(img, 26, 11, 28, 42, Color("5e432d"))
			_fill_rect(img, 25, 6, 29, 12, Color("5ce1ff"))
		"lance_mount":
			_fill_rect(img, 27, 6, 29, 38, Color("8c6b43"))
			_fill_rect(img, 26, 4, 30, 9, Color("e5e9f0"))
		"shield_spear":
			_fill_rect(img, 7, 20, 14, 37, armor)
			_fill_rect(img, 8, 22, 13, 35, trim)
			_fill_rect(img, 26, 6, 28, 41, Color("c8d0dc"))
		"bow":
			_fill_rect(img, 25, 13, 27, 33, Color("8c5d36"))
			_fill_rect(img, 27, 15, 29, 31, Color("d8c49a"))
		"axe":
			_fill_rect(img, 26, 10, 28, 40, Color("5a3d28"))
			_fill_rect(img, 23, 8, 32, 17, Color("cbd5e1"))
		"crozier":
			_fill_rect(img, 26, 12, 28, 42, trim)
			_fill_rect(img, 24, 8, 30, 12, Color("c49ae8") if enemy_palette else Color("8bf0e6"))
		"scroll":
			_fill_rect(img, 23, 22, 30, 31, trim)
			_fill_rect(img, 24, 24, 29, 29, Color("fff8e7"))

	var outlined := img.duplicate() as Image
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.1:
				continue
			var touches := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and nx < w and ny >= 0 and ny < h and img.get_pixel(nx, ny).a > 0.1:
					touches = true
					break
			if touches:
				outlined.set_pixel(x, y, dark)

	return ImageTexture.create_from_image(outlined)

func _fill_rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(max(0, y0), min(img.get_height(), y1)):
		for x in range(max(0, x0), min(img.get_width(), x1)):
			img.set_pixel(x, y, col)
