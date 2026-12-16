"""
build_f00_blockout.py

Procedurally builds the F0 prologue 3D diorama ("Ur-Nashet, the last night" --
hanging gardens in a rainstorm) in Blender with Chrono Cross-inspired
handpainted brushwork textures, lapis-glazed Babylonian temple brickwork,
cascading terrace waterfalls, lantern-lit arches, and the monumental
winged-bull Goetic demon statue at (9, 1).

Coordinate convention (1 Blender unit = 1 tile):
  col in [0..23] -> X in [col, col + 1]
  row in [0..15] -> Y in [-row - 1, -row]  (Godot Z = -Blender Y)
  elevation      -> Z                       (Godot Y = Blender Z)

Named root objects preserved for Godot gameplay hooks:
  f00_terrain      -- diorama base, flagstones, stairs, retaining walls, span
  f00_wall         -- destructible river wall at row 14 ('W')
  f00_water        -- canal water plane + cascading terrace waterfalls
  f00_foliage      -- cypresses, fern fronds, shrubs, and hanging vine curtains
  f00_props        -- stone/bronze braziers, archway lanterns, and flame embers
  f00_shrine_base  -- stepped basalt sanctuary plinth at (9, 1)
  f00_statue       -- destructible winged-bull + horned demon rider monument
"""

import math
import random
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

_HERE = str(Path(__file__).resolve().parent)
if _HERE not in sys.path:
    sys.path.insert(0, _HERE)

from painterly_textures import generate_painterly_images  # noqa: E402

GRID = """
xxxxxxxxxxxxxxxxxxxxxxxx
TTTTTTTTTSTTTTTTTTTTTTTT
TTTTTTTTT*TTTTTTTTTTTTTT
TTTTTTTTTTTTTTTTTTTTTTTT
xxxxxxxxxxxxxxtttxxxxxxx
gggggggggggggggggggggggg
tttttttttttttttttttttttt
xxxxxtttxxxxxxxxxxxxxxxx
gggggggggggggggggggggggg
tttttttttttttttttttttttt
xxxxxxxxxxxxxxxtttxxxxxx
gggggggggggggggggggggggg
cccccccccccacccccccccccc
........................
WWWWWWWWWWWWWWWWWWWWWWWW
........................
""".strip("\n").split("\n")

ROWS = len(GRID)
COLS = len(GRID[0])
STATUE_ROW, STATUE_COL = next(
    (r, line.find("S")) for r, line in enumerate(GRID) if "S" in line
)

WATERFALL_COLS = (3, 20)

Z_BASE_BOTTOM = -0.85
Z_COURT = 0.15
Z_CANAL_BED = -0.55
Z_WATER = -0.08
Z_WALL_TOP = 1.65

Z_TIER1_GARDEN = 0.38
Z_WALL1_TOP = 1.42
Z_TIER2_WALK = 1.05
Z_TIER2_GARDEN = 1.14
Z_WALL2_TOP = 2.22
Z_TIER3_WALK = 1.82
Z_TIER3_GARDEN = 1.90
Z_WALL3_TOP = 3.00
Z_TEMPLE_FLOOR = 2.58
Z_TEMPLE_BACK_TOP = 5.20


def clear_scene() -> None:
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        if mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    for mat in list(bpy.data.materials):
        if mat.users == 0:
            bpy.data.materials.remove(mat)
    for img in list(bpy.data.images):
        if img.users == 0:
            bpy.data.images.remove(img)


