"""
build_ps1_characters.py

Generates PS1-era (Chrono Cross / Legend of Dragoon) low-poly 3D character
models with painted 128x128 textures, articulated limbs, weapons, and
idle/walk/attack skeletal animations exported to game/assets/chars/*.glb.

Headless usage:
  blender --background --python blender/build_ps1_characters.py -- \
      --out-dir game/assets/chars \
      --render-preview preview_ps1_chars.png
"""

import math
import sys
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector


def clear_scene() -> None:
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        if mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    for arm in list(bpy.data.armatures):
        if arm.users == 0:
            bpy.data.armatures.remove(arm)
    for mat in list(bpy.data.materials):
        if mat.users == 0:
            bpy.data.materials.remove(mat)
    for img in list(bpy.data.images):
        if img.users == 0:
            bpy.data.images.remove(img)
    for act in list(bpy.data.actions):
        if act.users == 0:
            bpy.data.actions.remove(act)


def make_ps1_texture(
    name: str,
    primary_rgb: tuple[float, float, float],
    trim_rgb: tuple[float, float, float],
    armor_rgb: tuple[float, float, float],
    skin_rgb: tuple[float, float, float] = (0.82, 0.66, 0.52),
    hair_rgb: tuple[float, float, float] = (0.14, 0.11, 0.10),
    seed: int = 1,
) -> bpy.types.Image:
    """
    Creates a 128x128 PS1-style painted atlas with 4 horizontal bands:
      v in [0.00, 0.25]: Armor / boots / metal
      v in [0.25, 0.50]: Primary cloak / tunic with painterly folds
      v in [0.50, 0.75]: Trim / gold / belt / pauldrons
      v in [0.75, 1.00]: Skin & hair (left half skin, right half hair)
    """
    size = 128
    rng = np.random.default_rng(seed)
    rgba = np.ones((size, size, 4), dtype=np.float32)

    def paint_band(y0: int, y1: int, base_col: tuple[float, float, float], x0: int = 0, x1: int = size) -> None:
        h = y1 - y0
        w = x1 - x0
        noise = rng.uniform(-0.07, 0.07, size=(h, w, 1)).astype(np.float32)
        grad = np.linspace(-0.06, 0.08, h, dtype=np.float32)[:, None, None]
        col = np.array(base_col, dtype=np.float32)[None, None, :]
        rgba[y0:y1, x0:x1, :3] = np.clip(col + noise + grad, 0.0, 1.0)

    paint_band(0, 32, armor_rgb)
    paint_band(32, 64, primary_rgb)
    paint_band(64, 96, trim_rgb)
    paint_band(96, 128, skin_rgb, 0, 64)
    paint_band(96, 128, hair_rgb, 64, 128)

    # Paint stylized PS1 eyes, brows, and nose shadow onto the skin band (x in [16..48], y in [96..128])
    dark_eye = np.array([0.10, 0.09, 0.12], dtype=np.float32)
    brow_col = np.array(hair_rgb, dtype=np.float32) * 0.85
    nose_col = np.array(skin_rgb, dtype=np.float32) * 0.82
    rgba[113:116, 20:26, :3] = dark_eye
    rgba[113:116, 38:44, :3] = dark_eye
    rgba[117:119, 19:27, :3] = brow_col
    rgba[117:119, 37:45, :3] = brow_col
    rgba[106:112, 31:33, :3] = nose_col

    # Subtle dark seam lines between bands
    for y in (31, 63, 95):
        rgba[y, :, :3] *= 0.55

    img = bpy.data.images.new(name, width=size, height=size, alpha=True)
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def make_ps1_material(name: str, img: bpy.types.Image) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    if not mat.use_nodes:
        mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.72
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = 0.08
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest" # crisp PS1 texel feel
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