def make_material(
    name: str,
    rgb: tuple[float, float, float] = (1.0, 1.0, 1.0),
    image: bpy.types.Image | None = None,
    roughness: float = 0.68,
    metallic: float = 0.0,
    coat_weight: float = 0.15,
    coat_roughness: float = 0.28,
    emission_rgb: tuple[float, float, float] | None = None,
    emission_strength: float = 0.0,
    alpha: float = 1.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    if not mat.use_nodes:
        mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat_weight
        bsdf.inputs["Coat Roughness"].default_value = coat_roughness

    if image is not None:
        tex_node = nt.nodes.new("ShaderNodeTexImage")
        tex_node.image = image
        if rgb != (1.0, 1.0, 1.0):
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs[7].default_value = (*rgb, 1.0)
            nt.links.new(tex_node.outputs["Color"], mix.inputs[6])
            nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        else:
            nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)

    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "blend_method"):
            mat.blend_method = "BLEND"
    if emission_rgb:
        bsdf.inputs["Emission Color"].default_value = (*emission_rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def create_palette() -> dict[str, bpy.types.Material]:
    imgs = generate_painterly_images(size=512)
    return {
        "plinth": make_material("mat_plinth", (0.14, 0.15, 0.18), image=imgs["retaining"], roughness=0.82, coat_weight=0.08),
        "canal_stone": make_material("mat_canal_stone", (0.65, 0.75, 0.80), image=imgs["retaining"], roughness=0.45, coat_weight=0.42),
        # Courtyard & promenade flagstones
        "court_0": make_material("mat_court_0", (1.00, 0.98, 0.94), image=imgs["flagstone"], roughness=0.60, coat_weight=0.22),
        "court_1": make_material("mat_court_1", (0.88, 0.90, 0.92), image=imgs["flagstone"], roughness=0.64, coat_weight=0.20),
        "court_2": make_material("mat_court_2", (1.06, 1.00, 0.90), image=imgs["flagstone"], roughness=0.58, coat_weight=0.24),
        # Stairs & promenade trim
        "stair_0": make_material("mat_stair_0", (1.02, 0.95, 0.85), image=imgs["temple"], roughness=0.64, coat_weight=0.18),
        "stair_1": make_material("mat_stair_1", (0.90, 0.86, 0.80), image=imgs["temple"], roughness=0.68, coat_weight=0.16),
        # Retaining walls & blind-arch recesses
        "retaining_0": make_material("mat_retaining_0", (0.96, 0.95, 0.92), image=imgs["retaining"], roughness=0.70, coat_weight=0.16),
        "retaining_1": make_material("mat_retaining_1", (0.76, 0.78, 0.84), image=imgs["retaining"], roughness=0.74, coat_weight=0.14),
        "retaining_2": make_material("mat_retaining_2", (1.08, 1.02, 0.94), image=imgs["retaining"], roughness=0.68, coat_weight=0.18),
        # High temple terrace tiles
        "temple_0": make_material("mat_temple_0", (0.96, 0.94, 0.90), image=imgs["temple"], roughness=0.56, coat_weight=0.25),
        "temple_1": make_material("mat_temple_1", (0.82, 0.84, 0.88), image=imgs["temple"], roughness=0.60, coat_weight=0.22),
        "temple_trim": make_material("mat_temple_trim", (1.08, 1.02, 0.92), image=imgs["temple"], roughness=0.62, coat_weight=0.18),
        # Lapis-lazuli glazed Babylonian temple brickwork
        "lapis_0": make_material("mat_lapis_0", (1.00, 1.00, 1.00), image=imgs["lapis"], roughness=0.46, coat_weight=0.35),
        "lapis_1": make_material("mat_lapis_1", (0.78, 0.84, 0.96), image=imgs["lapis"], roughness=0.52, coat_weight=0.30),
        # Destructible terracotta river wall
        "wall_0": make_material("mat_wall_0", (1.00, 0.96, 0.92), image=imgs["terracotta"], roughness=0.72, coat_weight=0.12),
        "wall_1": make_material("mat_wall_1", (0.86, 0.82, 0.80), image=imgs["terracotta"], roughness=0.75, coat_weight=0.10),
        "wall_2": make_material("mat_wall_2", (1.10, 1.02, 0.94), image=imgs["terracotta"], roughness=0.68, coat_weight=0.14),
        # Planted terrace soil & foliage
        "soil": make_material("mat_soil", (0.45, 0.38, 0.30), image=imgs["turf"], roughness=0.86, coat_weight=0.10),
        "turf": make_material("mat_turf", (0.96, 1.00, 0.94), image=imgs["turf"], roughness=0.72, coat_weight=0.16),
        "foliage_dark": make_material("mat_foliage_dark", (0.72, 0.82, 0.86), image=imgs["foliage"], roughness=0.64, coat_weight=0.18),
        "foliage_mid": make_material("mat_foliage_mid", (0.96, 1.00, 0.96), image=imgs["foliage"], roughness=0.60, coat_weight=0.20),
        "foliage_bright": make_material("mat_foliage_bright", (1.12, 1.12, 0.94), image=imgs["foliage"], roughness=0.58, coat_weight=0.22),
        # Water & waterfall froth
        "water": make_material(
            "mat_water", (0.06, 0.22, 0.30),
            roughness=0.08, coat_weight=0.90, coat_roughness=0.05, alpha=0.85,
        ),
        "waterfall": make_material(
            "mat_waterfall", (0.38, 0.64, 0.78),
            roughness=0.16, coat_weight=0.65, coat_roughness=0.08,
            emission_rgb=(0.18, 0.36, 0.48), emission_strength=0.45, alpha=0.88,
        ),
        # Seize seal & bronze props
        "seize_gold": make_material(
            "mat_seize_gold", (0.95, 0.72, 0.26),
            roughness=0.32, metallic=0.82, coat_weight=0.30,
            emission_rgb=(0.65, 0.42, 0.10), emission_strength=0.65,
        ),
        "bronze": make_material(
            "mat_bronze", (0.36, 0.25, 0.16),
            roughness=0.44, metallic=0.78, coat_weight=0.22,
        ),
        "flame": make_material(
            "mat_flame", (1.0, 0.54, 0.16),
            roughness=0.24, coat_weight=0.0,
            emission_rgb=(1.0, 0.52, 0.16), emission_strength=9.5,
        ),
        "portal_glow": make_material(
            "mat_portal_glow", (0.28, 0.14, 0.06),
            roughness=0.70, coat_weight=0.0,
            emission_rgb=(0.95, 0.48, 0.14), emission_strength=1.45,
        ),
        # Shrine plinth & winged-bull Goetic demon statue
        "shrine_stone": make_material("mat_shrine_stone", (1.02, 0.98, 0.90), image=imgs["temple"], roughness=0.58, coat_weight=0.22),
        "idol_basalt": make_material("mat_idol_basalt", (1.00, 0.96, 0.92), image=imgs["idol"], roughness=0.48, metallic=0.25, coat_weight=0.32),
        "idol_wing": make_material("mat_idol_wing", (1.15, 1.06, 0.96), image=imgs["idol"], roughness=0.44, metallic=0.38, coat_weight=0.34),
        "idol_inlay": make_material(
            "mat_idol_inlay", (0.82, 0.58, 0.22),
            roughness=0.32, metallic=0.84, coat_weight=0.26,
        ),
        "idol_glow": make_material(
            "mat_idol_glow", (1.0, 0.56, 0.16),
            roughness=0.20, coat_weight=0.10,
            emission_rgb=(1.0, 0.54, 0.16), emission_strength=7.0,
        ),
    }


class MeshCollector:
    """Accumulates geometry in a single bmesh with triplanar UVs and optional local transform."""

    def __init__(self, name: str, palette: dict[str, bpy.types.Material], uv_scale: float = 0.45):
        self.name = name
        self.palette = palette
        self.uv_scale = uv_scale
        self.bm = bmesh.new()
        self.mat_index_map: dict[str, int] = {}
        self.mat_order: list[str] = []
        self.xform: Matrix = Matrix.Identity(4)

    def _mat_idx(self, mat_key: str) -> int:
        if mat_key not in self.mat_index_map:
            self.mat_index_map[mat_key] = len(self.mat_order)
            self.mat_order.append(mat_key)
        return self.mat_index_map[mat_key]

    def _finalize_faces(self, faces: list, mat_key: str, smooth: bool = False) -> None:
        idx = self._mat_idx(mat_key)
        for f in faces:
            if f.is_valid:
                f.material_index = idx
                f.smooth = smooth

    def add_box(
        self,
        x0: float,
        x1: float,
        y0: float,
        y1: float,
        z0: float,
        z1: float,
        mat_key: str,
        bevel: float = 0.0,
        tilt_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> None:
        cx, cy, cz = 0.5 * (x0 + x1), 0.5 * (y0 + y1), 0.5 * (z0 + z1)
        sx, sy, sz = max(0.002, x1 - x0), max(0.002, y1 - y0), max(0.002, z1 - z0)
        local_xform = (
            Matrix.Translation((cx, cy, cz))
            @ Euler(tilt_euler, "XYZ").to_matrix().to_4x4()
            @ Matrix.Diagonal((sx, sy, sz, 1.0))
        )
        ret = bmesh.ops.create_cube(self.bm, size=1.0, matrix=self.xform @ local_xform)
        faces = list({f for v in ret["verts"] for f in v.link_faces})
        self._finalize_faces(faces, mat_key, smooth=False)
        if bevel > 0.0:
            edges = list({e for f in faces for e in f.edges})
            b_ret = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=min(bevel, 0.25 * min(sx, sy, sz)),
                segments=1,
                affect="EDGES",
                clamp_overlap=True,
            )
            self._finalize_faces(b_ret.get("faces", []), mat_key, smooth=False)

    def add_cone(
        self,
        center: tuple[float, float, float],
        r1: float,
        r2: float,
        depth: float,
        segments: int,
        mat_key: str,
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        smooth: bool = False,
    ) -> None:
        local_xform = (
            Matrix.Translation(center)
            @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        )
        ret = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=r1,
            radius2=r2,
            depth=depth,
            matrix=self.xform @ local_xform,
        )
        faces = list({f for v in ret["verts"] for f in v.link_faces})
        self._finalize_faces(faces, mat_key, smooth=smooth)

    def add_icosphere(
        self,
        center: tuple[float, float, float],
        radius: float,
        subdivisions: int,
        mat_key: str,
        scale: tuple[float, float, float] = (1.0, 1.0, 1.0),
        rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
        smooth: bool = True,
    ) -> None:
        local_xform = (
            Matrix.Translation(center)
            @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
            @ Matrix.Diagonal((*scale, 1.0))
        )
        ret = bmesh.ops.create_icosphere(
            self.bm,
            subdivisions=subdivisions,
            radius=radius,
            matrix=self.xform @ local_xform,
        )
        faces = list({f for v in ret["verts"] for f in v.link_faces})
        self._finalize_faces(faces, mat_key, smooth=smooth)

    def add_limb(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        r0: float,
        r1: float,
        segments: int,
        mat_key: str,
        smooth: bool = True,
    ) -> None:
        """Connects two 3D points with a tapered cylinder."""
        v0 = Vector(p0)
        v1 = Vector(p1)
        vec = v1 - v0
        length = vec.length
        if length < 1e-4:
            return
        mid = 0.5 * (v0 + v1)
        quat = Vector((0.0, 0.0, 1.0)).rotation_difference(vec.normalized())
        local_xform = Matrix.Translation(mid) @ quat.to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=r0,
            radius2=r1,
            depth=length,
            matrix=self.xform @ local_xform,
        )
        faces = list({f for v in ret["verts"] for f in v.link_faces})
        self._finalize_faces(faces, mat_key, smooth=smooth)

    def add_arch_spandrel(
        self,
        x0: float,
        x1: float,
        y0: float,
        y1: float,
        z_spring: float,
        z_top: float,
        mat_key: str,
        segments: int = 8,
    ) -> None:
        cx = 0.5 * (x0 + x1)
        r = 0.5 * (x1 - x0)
        faces = []
        for i in range(segments):
            a0 = math.pi * (i / segments)
            a1 = math.pi * ((i + 1) / segments)
            ix0 = cx - math.cos(a0) * r
            iz0 = z_spring + math.sin(a0) * r * 0.85
            ix1 = cx - math.cos(a1) * r
            iz1 = z_spring + math.sin(a1) * r * 0.85
            ox0 = x0 if i == 0 else ix0
            ox1 = x1 if i == segments - 1 else ix1
            verts_f = [
                self.bm.verts.new(self.xform @ Vector((ix0, y0, iz0))),
                self.bm.verts.new(self.xform @ Vector((ix1, y0, iz1))),
                self.bm.verts.new(self.xform @ Vector((ox1, y0, z_top))),
                self.bm.verts.new(self.xform @ Vector((ox0, y0, z_top))),
            ]
            verts_b = [
                self.bm.verts.new(self.xform @ Vector((ix0, y1, iz0))),
                self.bm.verts.new(self.xform @ Vector((ix1, y1, iz1))),
                self.bm.verts.new(self.xform @ Vector((ox1, y1, z_top))),
                self.bm.verts.new(self.xform @ Vector((ox0, y1, z_top))),
            ]
            faces.append(self.bm.faces.new(verts_f))
            faces.append(self.bm.faces.new(list(reversed(verts_b))))
            faces.append(self.bm.faces.new([verts_f[0], verts_b[0], verts_b[1], verts_f[1]]))
            faces.append(self.bm.faces.new([verts_f[3], verts_f[2], verts_b[2], verts_b[3]]))
        self._finalize_faces(faces, mat_key, smooth=False)

    def add_grid_plane(
        self,
        x0: float,
        x1: float,
        y0: float,
        y1: float,
        z: float,
        nx: int,
        ny: int,
        mat_key: str,
        ripple_amp: float = 0.0,
    ) -> None:
        verts_grid = []
        for iy in range(ny + 1):
            row_v = []
            y = y0 + (y1 - y0) * (iy / ny)
            for ix in range(nx + 1):
                x = x0 + (x1 - x0) * (ix / nx)
                dz = ripple_amp * math.sin(x * 3.1 + y * 5.2) * math.cos(x * 1.7) if ripple_amp else 0.0
                row_v.append(self.bm.verts.new(self.xform @ Vector((x, y, z + dz))))
            verts_grid.append(row_v)
        faces = []
        for iy in range(ny):
            for ix in range(nx):
                f = self.bm.faces.new([
                    verts_grid[iy][ix],
                    verts_grid[iy][ix + 1],
                    verts_grid[iy + 1][ix + 1],
                    verts_grid[iy + 1][ix],
                ])
                faces.append(f)
        self._finalize_faces(faces, mat_key, smooth=True)

    def add_waterfall_drop(
        self,
        x0: float,
        x1: float,
        y_top: float,
        y_bot: float,
        z_top: float,
        z_bot: float,
        mat_key: str,
    ) -> None:
        """Creates a curved, billowing waterfall sheet spilling over a terrace lip."""
        nx, ny = 6, 8
        verts_grid = []
        for iy in range(ny + 1):
            t = iy / ny
            # Ease outward over lip then drop down into basin
            y = y_top + (y_bot - y_top) * (t ** 0.72)
            z = z_top + (z_bot - z_top) * (t ** 1.45)
            row_v = []
            for ix in range(nx + 1):
                tx = ix / nx
                x = x0 + (x1 - x0) * tx
                bulge = 0.03 * math.sin(tx * math.pi) * math.sin(t * math.pi * 2.5)
                row_v.append(self.bm.verts.new(self.xform @ Vector((x, y - bulge, z))))
            verts_grid.append(row_v)
        faces = []
        for iy in range(ny):
            for ix in range(nx):
                faces.append(self.bm.faces.new([
                    verts_grid[iy][ix],
                    verts_grid[iy + 1][ix],
                    verts_grid[iy + 1][ix + 1],
                    verts_grid[iy][ix + 1],
                ]))
        self._finalize_faces(faces, mat_key, smooth=True)

    def _apply_triplanar_uvs(self) -> None:
        uv_layer = self.bm.loops.layers.uv.verify()
        s = self.uv_scale
        for f in self.bm.faces:
            n = f.normal
            ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
            for loop in f.loops:
                co = loop.vert.co
                if az >= ax and az >= ay:
                    uv = (co.x * s, co.y * s)
                elif ay >= ax and ay >= az:
                    uv = (co.x * s, co.z * s)
                else:
                    uv = (co.y * s, co.z * s)
                loop[uv_layer].uv = uv

    def build(self) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        self._apply_triplanar_uvs()
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for key in self.mat_order:
            mesh.materials.append(self.palette[key])
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def tile_y(row: int) -> tuple[float, float]:
    return float(-row - 1), float(-row)


def add_flagstone_tile(
    mc: MeshCollector,
    col: int,
    row: int,
    z_base: float,
    z_top: float,
    mat_pool: tuple[str, ...],
    rng: random.Random,
) -> None:
    y0, y1 = tile_y(row)
    mc.add_box(col, col + 1, y0, y1, z_base, z_top - 0.032, mat_pool[1])
    gap = 0.024
    mid_x = 0.50 + rng.uniform(-0.07, 0.07)
    mid_y = 0.50 + rng.uniform(-0.07, 0.07)
    quads = (
        (col + gap, col + mid_x - gap * 0.5, y0 + gap, y0 + mid_y - gap * 0.5),
        (col + mid_x + gap * 0.5, col + 1 - gap, y0 + gap, y0 + mid_y - gap * 0.5),
        (col + gap, col + mid_x - gap * 0.5, y0 + mid_y + gap * 0.5, y1 - gap),
        (col + mid_x + gap * 0.5, col + 1 - gap, y0 + mid_y + gap * 0.5, y1 - gap),
    )
    for px0, px1, py0, py1 in quads:
        dz = rng.uniform(-0.010, 0.012)
        tilt = (rng.uniform(-0.015, 0.015), rng.uniform(-0.015, 0.015), 0.0)
        mc.add_box(px0, px1, py0, py1, z_top - 0.04, z_top + dz, rng.choice(mat_pool), bevel=0.016, tilt_euler=tilt)


def add_stair_tile(
    mc: MeshCollector,
    col: int,
    row: int,
    z_low: float,
    z_high: float,
    steps: int = 4,
    has_left_cheek: bool = False,
    has_right_cheek: bool = False,
) -> None:
    y0, y1 = tile_y(row)
    mc.add_box(col, col + 1, y0, y1, 0.0, z_low, "retaining_1")
    step_depth = 1.0 / steps
    step_rise = (z_high - z_low) / steps
    for s in range(steps):
        sy0 = y0 + s * step_depth
        sy1 = y0 + (s + 1) * step_depth
        sz1 = z_low + (s + 1) * step_rise
        mat = "stair_0" if s % 2 == 0 else "stair_1"
        mc.add_box(col + 0.01, col + 0.99, sy0, sy1, z_low - 0.05, sz1, mat, bevel=0.018)
    cheek_h = z_high + 0.24
    if has_left_cheek:
        mc.add_box(col - 0.02, col + 0.15, y0, y1, z_low - 0.05, cheek_h, "temple_trim", bevel=0.022)
    if has_right_cheek:
        mc.add_box(col + 0.85, col + 1.02, y0, y1, z_low - 0.05, cheek_h, "temple_trim", bevel=0.022)


def add_retaining_wall_tile(
    mc: MeshCollector,
    col: int,
    row: int,
    z_foot: float,
    z_top: float,
    rng: random.Random,
    buttress_interval: int = 3,
    is_spillway: bool = False,
    props: MeshCollector | None = None,
    has_lantern: bool = False,
) -> None:
    y0, y1 = tile_y(row)
    wall_mats = ("retaining_0", "retaining_1", "retaining_2")
    if is_spillway:
        # Carved waterfall stone spillway chute: sunken basin sill + flanking curb walls
        mc.add_box(col, col + 0.18, y0 - 0.06, y1 + 0.02, z_foot - 0.12, z_top + 0.06, "temple_trim", bevel=0.02)
        mc.add_box(col + 0.82, col + 1.0, y0 - 0.06, y1 + 0.02, z_foot - 0.12, z_top + 0.06, "temple_trim", bevel=0.02)
        mc.add_box(col + 0.16, col + 0.84, y0 + 0.04, y1, z_foot - 0.12, z_top - 0.26, "canal_stone")
        return

    mc.add_box(col, col + 1, y0 - 0.06, y1 + 0.02, z_foot - 0.15, z_foot + 0.24, "retaining_1", bevel=0.02)
    # Deep recessed inner niche backing so archway lanterns cast a warm alcove glow
    mc.add_box(col, col + 1, y0 + 0.20, y1, z_foot, z_top - 0.14, "retaining_1")
    pier_w = 0.15
    z_spring = max(z_foot + 0.28, z_top - 0.56)
    mc.add_box(col, col + pier_w, y0 - 0.02, y1, z_foot + 0.22, z_top - 0.14, rng.choice(wall_mats), bevel=0.016)
    mc.add_box(col + 1 - pier_w, col + 1, y0 - 0.02, y1, z_foot + 0.22, z_top - 0.14, rng.choice(wall_mats), bevel=0.016)
    mc.add_arch_spandrel(col + pier_w, col + 1 - pier_w, y0 - 0.02, y0 + 0.18, z_spring, z_top - 0.14, rng.choice(wall_mats))
    mc.add_box(col, col + 1, y0 - 0.07, y1 + 0.03, z_top - 0.14, z_top, "temple_trim", bevel=0.022)
    if col % buttress_interval == 0:
        mc.add_box(col - 0.09, col + 0.11, y0 - 0.14, y0 + 0.12, z_foot - 0.1, z_top + 0.05, "retaining_0", bevel=0.02)

    if has_lantern and props is not None:
        lx, ly, lz = col + 0.5, y0 + 0.10, z_foot + 0.34
        props.add_box(lx - 0.08, lx + 0.08, ly - 0.08, ly + 0.08, z_foot + 0.22, lz, "bronze", bevel=0.01)
        props.add_icosphere((lx, ly, lz + 0.07), 0.075, 2, "flame", scale=(0.9, 0.9, 1.35), smooth=True)