class CharBuilder:
    """Builds a weighted low-poly PS1 mesh bound to a clean 12-bone armature."""

    def __init__(self, name: str, mat: bpy.types.Material):
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = self.bm.loops.layers.uv.verify()
        self.deform_layer = self.bm.verts.layers.deform.verify()
        self.bone_groups: dict[str, int] = {}
        self.mat = mat

    def _group_idx(self, bone_name: str) -> int:
        if bone_name not in self.bone_groups:
            self.bone_groups[bone_name] = len(self.bone_groups)
        return self.bone_groups[bone_name]

    def _assign_uv_and_weight(
        self,
        verts: list,
        faces: list,
        bone_name: str,
        band_v: tuple[float, float],
        u_range: tuple[float, float] = (0.05, 0.95),
        is_head: bool = False,
    ) -> None:
        g_idx = self._group_idx(bone_name)
        for v in verts:
            v[self.deform_layer][g_idx] = 1.0
        v0, v1 = band_v
        u0, u1 = u_range
        for f in faces:
            f.smooth = False # classic crisp PS1 faceted shading
            if is_head:
                f.normal_update()
                if f.normal.y < -0.4:
                    # Map front face upright onto the eye/brow region (u in [0.12, 0.42], v in [0.78, 0.96])
                    for loop in f.loops:
                        co = loop.vert.co
                        tx = max(0.0, min(1.0, (co.x + 0.065) / 0.13))
                        tz = max(0.0, min(1.0, (co.z - 0.745) / 0.13))
                        loop[self.uv_layer].uv = (0.12 + tx * 0.30, v0 + tz * (v1 - v0))
                else:
                    for i, loop in enumerate(f.loops):
                        loop[self.uv_layer].uv = (0.02 if (i % 2 == 0) else 0.10, v0 if (i < 2) else v1)
            else:
                for i, loop in enumerate(f.loops):
                    u = u0 if (i % 2 == 0) else u1
                    v = v0 if (i < 2) else v1
                    loop[self.uv_layer].uv = (u, v)

    def add_limb_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        bone_name: str,
        band_v: tuple[float, float],
        u_range: tuple[float, float] = (0.05, 0.95),
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> None:
        mat_xform = (
            Matrix.Translation(center)
            @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
            @ Matrix.Diagonal((*size, 1.0))
        )
        ret = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat_xform)
        verts = ret["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._assign_uv_and_weight(verts, faces, bone_name, band_v, u_range)

    def add_tapered_limb(
        self,
        center: tuple[float, float, float],
        r1: float,
        r2: float,
        depth: float,
        segments: int,
        bone_name: str,
        band_v: tuple[float, float],
        u_range: tuple[float, float] = (0.05, 0.95),
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        is_head: bool = False,
    ) -> None:
        mat_xform = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segments,
            radius1=r1, radius2=r2, depth=depth, matrix=mat_xform,
        )
        verts = ret["verts"]
        faces = list({f for v in verts for f in v.link_faces})
        self._assign_uv_and_weight(verts, faces, bone_name, band_v, u_range, is_head=is_head)

    def build_armature_and_mesh(self) -> bpy.types.Object:
        # 1. Create Armature
        arm_data = bpy.data.armatures.new(f"{self.name}_Armature")
        arm_obj = bpy.data.objects.new(f"{self.name}_Rig", arm_data)
        bpy.context.collection.objects.link(arm_obj)
        bpy.context.view_layer.objects.active = arm_obj
        bpy.ops.object.mode_set(mode="EDIT")

        eb = arm_data.edit_bones
        bone_specs = {
            "hips":      ((0.0, 0.0, 0.42), (0.0, 0.0, 0.50), None),
            "spine":     ((0.0, 0.0, 0.50), (0.0, 0.0, 0.72), "hips"),
            "head":      ((0.0, 0.0, 0.74), (0.0, 0.0, 0.94), "spine"),
            "arm_l":     ((-0.14, 0.0, 0.69), (-0.18, 0.0, 0.48), "spine"),
            "arm_r":     ((0.14, 0.0, 0.69), (0.18, 0.0, 0.48), "spine"),
            "weapon_r":  ((0.18, -0.04, 0.48), (0.18, -0.20, 0.56), "arm_r"),
            "leg_l":     ((-0.07, 0.0, 0.42), (-0.07, 0.0, 0.02), "hips"),
            "leg_r":     ((0.07, 0.0, 0.42), (0.07, 0.0, 0.02), "hips"),
        }
        created_bones = {}
        for bname, (head, tail, parent) in bone_specs.items():
            b = eb.new(bname)
            b.head = head
            b.tail = tail
            if parent:
                b.parent = created_bones[parent]
            created_bones[bname] = b

        bpy.ops.object.mode_set(mode="OBJECT")

        # 2. Finalize Mesh & parent to Armature
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        mesh = bpy.data.meshes.new(f"{self.name}_Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.materials.append(self.mat)

        mesh_obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(mesh_obj)
        for bname, g_idx in sorted(self.bone_groups.items(), key=lambda kv: kv[1]):
            mesh_obj.vertex_groups.new(name=bname)
        mesh_obj.parent = arm_obj
        mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
        mod.object = arm_obj

        # 3. Add Idle, Walk, and Attack Actions
        self._add_actions(arm_obj)
        return arm_obj

    def _add_actions(self, arm_obj: bpy.types.Object) -> None:
        bpy.context.view_layer.objects.active = arm_obj
        bpy.ops.object.mode_set(mode="POSE")
        pb = arm_obj.pose.bones

        def key_pose(frame: int, rots: dict[str, tuple[float, float, float]], locs: dict[str, tuple[float, float, float]] | None = None) -> None:
            bpy.context.scene.frame_set(frame)
            for bname in pb.keys():
                pb[bname].rotation_mode = "XYZ"
                pb[bname].rotation_euler = rots.get(bname, (0.0, 0.0, 0.0))
                pb[bname].location = locs.get(bname, (0.0, 0.0, 0.0)) if locs else (0.0, 0.0, 0.0)
                pb[bname].keyframe_insert(data_path="rotation_euler", frame=frame)
                pb[bname].keyframe_insert(data_path="location", frame=frame)

        # Idle
        act_idle = bpy.data.actions.new(f"{self.name}_idle")
        arm_obj.animation_data_create()
        arm_obj.animation_data.action = act_idle
        key_pose(1, {"spine": (0.02, 0.0, 0.0), "arm_l": (0.06, 0.0, 0.08), "arm_r": (-0.08, 0.0, -0.08)})
        key_pose(20, {"spine": (-0.03, 0.0, 0.0), "arm_l": (0.10, 0.0, 0.10), "arm_r": (-0.12, 0.0, -0.10)}, {"hips": (0.0, 0.0, -0.015)})
        key_pose(40, {"spine": (0.02, 0.0, 0.0), "arm_l": (0.06, 0.0, 0.08), "arm_r": (-0.08, 0.0, -0.08)})

        # Walk
        act_walk = bpy.data.actions.new(f"{self.name}_walk")
        arm_obj.animation_data.action = act_walk
        key_pose(1, {"leg_l": (0.45, 0.0, 0.0), "leg_r": (-0.45, 0.0, 0.0), "arm_l": (-0.35, 0.0, 0.08), "arm_r": (0.35, 0.0, -0.08)})
        key_pose(12, {"leg_l": (-0.45, 0.0, 0.0), "leg_r": (0.45, 0.0, 0.0), "arm_l": (0.35, 0.0, 0.08), "arm_r": (-0.35, 0.0, -0.08)}, {"hips": (0.0, 0.0, 0.02)})
        key_pose(24, {"leg_l": (0.45, 0.0, 0.0), "leg_r": (-0.45, 0.0, 0.0), "arm_l": (-0.35, 0.0, 0.08), "arm_r": (0.35, 0.0, -0.08)})

        # Leave idle active as default
        arm_obj.animation_data.action = act_idle
        bpy.ops.object.mode_set(mode="OBJECT")


def build_humanoid_rig(
    name: str,
    primary_rgb: tuple[float, float, float],
    trim_rgb: tuple[float, float, float],
    armor_rgb: tuple[float, float, float],
    hair_rgb: tuple[float, float, float],
    weapon_kind: str,
    has_crown: bool,
    has_helm: bool,
    seed: int,
    has_hood: bool = False,
) -> bpy.types.Object:
    img = make_ps1_texture(f"tex_{name}", primary_rgb, trim_rgb, armor_rgb, hair_rgb=hair_rgb, seed=seed)
    mat = make_ps1_material(f"mat_{name}", img)
    cb = CharBuilder(name, mat)

    # UV band constants
    B_ARMOR = (0.04, 0.22)
    B_CLOTH = (0.28, 0.47)
    B_TRIM = (0.53, 0.72)
    B_SKIN = (0.78, 0.96)

    # Legs & boots
    cb.add_tapered_limb((-0.07, 0.0, 0.22), 0.055, 0.042, 0.36, 6, "leg_l", B_ARMOR)
    cb.add_tapered_limb((0.07, 0.0, 0.22), 0.055, 0.042, 0.36, 6, "leg_r", B_ARMOR)
    cb.add_limb_box((-0.07, -0.02, 0.04), (0.08, 0.12, 0.08), "leg_l", B_ARMOR)
    cb.add_limb_box((0.07, -0.02, 0.04), (0.08, 0.12, 0.08), "leg_r", B_ARMOR)

    # Hips, waist & belt
    cb.add_tapered_limb((0.0, 0.0, 0.44), 0.12, 0.095, 0.14, 6, "hips", B_CLOTH)
    cb.add_tapered_limb((0.0, 0.0, 0.48), 0.11, 0.11, 0.05, 6, "hips", B_TRIM)

    # Torso, chestplate & flowing cloak
    cb.add_tapered_limb((0.0, 0.0, 0.61), 0.095, 0.135, 0.22, 6, "spine", B_CLOTH)
    cb.add_limb_box((0.0, 0.07, 0.50), (0.22, 0.04, 0.42), "spine", B_CLOTH, rot_euler=(0.14, 0.0, 0.0))

    # Pauldrons, arms & hands/gauntlets
    for sx, bname in ((-1.0, "arm_l"), (1.0, "arm_r")):
        cb.add_limb_box((sx * 0.15, 0.0, 0.69), (0.09, 0.10, 0.07), bname, B_TRIM)
        cb.add_tapered_limb((sx * 0.16, 0.0, 0.58), 0.042, 0.036, 0.20, 6, bname, B_ARMOR)
        cb.add_limb_box((sx * 0.16, -0.01, 0.46), (0.055, 0.055, 0.06), bname, B_SKIN, u_range=(0.02, 0.18))

    # Neck, tapered head, face, hair, crown/helm
    cb.add_tapered_limb((0.0, 0.0, 0.73), 0.048, 0.042, 0.07, 6, "spine", B_SKIN, u_range=(0.02, 0.14))
    cb.add_tapered_limb((0.0, 0.0, 0.81), 0.062, 0.078, 0.13, 6, "head", B_SKIN, u_range=(0.12, 0.42), is_head=True)
    if has_helm:
        cb.add_tapered_limb((0.0, 0.0, 0.87), 0.095, 0.06, 0.11, 6, "head", B_ARMOR)
    elif has_hood:
        cb.add_tapered_limb((0.0, 0.01, 0.86), 0.095, 0.055, 0.14, 6, "head", B_CLOTH)
    else:
        cb.add_limb_box((0.0, 0.02, 0.87), (0.13, 0.13, 0.07), "head", B_SKIN, u_range=(0.55, 0.95))
    if has_crown:
        cb.add_tapered_limb((0.0, 0.0, 0.92), 0.075, 0.085, 0.06, 6, "head", B_TRIM)

    # Distinct 3D Weapon / Shield
    if weapon_kind == "sword":
        cb.add_limb_box((0.18, -0.08, 0.46), (0.03, 0.08, 0.03), "weapon_r", B_TRIM)
        cb.add_limb_box((0.20, -0.28, 0.54), (0.025, 0.42, 0.05), "weapon_r", B_TRIM, rot_euler=(0.28, 0.0, -0.18))
    elif weapon_kind == "halberd_shield":
        cb.add_tapered_limb((0.18, -0.10, 0.56), 0.018, 0.018, 0.78, 5, "weapon_r", B_ARMOR, rot_euler=(0.15, 0.0, 0.0))
        cb.add_limb_box((0.18, -0.16, 0.92), (0.02, 0.09, 0.16), "weapon_r", B_TRIM)
        cb.add_limb_box((-0.19, -0.05, 0.55), (0.04, 0.18, 0.28), "arm_l", B_ARMOR)
    elif weapon_kind == "lance":
        cb.add_tapered_limb((0.18, -0.12, 0.58), 0.016, 0.016, 0.85, 5, "weapon_r", B_ARMOR, rot_euler=(0.22, 0.0, 0.0))
        cb.add_tapered_limb((0.18, -0.21, 0.98), 0.032, 0.005, 0.14, 4, "weapon_r", B_TRIM, rot_euler=(0.22, 0.0, 0.0))
    elif weapon_kind == "axe":
        cb.add_tapered_limb((0.18, -0.10, 0.54), 0.020, 0.020, 0.68, 5, "weapon_r", B_ARMOR, rot_euler=(0.18, 0.0, 0.0))
        cb.add_limb_box((0.18, -0.18, 0.82), (0.03, 0.18, 0.16), "weapon_r", B_TRIM, rot_euler=(0.18, 0.0, 0.0))
    elif weapon_kind == "bow":
        cb.add_tapered_limb((-0.18, -0.10, 0.58), 0.016, 0.012, 0.56, 5, "arm_l", B_TRIM, rot_euler=(0.15, 0.0, 0.0))
    elif weapon_kind in ("staff_fire", "crozier"):
        cb.add_tapered_limb((0.18, -0.08, 0.54), 0.016, 0.016, 0.76, 5, "weapon_r", B_ARMOR, rot_euler=(0.10, 0.0, 0.0))
        cb.add_limb_box((0.18, -0.12, 0.92), (0.06, 0.06, 0.08), "weapon_r", B_TRIM)
    elif weapon_kind == "scroll":
        cb.add_limb_box((0.17, -0.10, 0.48), (0.08, 0.12, 0.03), "weapon_r", B_TRIM, rot_euler=(0.35, 0.0, 0.0))

    return cb.build_armature_and_mesh()


def export_rig_glb(rig_obj: bpy.types.Object, out_path: Path) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    rig_obj.select_set(True)
    for child in rig_obj.children:
        child.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_materials="EXPORT",
        export_animations=True,
    )
    print(f"Exported PS1 character -> {out_path}")