def add_temple_backdrop_tile(
    mc: MeshCollector,
    col: int,
    row: int,
    z_foot: float,
    z_top: float,
    props: MeshCollector,
) -> None:
    """Ishtar-Gate lapis-lazuli glazed Babylonian brickwork with stepped battlements."""
    y0, y1 = tile_y(row)
    is_sanctuary_core = 7 <= col <= 11
    wall_h = z_top + (0.95 if is_sanctuary_core else 0.0)
    lapis_mat = "lapis_0" if col % 2 == 0 else "lapis_1"

    # Base plinth + lapis ashlar backing
    mc.add_box(col, col + 1, y0 - 0.06, y1 + 0.02, z_foot - 0.1, z_foot + 0.28, "temple_trim", bevel=0.02)
    mc.add_box(col, col + 1, y0 + 0.18, y1, z_foot + 0.26, wall_h - 0.28, "retaining_1")

    # Lapis piers + Romanesque arch facade
    pier_w = 0.16
    z_spring = wall_h - 1.05
    mc.add_box(col, col + pier_w, y0 - 0.02, y1, z_foot + 0.26, wall_h - 0.28, lapis_mat, bevel=0.016)
    mc.add_box(col + 1 - pier_w, col + 1, y0 - 0.02, y1, z_foot + 0.26, wall_h - 0.28, lapis_mat, bevel=0.016)
    mc.add_arch_spandrel(col + pier_w, col + 1 - pier_w, y0 - 0.02, y0 + 0.16, z_spring, wall_h - 0.28, lapis_mat)

    # Recessed lapis inner wall panel (warm lit doorway glow behind the statue flanks)
    if col in (8, 10):
        # Warm glowing temple sanctuary portals flanking the idol (soft amber interior, not blown-out white)
        mc.add_box(col + 0.18, col + 0.82, y0 + 0.14, y0 + 0.22, z_foot + 0.28, z_foot + 1.48, "bronze", bevel=0.015)
        mc.add_box(col + 0.25, col + 0.75, y0 + 0.18, y0 + 0.24, z_foot + 0.28, z_foot + 1.38, "portal_glow")
    else:
        mc.add_box(col + 0.14, col + 0.86, y0 + 0.12, y1, z_foot + 0.26, wall_h - 0.28, lapis_mat)

    # Golden frieze inlay band & upper cornice + Babylonian stepped merlons
    mc.add_box(col, col + 1, y0 - 0.06, y1 + 0.04, wall_h - 0.36, wall_h - 0.24, "idol_inlay", bevel=0.015)
    mc.add_box(col, col + 1, y0 - 0.08, y1 + 0.04, wall_h - 0.24, wall_h, lapis_mat, bevel=0.02)
    if col % 2 == 0 or is_sanctuary_core:
        mc.add_box(col + 0.15, col + 0.85, y0 - 0.05, y0 + 0.35, wall_h, wall_h + 0.24, lapis_mat, bevel=0.016)
        mc.add_box(col + 0.28, col + 0.72, y0 - 0.05, y0 + 0.35, wall_h + 0.24, wall_h + 0.38, "temple_trim", bevel=0.014)


def add_brazier(
    props: MeshCollector,
    x: float,
    y: float,
    z_base: float,
    scale: float = 1.0,
) -> None:
    props.add_box(
        x - 0.15 * scale, x + 0.15 * scale,
        y - 0.15 * scale, y + 0.15 * scale,
        z_base, z_base + 0.26 * scale,
        "temple_trim", bevel=0.018,
    )
    props.add_cone((x, y, z_base + 0.34 * scale), 0.06 * scale, 0.17 * scale, 0.16 * scale, 12, "bronze", smooth=True)
    props.add_cone((x, y, z_base + 0.45 * scale), 0.17 * scale, 0.13 * scale, 0.07 * scale, 12, "bronze", smooth=True)
    props.add_icosphere((x, y, z_base + 0.48 * scale), 0.085 * scale, 2, "flame", scale=(0.9, 0.9, 1.45), smooth=True)


def add_cypress(
    foliage: MeshCollector,
    x: float,
    y: float,
    z_base: float,
    height: float,
    rng: random.Random,
) -> None:
    foliage.add_cone((x, y, z_base + 0.13), 0.055, 0.04, 0.26, 8, "soil", smooth=True)
    lobes = [
        (0.24, 0.24, (1.0, 0.95, 1.45), "foliage_dark"),
        (0.45, 0.22, (0.95, 1.0, 1.55), "foliage_mid"),
        (0.66, 0.17, (0.9, 0.9, 1.65), "foliage_mid"),
        (0.86, 0.11, (0.8, 0.8, 1.75), "foliage_bright"),
    ]
    for frac, r, sc, mat in lobes:
        ox = rng.uniform(-0.04, 0.04)
        oy = rng.uniform(-0.04, 0.04)
        foliage.add_icosphere((x + ox, y + oy, z_base + 0.22 + height * frac), r, 2, mat, scale=sc, smooth=True)


def add_fern_clump(
    foliage: MeshCollector,
    x: float,
    y: float,
    z_base: float,
    scale: float,
    rng: random.Random,
) -> None:
    mats = ("foliage_dark", "foliage_mid", "foliage_bright")
    for i in range(4):
        ang = i * (math.tau / 4.0) + rng.uniform(-0.35, 0.35)
        ox = math.cos(ang) * 0.11 * scale
        oy = math.sin(ang) * 0.11 * scale
        r = rng.uniform(0.14, 0.20) * scale
        foliage.add_icosphere(
            (x + ox, y + oy, z_base + r * 0.45), r, 2, mats[i % 3],
            scale=(1.2, 1.1, 0.65), rot_euler=(0.0, 0.0, ang), smooth=True,
        )
    for i in range(4):
        ang = i * (math.tau / 4.0) + rng.uniform(0.15, 0.55)
        fx = x + math.cos(ang) * 0.18 * scale
        fy = y + math.sin(ang) * 0.18 * scale
        foliage.add_icosphere(
            (fx, fy, z_base + 0.13 * scale), 0.11 * scale, 2, "foliage_bright",
            scale=(1.65, 0.55, 0.28), rot_euler=(0.0, -0.35, ang), smooth=True,
        )


def add_hanging_vines(
    foliage: MeshCollector,
    x: float,
    y_face: float,
    z_top: float,
    drop: float,
    rng: random.Random,
) -> None:
    for s in range(3):
        sx = x + (s - 1) * 0.20 + rng.uniform(-0.05, 0.05)
        s_drop = drop * rng.uniform(0.75, 1.15)
        clusters = max(4, int(s_drop / 0.15))
        for i in range(clusters):
            t = i / max(1, clusters - 1)
            vz = z_top - t * s_drop
            vx = sx + math.sin(t * 4.0 + s) * 0.03
            vy = y_face - rng.uniform(0.03, 0.08)
            r = rng.uniform(0.09, 0.14) * (1.0 - 0.35 * t)
            mat = "foliage_bright" if i == 0 else ("foliage_mid" if (i + s) % 2 == 0 else "foliage_dark")
            foliage.add_icosphere((vx, vy, vz), r, 2, mat, scale=(1.05, 0.55, 1.35), smooth=True)


def build_winged_bull_demon(
    statue: MeshCollector,
    scx: float,
    scy: float,
    z_plinth: float,
    yaw: float = -0.45,
) -> None:
    """
    Sculpts the monumental Goetic demon statue matching the Nano Banana concept:
    a muscular winged horned bull with a crowned, bearded demon rider holding
    a crescent-tipped scepter, angled 3/4 toward the player camera.
    Local space: -Y = forward (south), +Y = rear, +/-X = sides, +Z = up.
    """
    statue.xform = Matrix.Translation((scx, scy, z_plinth)) @ Matrix.Rotation(yaw, 4, "Z")

    # --- 1. Winged Bull Body -------------------------------------------------
    statue.add_icosphere((0.0, -0.22, 0.88), 0.28, 3, "idol_basalt", scale=(0.82, 1.05, 0.92), smooth=True)
    statue.add_icosphere((0.0, 0.04, 0.86), 0.26, 3, "idol_basalt", scale=(0.78, 1.25, 0.84), smooth=True)
    statue.add_icosphere((0.0, 0.30, 0.85), 0.25, 3, "idol_basalt", scale=(0.80, 0.96, 0.88), smooth=True)
    # Gilded saddle-cloth draped over the bull's back
    statue.add_box(-0.24, 0.24, -0.14, 0.24, 0.84, 1.12, "idol_inlay", bevel=0.025)

    # Rear legs (planted)
    for sx in (-1.0, 1.0):
        statue.add_limb((sx * 0.16, 0.34, 0.82), (sx * 0.17, 0.38, 0.42), 0.11, 0.075, 10, "idol_basalt")
        statue.add_limb((sx * 0.17, 0.38, 0.42), (sx * 0.16, 0.35, 0.05), 0.075, 0.058, 10, "idol_basalt")
        statue.add_cone((sx * 0.16, 0.35, 0.04), 0.078, 0.058, 0.08, 10, "idol_inlay", smooth=True)
    # Front left leg (planted) & front right leg (heroically raised stride)
    statue.add_limb((-0.17, -0.26, 0.82), (-0.18, -0.28, 0.42), 0.105, 0.072, 10, "idol_basalt")
    statue.add_limb((-0.18, -0.28, 0.42), (-0.18, -0.32, 0.05), 0.072, 0.056, 10, "idol_basalt")
    statue.add_cone((-0.18, -0.32, 0.04), 0.076, 0.056, 0.08, 10, "idol_inlay", smooth=True)

    statue.add_limb((0.17, -0.26, 0.82), (0.19, -0.45, 0.56), 0.105, 0.072, 10, "idol_basalt")
    statue.add_limb((0.19, -0.45, 0.56), (0.18, -0.42, 0.24), 0.072, 0.056, 10, "idol_basalt")
    statue.add_cone((0.18, -0.42, 0.22), 0.076, 0.056, 0.08, 10, "idol_inlay", smooth=True)

    # Tail curving down behind hindquarters
    statue.add_limb((0.0, 0.50, 0.90), (0.04, 0.58, 0.52), 0.036, 0.024, 8, "idol_basalt")
    statue.add_icosphere((0.04, 0.58, 0.48), 0.05, 2, "idol_inlay", scale=(0.8, 0.8, 1.5), smooth=True)

    # Bull neck, head, muzzle, ears & sweeping crescent horns
    statue.add_limb((0.0, -0.32, 0.98), (0.0, -0.46, 1.28), 0.22, 0.16, 12, "idol_basalt")
    statue.add_icosphere((0.0, -0.54, 1.32), 0.18, 2, "idol_basalt", scale=(0.90, 1.10, 0.95), smooth=True)
    statue.add_limb((0.0, -0.56, 1.30), (0.0, -0.74, 1.18), 0.14, 0.095, 10, "idol_basalt")
    # Glowing bronze nose-ring & subtle eyes
    statue.add_cone((0.0, -0.75, 1.14), 0.045, 0.045, 0.02, 10, "idol_inlay", rot_euler=(math.pi * 0.5, 0.0, 0.0), smooth=True)
    for sx in (-1.0, 1.0):
        # Bull horns curving outward, forward, and upward
        statue.add_limb((sx * 0.11, -0.52, 1.44), (sx * 0.25, -0.56, 1.54), 0.048, 0.034, 8, "idol_inlay")
        statue.add_limb((sx * 0.25, -0.56, 1.54), (sx * 0.22, -0.68, 1.72), 0.034, 0.010, 8, "idol_inlay")

    # --- 2. Sweeping Feathered Lamassu Wings -------------------------------
    for sx in (-1.0, 1.0):
        # Gilded shoulder wing-bow
        statue.add_limb((sx * 0.20, -0.18, 1.00), (sx * 0.34, 0.02, 1.56), 0.065, 0.048, 10, "idol_inlay")
        statue.add_limb((sx * 0.34, 0.02, 1.56), (sx * 0.40, 0.42, 2.02), 0.048, 0.026, 10, "idol_inlay")
        # 6 sweeping overlapping blade-feathers fanning out & back
        for fi in range(6):
            t = fi / 5.0
            root = Vector((sx * (0.22 + t * 0.14), -0.10 + t * 0.36, 1.06 + t * 0.72))
            tip = Vector((sx * (0.34 + t * 0.18), 0.38 + t * 0.46, 1.24 + t * 0.94))
            mid = 0.5 * (root + tip)
            vec = tip - root
            pitch = math.atan2(vec.z, max(0.05, math.hypot(vec.x, vec.y)))
            statue.add_icosphere(
                tuple(mid),
                radius=0.14 - t * 0.02,
                subdivisions=2,
                mat_key="idol_wing",
                scale=(0.24, 2.45, 0.62),
                rot_euler=(pitch, 0.0, sx * 0.24),
                smooth=True,
            )

    # --- 3. Crowned & Horned Demon Rider -------------------------------------
    # Rider legs straddling saddle
    for sx in (-1.0, 1.0):
        statue.add_limb((sx * 0.18, 0.04, 1.16), (sx * 0.27, -0.02, 0.88), 0.075, 0.058, 8, "idol_basalt")
        statue.add_limb((sx * 0.27, -0.02, 0.88), (sx * 0.24, 0.06, 0.62), 0.058, 0.045, 8, "idol_basalt")

    # Torso, gilded belt, armored chest & billowing cape
    statue.add_icosphere((0.0, 0.04, 1.22), 0.18, 2, "idol_basalt", scale=(1.05, 0.85, 1.05), smooth=True)
    statue.add_cone((0.0, 0.04, 1.32), 0.17, 0.19, 0.10, 12, "idol_inlay", smooth=True)
    statue.add_cone((0.0, 0.04, 1.56), 0.17, 0.23, 0.42, 12, "idol_basalt", smooth=True)
    # Billowing rear cloak
    statue.add_limb((0.0, 0.16, 1.72), (0.0, 0.34, 1.12), 0.20, 0.30, 10, "idol_basalt")
    # Chest sigil glow
    statue.add_icosphere((0.0, -0.14, 1.60), 0.055, 2, "idol_glow", scale=(1.0, 0.5, 1.2), smooth=True)

    # Shoulders & arms: left gripping reins, right holding tall Goetic scepter
    for sx in (-1.0, 1.0):
        statue.add_icosphere((sx * 0.24, 0.02, 1.72), 0.095, 2, "idol_inlay", smooth=True)
    statue.add_limb((-0.24, 0.02, 1.70), (-0.24, -0.18, 1.46), 0.065, 0.052, 8, "idol_basalt")
    statue.add_limb((-0.24, -0.18, 1.46), (-0.08, -0.36, 1.32), 0.052, 0.042, 8, "idol_basalt")

    statue.add_limb((0.24, 0.02, 1.70), (0.38, -0.06, 1.62), 0.065, 0.052, 8, "idol_basalt")
    statue.add_limb((0.38, -0.06, 1.62), (0.46, -0.18, 1.72), 0.052, 0.042, 8, "idol_basalt")

    # Tall bronze Goetic scepter / crescent staff (clear of face/crown silhouette)
    statue.add_limb((0.47, -0.18, 0.92), (0.47, -0.18, 2.38), 0.026, 0.022, 8, "idol_inlay")
    statue.add_icosphere((0.47, -0.18, 2.52), 0.068, 2, "idol_glow", scale=(0.85, 0.85, 1.25), smooth=True)
    for sx in (-1.0, 1.0):
        statue.add_limb((0.47, -0.18, 2.34), (0.47 + sx * 0.13, -0.18, 2.56), 0.022, 0.008, 6, "idol_inlay")

    # Bearded demon head, glowing eyes, mitered crown & tall curved horns
    statue.add_icosphere((0.0, -0.02, 1.92), 0.14, 2, "idol_basalt", scale=(0.92, 0.98, 1.12), smooth=True)
    statue.add_cone((0.0, -0.09, 1.78), 0.03, 0.10, 0.18, 8, "idol_basalt", smooth=True)  # sculpted beard
    for sx in (-1.0, 1.0):
        statue.add_icosphere((sx * 0.05, -0.14, 1.94), 0.024, 1, "idol_glow", smooth=True)
    # Tiered Mesopotamian crown
    statue.add_cone((0.0, -0.02, 2.10), 0.14, 0.11, 0.22, 10, "idol_inlay", smooth=True)
    statue.add_cone((0.0, -0.02, 2.26), 0.08, 0.02, 0.14, 10, "idol_inlay", smooth=True)
    for sx in (-1.0, 1.0):
        statue.add_limb((sx * 0.10, -0.02, 2.04), (sx * 0.24, -0.06, 2.18), 0.042, 0.028, 8, "idol_inlay")
        statue.add_limb((sx * 0.24, -0.06, 2.18), (sx * 0.19, -0.14, 2.38), 0.028, 0.008, 8, "idol_inlay")

    statue.xform = Matrix.Identity(4)