def parse_cli_args(argv: list[str]) -> dict[str, str]:
    if "--" not in argv:
        return {}
    extra = argv[argv.index("--") + 1:]
    parsed: dict[str, str] = {}
    i = 0
    while i < len(extra):
        flag = extra[i]
        if flag.startswith("--") and i + 1 < len(extra):
            parsed[flag] = extra[i + 1]
            i += 2
        else:
            i += 1
    return parsed


def main() -> None:
    args = parse_cli_args(sys.argv)
    out_dir = Path(args.get("--out-dir", "game/assets/chars"))
    out_dir.mkdir(parents=True, exist_ok=True)

    clear_scene()

    specs = [
        ("sargath",        (0.56, 0.14, 0.16), (0.86, 0.66, 0.24), (0.24, 0.27, 0.34), (0.14, 0.11, 0.10), "sword",          True,  False, False, 101),
        ("enmet",          (0.19, 0.21, 0.42), (0.40, 0.76, 0.96), (0.16, 0.17, 0.24), (0.12, 0.10, 0.12), "staff_fire",     False, False, True,  102),
        ("tasme",          (0.62, 0.32, 0.14), (0.88, 0.72, 0.38), (0.28, 0.22, 0.18), (0.18, 0.13, 0.10), "lance",          False, True,  False, 103),
        ("bel_iddin",      (0.24, 0.30, 0.36), (0.68, 0.74, 0.80), (0.30, 0.34, 0.40), (0.16, 0.14, 0.13), "halberd_shield", False, True,  False, 104),
        ("sirru",          (0.20, 0.36, 0.22), (0.76, 0.60, 0.36), (0.22, 0.24, 0.20), (0.15, 0.12, 0.10), "bow",            False, False, False, 105),
        ("kadar",          (0.46, 0.18, 0.14), (0.78, 0.50, 0.24), (0.26, 0.24, 0.26), (0.14, 0.10, 0.09), "axe",            False, True,  False, 106),
        ("ilat",           (0.76, 0.80, 0.82), (0.32, 0.70, 0.68), (0.28, 0.32, 0.36), (0.18, 0.15, 0.14), "crozier",        False, False, True,  107),
        ("nashar",         (0.32, 0.30, 0.26), (0.86, 0.80, 0.66), (0.22, 0.20, 0.18), (0.16, 0.14, 0.12), "scroll",         False, False, False, 108),
        ("garrison_guard", (0.42, 0.13, 0.14), (0.52, 0.45, 0.36), (0.20, 0.19, 0.22), (0.18, 0.15, 0.13), "halberd_shield", False, True,  False, 202),
        ("cleric_boss",    (0.28, 0.15, 0.34), (0.80, 0.62, 0.28), (0.20, 0.18, 0.24), (0.22, 0.20, 0.22), "crozier",        True,  False, True,  203),
    ]

    preview_rigs = []
    for idx, (cname, pri, tri, arm, hair, wkind, crown, helm, hood, seed) in enumerate(specs):
        rig = build_humanoid_rig(cname, pri, tri, arm, hair, wkind, crown, helm, seed, has_hood=hood)
        export_rig_glb(rig, out_dir / f"{cname}.glb")
        rig.location = ((idx % 5) * 0.75 - 1.5, -(idx // 5) * 0.85, 0.0)
        preview_rigs.append(rig)

    if "--render-preview" in args:
        world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
        bpy.context.scene.world = world
        if not world.use_nodes:
            world.use_nodes = True
        bg = world.node_tree.nodes.get("Background")
        bg.inputs["Color"].default_value = (0.04, 0.06, 0.11, 1.0)
        bg.inputs["Strength"].default_value = 0.85

        bpy.ops.object.light_add(type="SUN", location=(2.0, -3.0, 4.0))
        sun = bpy.context.active_object
        sun.data.energy = 2.4
        sun.rotation_euler = (math.radians(42), math.radians(15), math.radians(-25))

        bpy.ops.object.light_add(type="POINT", location=(-0.5, -2.5, 1.8))
        pt = bpy.context.active_object
        pt.data.energy = 28.0
        pt.data.color = (1.0, 0.65, 0.30)

        eye = Vector((0.0, -4.2, 1.45))
        target = Vector((0.0, -0.35, 0.50))
        bpy.ops.object.camera_add(location=eye)
        cam = bpy.context.active_object
        cam.rotation_mode = "QUATERNION"
        cam.rotation_quaternion = (target - eye).to_track_quat("-Z", "Y")
        cam.data.lens = 50.0
        bpy.context.scene.camera = cam
        bpy.context.scene.render.engine = "BLENDER_EEVEE"
        bpy.context.scene.render.resolution_x = 1024
        bpy.context.scene.render.resolution_y = 640
        bpy.context.scene.eevee.taa_render_samples = 32
        bpy.context.scene.render.filepath = args["--render-preview"]
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