def build_diorama() -> dict[str, bpy.types.Object]:
    clear_scene()
    palette = create_palette()
    rng = random.Random(42)

    terrain = MeshCollector("f00_terrain", palette, uv_scale=0.45)
    wall = MeshCollector("f00_wall", palette, uv_scale=0.45)
    water = MeshCollector("f00_water", palette, uv_scale=0.35)
    foliage = MeshCollector("f00_foliage", palette, uv_scale=0.65)
    props = MeshCollector("f00_props", palette, uv_scale=0.60)
    shrine_base = MeshCollector("f00_shrine_base", palette, uv_scale=0.45)
    statue = MeshCollector("f00_statue", palette, uv_scale=0.55)

    # --- 1. Diorama plinth framing the 24x16 battlefield -----------------------
    terrain.add_box(-0.30, COLS + 0.30, -ROWS - 0.30, 0.30, Z_BASE_BOTTOM, -0.02, "plinth", bevel=0.04)
    terrain.add_box(-0.38, COLS + 0.38, -ROWS - 0.38, 0.38, Z_BASE_BOTTOM, Z_BASE_BOTTOM + 0.22, "retaining_1", bevel=0.03)

    court_mats = ("court_0", "court_1", "court_2")
    temple_mats = ("temple_0", "temple_1")

    for row, line in enumerate(GRID):
        y0, y1 = tile_y(row)
        for col, sym in enumerate(line):
            is_spillway = col in WATERFALL_COLS
            if sym == ".":
                add_flagstone_tile(terrain, col, row, -0.02, Z_COURT, court_mats, rng)
                if row == 13:
                    terrain.add_box(col, col + 1, y1 - 0.12, y1, Z_COURT - 0.02, Z_COURT + 0.06, "temple_trim", bevel=0.015)

            elif sym == "W":
                add_flagstone_tile(terrain, col, row, -0.02, Z_COURT, court_mats, rng)
                wall_mats = ("wall_0", "wall_1", "wall_2")
                wall.add_box(col, col + 1, y0 + 0.05, y1 - 0.05, Z_COURT, Z_COURT + 0.22, "wall_1", bevel=0.02)
                for course_idx, (cz0, cz1) in enumerate(((Z_COURT + 0.20, 0.92), (0.92, 1.46))):
                    split = 0.45 if (col + course_idx) % 2 == 0 else 0.58
                    wall.add_box(col + 0.01, col + split - 0.01, y0 + 0.08, y1 - 0.08, cz0, cz1, rng.choice(wall_mats), bevel=0.02)
                    wall.add_box(col + split + 0.01, col + 0.99, y0 + 0.08, y1 - 0.08, cz0, cz1, rng.choice(wall_mats), bevel=0.02)
                if col % 2 == 0:
                    wall.add_box(col + 0.10, col + 0.90, y0 + 0.06, y1 - 0.06, 1.46, Z_WALL_TOP, "wall_2", bevel=0.022)
                else:
                    wall.add_box(col, col + 1, y0 + 0.06, y1 - 0.06, 1.44, 1.50, "wall_0", bevel=0.012)
                if col % 4 == 0:
                    wall.add_box(col - 0.08, col + 0.12, y0 - 0.02, y1 + 0.02, Z_COURT, 1.50, "wall_1", bevel=0.02)

            elif sym == "c":
                terrain.add_box(col, col + 1, y0, y1, Z_BASE_BOTTOM, Z_CANAL_BED, "canal_stone")
                terrain.add_box(col, col + 1, y0, y0 + 0.14, Z_CANAL_BED, Z_WATER - 0.12, "canal_stone")
                terrain.add_box(col, col + 1, y1 - 0.14, y1, Z_CANAL_BED, Z_WATER - 0.12, "canal_stone")

            elif sym == "a":
                terrain.add_box(col, col + 1, y0, y1, Z_BASE_BOTTOM, Z_CANAL_BED, "canal_stone")
                terrain.add_box(col, col + 1, y0, y0 + 0.18, Z_CANAL_BED, Z_COURT, "retaining_0", bevel=0.018)
                terrain.add_box(col, col + 1, y1 - 0.18, y1, Z_CANAL_BED, Z_TIER1_GARDEN, "retaining_0", bevel=0.018)
                terrain.add_box(col, col + 1, y0 + 0.12, y1 - 0.12, 0.08, 0.24, "stair_0", bevel=0.02)
                terrain.add_arch_spandrel(col + 0.02, col + 0.98, y0, y0 + 0.16, -0.22, 0.22, "retaining_2")
                terrain.add_arch_spandrel(col + 0.02, col + 0.98, y1 - 0.16, y1, -0.22, 0.22, "retaining_2")
                terrain.add_box(col + 0.02, col + 0.14, y0, y1, 0.22, 0.44, "temple_trim", bevel=0.02)
                terrain.add_box(col + 0.86, col + 0.98, y0, y1, 0.22, 0.44, "temple_trim", bevel=0.02)

            elif sym == "g":
                z_g = {11: Z_TIER1_GARDEN, 8: Z_TIER2_GARDEN, 5: Z_TIER3_GARDEN}[row]
                if is_spillway:
                    # Stone-lined water rill across the garden terrace feeding the next waterfall drop
                    terrain.add_box(col, col + 0.18, y0, y1, 0.0, z_g + 0.05, "temple_trim", bevel=0.016)
                    terrain.add_box(col + 0.82, col + 1.0, y0, y1, 0.0, z_g + 0.05, "temple_trim", bevel=0.016)
                    terrain.add_box(col + 0.16, col + 0.84, y0, y1, 0.0, z_g - 0.12, "canal_stone")
                    water.add_grid_plane(col + 0.16, col + 0.84, y0 + 0.04, y1, z_g - 0.01, 4, 4, "water", ripple_amp=0.008)
                    if row == 11:
                        # Final cascade dropping from Tier 1 garden lip into the canal at row 12
                        water.add_waterfall_drop(col + 0.18, col + 0.82, y0 + 0.06, y0 - 0.30, z_g - 0.01, Z_WATER - 0.02, "waterfall")
                        water.add_icosphere((col + 0.5, y0 - 0.34, Z_WATER + 0.02), 0.22, 2, "waterfall", scale=(1.5, 0.8, 0.25), smooth=True)
                    continue

                terrain.add_box(col, col + 1, y0, y1, 0.0, z_g - 0.06, "retaining_1")
                terrain.add_box(col, col + 1, y0, y0 + 0.12, z_g - 0.08, z_g + 0.03, "temple_trim", bevel=0.018)
                terrain.add_box(col + 0.04, col + 0.96, y0 + 0.10, y1 - 0.04, z_g - 0.06, z_g - 0.01, "soil")
                terrain.add_box(col + 0.08, col + 0.92, y0 + 0.14, y1 - 0.08, z_g - 0.02, z_g + 0.02, "turf", bevel=0.016)

                is_path = (
                    (row == 11 and col in (11, 15, 16, 17))
                    or (row == 8 and col in (5, 6, 7, 15, 16, 17))
                    or (row == 5 and col in (5, 6, 7, 14, 15, 16))
                )
                if is_path:
                    terrain.add_box(col + 0.14, col + 0.86, y0 + 0.08, y1 - 0.08, z_g - 0.01, z_g + 0.04, "stair_0", bevel=0.016)
                else:
                    if (col + row * 3) % 3 == 0:
                        add_cypress(foliage, col + rng.uniform(0.28, 0.72), y0 + rng.uniform(0.42, 0.74), z_g, rng.uniform(1.05, 1.50), rng)
                    if (col + row) % 2 == 0 or rng.random() < 0.70:
                        add_fern_clump(foliage, col + rng.uniform(0.25, 0.75), y0 + rng.uniform(0.25, 0.72), z_g, rng.uniform(0.90, 1.25), rng)
                    if rng.random() < 0.82:
                        drop = 0.45 if row == 11 else 0.65
                        add_hanging_vines(foliage, col + rng.uniform(0.22, 0.78), y0, z_g, drop, rng)

            elif sym == "t":
                if row == 10:
                    add_stair_tile(terrain, col, row, Z_TIER1_GARDEN, Z_TIER2_WALK,
                                   has_left_cheek=(line[col - 1] == "x"), has_right_cheek=(line[col + 1] == "x"))
                elif row == 9:
                    if is_spillway:
                        terrain.add_box(col, col + 0.18, y0, y1, 0.0, Z_TIER2_WALK + 0.05, "temple_trim", bevel=0.016)
                        terrain.add_box(col + 0.82, col + 1.0, y0, y1, 0.0, Z_TIER2_WALK + 0.05, "temple_trim", bevel=0.016)
                        terrain.add_box(col + 0.16, col + 0.84, y0, y1, 0.0, Z_TIER2_WALK - 0.14, "canal_stone")
                        water.add_grid_plane(col + 0.18, col + 0.82, y0, y1, Z_TIER2_WALK - 0.02, 4, 4, "water", ripple_amp=0.008)
                    else:
                        add_flagstone_tile(terrain, col, row, 0.0, Z_TIER2_WALK, ("stair_0", "stair_1", "court_1"), rng)
                elif row == 7:
                    add_stair_tile(terrain, col, row, Z_TIER2_GARDEN, Z_TIER3_WALK,
                                   has_left_cheek=(line[col - 1] == "x"), has_right_cheek=(line[col + 1] == "x"))
                elif row == 6:
                    if is_spillway:
                        terrain.add_box(col, col + 0.18, y0, y1, 0.0, Z_TIER3_WALK + 0.05, "temple_trim", bevel=0.016)
                        terrain.add_box(col + 0.82, col + 1.0, y0, y1, 0.0, Z_TIER3_WALK + 0.05, "temple_trim", bevel=0.016)
                        terrain.add_box(col + 0.16, col + 0.84, y0, y1, 0.0, Z_TIER3_WALK - 0.14, "canal_stone")
                        water.add_grid_plane(col + 0.18, col + 0.82, y0, y1, Z_TIER3_WALK - 0.02, 4, 4, "water", ripple_amp=0.008)
                    else:
                        add_flagstone_tile(terrain, col, row, 0.0, Z_TIER3_WALK, ("stair_0", "stair_1", "court_1"), rng)
                elif row == 4:
                    add_stair_tile(terrain, col, row, Z_TIER3_GARDEN, Z_TEMPLE_FLOOR,
                                   has_left_cheek=(line[col - 1] == "x"), has_right_cheek=(line[col + 1] == "x"))

            elif sym == "x":
                if row == 10:
                    add_retaining_wall_tile(
                        terrain, col, row, Z_TIER1_GARDEN, Z_WALL1_TOP, rng,
                        is_spillway=is_spillway, props=props, has_lantern=(col % 3 == 2),
                    )
                    if is_spillway:
                        water.add_grid_plane(col + 0.18, col + 0.82, y0 + 0.04, y1 + 0.04, Z_TIER2_WALK - 0.02, 4, 4, "water", ripple_amp=0.008)
                        water.add_waterfall_drop(col + 0.18, col + 0.82, y0 + 0.06, y0 - 0.16, Z_TIER2_WALK - 0.02, Z_TIER1_GARDEN - 0.02, "waterfall")
                        water.add_icosphere((col + 0.5, y0 - 0.18, Z_TIER1_GARDEN), 0.19, 2, "waterfall", scale=(1.4, 0.8, 0.25), smooth=True)
                    elif col % 3 == 1:
                        add_hanging_vines(foliage, col + 0.5, y0, Z_WALL1_TOP - 0.14, 0.68, rng)
                elif row == 7:
                    add_retaining_wall_tile(
                        terrain, col, row, Z_TIER2_GARDEN, Z_WALL2_TOP, rng,
                        is_spillway=is_spillway, props=props, has_lantern=(col % 3 == 0),
                    )
                    if is_spillway:
                        water.add_grid_plane(col + 0.18, col + 0.82, y0 + 0.04, y1 + 0.04, Z_TIER3_WALK - 0.02, 4, 4, "water", ripple_amp=0.008)
                        water.add_waterfall_drop(col + 0.18, col + 0.82, y0 + 0.06, y0 - 0.16, Z_TIER3_WALK - 0.02, Z_TIER2_GARDEN - 0.02, "waterfall")
                        water.add_icosphere((col + 0.5, y0 - 0.18, Z_TIER2_GARDEN), 0.19, 2, "waterfall", scale=(1.4, 0.8, 0.25), smooth=True)
                    elif col % 3 == 2:
                        add_hanging_vines(foliage, col + 0.5, y0, Z_WALL2_TOP - 0.14, 0.76, rng)
                elif row == 4:
                    add_retaining_wall_tile(
                        terrain, col, row, Z_TIER3_GARDEN, Z_WALL3_TOP, rng,
                        is_spillway=is_spillway, props=props, has_lantern=(col % 3 == 1),
                    )
                    if is_spillway:
                        # Uppermost cascade pouring from the temple terrace edge down onto Tier 3 garden
                        water.add_grid_plane(col + 0.18, col + 0.82, y0 + 0.04, y1 + 0.04, Z_TEMPLE_FLOOR - 0.03, 4, 4, "water", ripple_amp=0.008)
                        water.add_waterfall_drop(col + 0.18, col + 0.82, y0 + 0.06, y0 - 0.16, Z_TEMPLE_FLOOR - 0.03, Z_TIER3_GARDEN - 0.02, "waterfall")
                        water.add_icosphere((col + 0.5, y0 - 0.18, Z_TIER3_GARDEN), 0.19, 2, "waterfall", scale=(1.4, 0.8, 0.25), smooth=True)
                    elif col % 3 == 0:
                        add_hanging_vines(foliage, col + 0.5, y0, Z_WALL3_TOP - 0.14, 0.78, rng)
                elif row == 0:
                    add_temple_backdrop_tile(terrain, col, row, Z_TEMPLE_FLOOR, Z_TEMPLE_BACK_TOP, props)

            elif sym in ("T", "*", "S"):
                if is_spillway and row == 3:
                    terrain.add_box(col, col + 0.18, y0, y1, 0.0, Z_TEMPLE_FLOOR + 0.04, "temple_trim", bevel=0.016)
                    terrain.add_box(col + 0.82, col + 1.0, y0, y1, 0.0, Z_TEMPLE_FLOOR + 0.04, "temple_trim", bevel=0.016)
                    terrain.add_box(col + 0.16, col + 0.84, y0, y1, 0.0, Z_TEMPLE_FLOOR - 0.14, "canal_stone")
                    water.add_grid_plane(col + 0.16, col + 0.84, y0, y1, Z_TEMPLE_FLOOR - 0.03, 4, 4, "water", ripple_amp=0.008)
                else:
                    add_flagstone_tile(terrain, col, row, 0.0, Z_TEMPLE_FLOOR, temple_mats, rng)

                if sym == "*":
                    # Glowing gold seize seal cleanly in front of the demon plinth
                    cx, cy = col + 0.5, 0.5 * (y0 + y1) - 0.06
                    terrain.add_box(cx - 0.38, cx + 0.38, cy - 0.38, cy + 0.38, Z_TEMPLE_FLOOR, Z_TEMPLE_FLOOR + 0.035, "temple_trim", bevel=0.015)
                    terrain.add_box(cx - 0.28, cx + 0.28, cy - 0.28, cy + 0.28, Z_TEMPLE_FLOOR + 0.02, Z_TEMPLE_FLOOR + 0.05, "seize_gold", bevel=0.01)
                    terrain.add_cone((cx, cy, Z_TEMPLE_FLOOR + 0.055), 0.15, 0.12, 0.025, 8, "idol_basalt", smooth=False)

    # --- 3. Canal Water Sheet ------------------------------------------------
    water_y0, water_y1 = tile_y(12)
    water.add_grid_plane(0.0, float(COLS), water_y0 + 0.06, water_y1 - 0.06, Z_WATER, 48, 4, "water", ripple_amp=0.010)

    # --- 4. Warm Torch Braziers ----------------------------------------------
    brazier_spots = [
        (4.5, -15.5, Z_COURT, 0.95),
        (19.5, -15.5, Z_COURT, 0.95),
        (10.6, -13.25, Z_COURT, 0.85),
        (12.4, -13.25, Z_COURT, 0.85),
        (14.65, -11.35, Z_TIER1_GARDEN, 0.85),
        (18.35, -11.35, Z_TIER1_GARDEN, 0.85),
        (4.65, -8.35, Z_TIER2_GARDEN, 0.85),
        (8.35, -8.35, Z_TIER2_GARDEN, 0.85),
        (13.65, -5.35, Z_TIER3_GARDEN, 0.90),
        (17.35, -5.35, Z_TIER3_GARDEN, 0.90),
        (7.5, -2.5, Z_TEMPLE_FLOOR, 1.05),
        (11.5, -2.5, Z_TEMPLE_FLOOR, 1.05),
        (6.5, -1.25, Z_TEMPLE_FLOOR, 1.0),
        (12.5, -1.25, Z_TEMPLE_FLOOR, 1.0),
    ]
    for bx, by, bz, bscale in brazier_spots:
        add_brazier(props, bx, by, bz, scale=bscale)

    # --- 5. Stepped Sanctuary Plinth & Winged-Bull Demon Statue at (9, 1) ----
    scx = STATUE_COL + 0.5
    scy = -STATUE_ROW - 0.5

    # Clean two-tier rectangular basalt plinth (unobstructed silhouette, fits tile (9,1))
    shrine_base.add_box(scx - 0.68, scx + 0.68, scy - 0.72, scy + 0.68, Z_TEMPLE_FLOOR, Z_TEMPLE_FLOOR + 0.24, "shrine_stone", bevel=0.025)
    shrine_base.add_box(scx - 0.54, scx + 0.54, scy - 0.58, scy + 0.54, Z_TEMPLE_FLOOR + 0.24, Z_TEMPLE_FLOOR + 0.44, "temple_trim", bevel=0.022)
    shrine_base.add_box(scx - 0.56, scx + 0.56, scy - 0.60, scy + 0.56, Z_TEMPLE_FLOOR + 0.42, Z_TEMPLE_FLOOR + 0.47, "idol_inlay", bevel=0.01)

    build_winged_bull_demon(statue, scx, scy, Z_TEMPLE_FLOOR + 0.47, yaw=-0.42)

    return {
        "terrain": terrain.build(),
        "wall": wall.build(),
        "water": water.build(),
        "foliage": foliage.build(),
        "props": props.build(),
        "shrine_base": shrine_base.build(),
        "statue": statue.build(),
    }


def setup_storm_lighting_for_render() -> None:
    """Chrono Cross twilight storm lighting with warm archway & sanctuary pools."""
    world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    bpy.context.scene.world = world
    if not world.use_nodes:
        world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.025, 0.055, 0.115, 1.0)
    bg.inputs["Strength"].default_value = 0.80

    bpy.ops.object.light_add(type="SUN", location=(6.0, -10.0, 18.0))
    moon = bpy.context.active_object
    moon.name = "Moon_Key"
    moon.data.energy = 1.95
    moon.data.color = (0.58, 0.76, 1.0)
    moon.data.angle = math.radians(10.0)
    moon.rotation_euler = (math.radians(46), math.radians(20), math.radians(-35))

    bpy.ops.object.light_add(type="SUN", location=(12.0, -24.0, 12.0))
    fill = bpy.context.active_object
    fill.name = "Storm_Fill"
    fill.data.energy = 0.60
    fill.data.color = (0.45, 0.54, 0.82)
    fill.rotation_euler = (math.radians(-42), 0.0, 0.0)

    warm_lights = [
        (4.5, -15.5, Z_COURT + 0.75, 38.0, (1.0, 0.52, 0.16)),
        (19.5, -15.5, Z_COURT + 0.75, 38.0, (1.0, 0.52, 0.16)),
        (11.5, -13.25, Z_COURT + 0.75, 42.0, (1.0, 0.54, 0.18)),
        (16.5, -11.35, Z_TIER1_GARDEN + 0.75, 38.0, (1.0, 0.52, 0.16)),
        (6.5, -8.35, Z_TIER2_GARDEN + 0.75, 38.0, (1.0, 0.52, 0.16)),
        (15.5, -5.35, Z_TIER3_GARDEN + 0.75, 42.0, (1.0, 0.52, 0.16)),
        (7.5, -2.5, Z_TEMPLE_FLOOR + 0.85, 52.0, (1.0, 0.54, 0.18)),
        (11.5, -2.5, Z_TEMPLE_FLOOR + 0.85, 52.0, (1.0, 0.54, 0.18)),
        # Sanctuary portal glow & statue rim
        (8.5, -1.0, Z_TEMPLE_FLOOR + 1.0, 48.0, (1.0, 0.55, 0.18)),
        (10.5, -1.0, Z_TEMPLE_FLOOR + 1.0, 48.0, (1.0, 0.55, 0.18)),
        (STATUE_COL + 0.5, -STATUE_ROW - 1.2, Z_TEMPLE_FLOOR + 2.4, 38.0, (1.0, 0.62, 0.25)),
        # Warm archway lantern washes along retaining walls
        (8.5, -11.1, Z_TIER1_GARDEN + 0.45, 22.0, (1.0, 0.50, 0.15)),
        (12.5, -8.1, Z_TIER2_GARDEN + 0.45, 22.0, (1.0, 0.50, 0.15)),
        (10.5, -5.1, Z_TIER3_GARDEN + 0.45, 22.0, (1.0, 0.50, 0.15)),
    ]
    for idx, (lx, ly, lz, energy, color) in enumerate(warm_lights):
        bpy.ops.object.light_add(type="POINT", location=(lx, ly, lz))
        pt = bpy.context.active_object
        pt.name = f"Warm_Pool_{idx}"
        pt.data.energy = energy
        pt.data.color = color
        pt.data.shadow_soft_size = 0.45


def render_camera(
    eye: Vector,
    target: Vector,
    lens: float,
    out_path: str,
    res_x: int = 1600,
    res_y: int = 900,
) -> None:
    bpy.ops.object.camera_add(location=eye)
    cam = bpy.context.active_object
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = (target - eye).to_track_quat("-Z", "Y")
    cam.data.lens = lens
    scene = bpy.context.scene
    scene.camera = cam
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.eevee.taa_render_samples = 64
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)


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
    objs = build_diorama()

    total_faces = sum(len(o.data.polygons) for o in objs.values())
    print(f"Built Ur-Nashet diorama ({ROWS}x{COLS}, {len(objs)} objects, {total_faces} faces).")

    if "--export-glb" in args:
        glb_path = args["--export-glb"]
        bpy.ops.export_scene.gltf(
            filepath=glb_path,
            export_format="GLB",
            use_selection=False,
            export_materials="EXPORT",
            export_apply=True,
        )
        print(f"Exported GLB -> {glb_path}")

    if "--render-overview" in args or "--render-shrine" in args:
        setup_storm_lighting_for_render()
        if "--render-overview" in args:
            render_camera(
                eye=Vector((12.0, -28.0, 19.5)),
                target=Vector((12.0, -7.8, 1.5)),
                lens=30.0,
                out_path=args["--render-overview"],
            )
        if "--render-shrine" in args:
            scx = STATUE_COL + 0.5
            scy = -STATUE_ROW - 0.5
            render_camera(
                eye=Vector((scx + 3.4, scy - 4.8, Z_TEMPLE_FLOOR + 2.3)),
                target=Vector((scx, scy, Z_TEMPLE_FLOOR + 1.85)),
                lens=40.0,
                out_path=args["--render-shrine"],
            )
    elif "--export-glb" not in args:
        print("Now: File > Export > glTF 2.0 (.glb/.gltf), save as game/assets/f00_blockout.glb")


if __name__ == "__main__":
    main()
