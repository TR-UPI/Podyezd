"""Procedural low-poly props for the Khrushchyovka stairwell.

Run headless from the project root:
    blender -b --factory-startup --python art/src/khrushchevka_props.py -- art/models

All coordinates below are written in Godot space (Y up, -Z forward) and converted
to Blender space only at the end, so the numbers match the .tscn placements.
Materials named mat_* are remapped to res://world/mat_*.tres in the .import files;
the khr_* materials stay embedded in the .glb.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

# Godot (x, y, z) -> Blender (x, -z, y)
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))

MATERIALS = {
    # External (remapped in Godot); colours are only previews.
    "mat_leather": ((0.32, 0.12, 0.09), 0.45, 0.0),
    "mat_leather_dark": ((0.12, 0.11, 0.11), 0.4, 0.0),
    "mat_cream": ((0.78, 0.74, 0.64), 0.55, 0.0),
    "mat_enamel": ((0.4, 0.45, 0.42), 0.8, 0.0),
    "mat_steel": ((0.3, 0.3, 0.3), 0.7, 0.3),
    # Embedded.
    "khr_brass": ((0.62, 0.48, 0.26), 0.45, 0.6),
    "khr_alu": ((0.55, 0.55, 0.52), 0.5, 0.6),
    "khr_wire": ((0.07, 0.055, 0.045), 0.6, 0.2),
    "khr_black": ((0.025, 0.025, 0.025), 0.7, 0.0),
    "khr_ivory": ((0.72, 0.68, 0.56), 0.5, 0.0),
    "khr_ceramic": ((0.8, 0.78, 0.72), 0.35, 0.0),
    "khr_bakelite": ((0.07, 0.05, 0.04), 0.4, 0.0),
    "khr_glass": ((0.62, 0.6, 0.52), 0.15, 0.0),
    "khr_tin": ((0.42, 0.41, 0.38), 0.55, 0.5),
    "khr_label": ((0.42, 0.1, 0.07), 0.7, 0.0),
    "khr_ash": ((0.1, 0.095, 0.09), 0.95, 0.0),
    "khr_paper": ((0.8, 0.77, 0.68), 0.9, 0.0),
    "khr_filter": ((0.7, 0.45, 0.2), 0.85, 0.0),
    "khr_soot": ((0.015, 0.014, 0.013), 1.0, 0.0),
    "khr_matchwood": ((0.62, 0.48, 0.3), 0.9, 0.0),
    "khr_clay": ((0.46, 0.22, 0.13), 0.9, 0.0),
    "khr_soil": ((0.11, 0.08, 0.06), 1.0, 0.0),
    "khr_dry": ((0.33, 0.27, 0.13), 0.9, 0.0),
    "khr_rag": ((0.2, 0.16, 0.13), 1.0, 0.0),
    "khr_rag_edge": ((0.3, 0.12, 0.1), 1.0, 0.0),
}


class Model:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def _paint(self, verts, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        index = self.mats.index(mat)
        for face in {f for v in verts for f in v.link_faces}:
            face.material_index = index

    def _place(self, verts, at, rot, scale):
        m = Matrix.Translation(Vector(at)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        m = m @ Matrix.Diagonal((*scale, 1.0))
        bmesh.ops.transform(self.bm, matrix=m, verts=verts)

    def box(self, at, size, mat, rot=(0, 0, 0)):
        verts = bmesh.ops.create_cube(self.bm, size=1.0)["verts"]
        self._place(verts, at, rot, size)
        self._paint(verts, mat)

    def cyl(self, at, radius, depth, mat, axis="y", segs=8, rot=None, radius2=None):
        verts = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segs,
            radius1=radius, radius2=radius if radius2 is None else radius2, depth=depth)["verts"]
        if rot is None:
            rot = {"x": (0, math.pi / 2, 0), "y": (-math.pi / 2, 0, 0), "z": (0, 0, 0)}[axis]
        self._place(verts, at, rot, (1, 1, 1))
        self._paint(verts, mat)

    def ball(self, at, radius, mat, segs=8, rings=5, squash=(1, 1, 1)):
        verts = bmesh.ops.create_uvsphere(self.bm, u_segments=segs, v_segments=rings, radius=radius)["verts"]
        self._place(verts, at, (0, 0, 0), squash)
        self._paint(verts, mat)

    def rod(self, a, b, thick, mat):
        """A square bar between two points in the XY plane, lying at a's z."""
        a, b = Vector(a), Vector(b)
        d = b - a
        self.box((a + b) / 2, (d.length, thick, thick), mat, rot=(0, 0, math.atan2(d.y, d.x)))

    def export(self, out_dir):
        bmesh.ops.transform(self.bm, matrix=TO_BLENDER, verts=self.bm.verts)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for face in mesh.polygons:
            face.use_smooth = False
        for mat in self.mats:
            mesh.materials.append(material(mat))
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        path = os.path.join(out_dir, "khr_%s.glb" % self.name)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                                  export_yup=True, export_apply=True, export_animations=False)
        bpy.data.objects.remove(obj)
        print("exported", path, len(mesh.polygons), "faces")


def material(name):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    colour, rough, metal = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return mat


# --- Door hardware --------------------------------------------------------------------
# Origin: centre of the door panel's front face (1.13 x 2.1 m), front normal +Z.

def door_fittings(m):
    hx, hy = 0.44, -0.06
    m.box((hx, hy, 0.005), (0.045, 0.2, 0.01), "khr_alu")                 # back plate
    m.box((hx, hy + 0.04, 0.025), (0.02, 0.02, 0.04), "khr_alu")          # neck
    m.box((hx - 0.05, hy + 0.04, 0.045), (0.12, 0.022, 0.022), "khr_alu")  # lever
    m.box((hx, hy - 0.06, 0.011), (0.006, 0.022, 0.003), "khr_black")     # keyhole
    m.cyl((hx, 0.14, 0.006), 0.017, 0.012, "khr_alu", axis="z", segs=8)   # rim lock
    m.box((hx, 0.14, 0.0125), (0.003, 0.014, 0.002), "khr_black")
    # Bell push on the wall beside the frame, with its wire running up.
    m.box((0.8, 0.35, -0.15), (0.06, 0.09, 0.05), "khr_ivory")
    m.cyl((0.8, 0.35, -0.122), 0.012, 0.01, "khr_black", axis="z", segs=8)
    m.box((0.8, 0.8, -0.168), (0.006, 0.82, 0.006), "khr_wire")


def door_padding(m):
    door_fittings(m)
    # Upholstery bead around the edge.
    for s in (-1, 1):
        m.cyl((s * 0.53, 0, 0.004), 0.018, 2.03, "mat_leather_dark", axis="y", segs=6)
        m.cyl((0, s * 1.015, 0.004), 0.018, 1.06, "mat_leather_dark", axis="x", segs=6)
    # Diamond quilting: brass tacks joined by stretched wire.
    cols = [-0.42, -0.21, 0.0, 0.21, 0.42]
    rows = [-0.9 + 0.15 * i for i in range(13)]
    tacks = [(c, r) for ci, c in enumerate(cols) for ri, r in enumerate(rows) if (ci + ri) % 2 == 0]
    for x, y in tacks:
        if abs(x - 0.44) < 0.08 and -0.3 < y < 0.25:
            continue  # keep the lock area clear
        m.cyl((x, y, 0.006), 0.011, 0.012, "khr_brass", axis="z", segs=6)
    for ci in range(len(cols) - 1):
        for ri in range(len(rows) - 1):
            if (ci + ri) % 2 == 0:
                a, b = (cols[ci], rows[ri]), (cols[ci + 1], rows[ri + 1])
            else:
                a, b = (cols[ci], rows[ri + 1]), (cols[ci + 1], rows[ri])
            m.rod((a[0], a[1], 0.003), (b[0], b[1], 0.003), 0.004, "khr_wire")


# --- Heating --------------------------------------------------------------------------
# Origin: floor level at the wall face, radiator stands out along +Z.

def radiator(m):
    for i in range(10):
        x = -0.45 + 0.1 * i
        m.box((x, 0.335, 0.115), (0.075, 0.43, 0.045), "mat_cream")
        m.box((x, 0.335, 0.055), (0.075, 0.43, 0.045), "mat_cream")
        m.cyl((x, 0.52, 0.085), 0.035, 0.088, "mat_cream", axis="x", segs=8)
        m.cyl((x, 0.15, 0.085), 0.035, 0.088, "mat_cream", axis="x", segs=8)
    for y in (0.52, 0.15):
        m.cyl((-0.515, y, 0.085), 0.028, 0.03, "mat_cream", axis="x", segs=8)
        m.cyl((1.0175, y, 0.085), 0.014, 0.965, "mat_cream", axis="x", segs=6)
    m.cyl((1.5, 1.5, 0.085), 0.016, 3.0, "mat_cream", axis="y", segs=6)  # one-pipe riser
    for y in (0.3, 2.6):
        m.box((1.5, y, 0.035), (0.05, 0.03, 0.07), "khr_wire")           # wall clamps


# --- Lighting -------------------------------------------------------------------------
# Origin: the ceiling attachment point, the lamp hangs along -Y.

def bulb_lamp(m):
    m.cyl((0, -0.0125, 0), 0.05, 0.025, "khr_ceramic", segs=10)
    m.box((0, -0.165, 0), (0.006, 0.28, 0.006), "khr_wire")
    m.cyl((0, -0.335, 0), 0.022, 0.06, "khr_bakelite", segs=8)
    m.cyl((0, -0.38, 0), 0.016, 0.03, "khr_tin", segs=8)
    m.ball((0, -0.418, 0), 0.032, "khr_glass", segs=8, rings=6, squash=(1, 1.15, 1))


# --- Floor distribution board ----------------------------------------------------------
# Origin: wall face at the bottom centre of the cabinet, front +Z.

def floor_panel(m):
    m.box((0, 0.425, 0.07), (0.6, 0.85, 0.14), "mat_enamel")
    m.box((0, 0.425, 0.146), (0.54, 0.79, 0.012), "mat_enamel")
    for i in range(4):
        m.box((0, 0.6 + i * 0.035, 0.153), (0.22, 0.012, 0.004), "khr_black")
    m.cyl((0.22, 0.43, 0.156), 0.013, 0.012, "khr_tin", axis="z", segs=6)
    m.box((0.22, 0.43, 0.163), (0.008, 0.008, 0.004), "khr_black")
    for i, x in enumerate((-0.17, -0.12, -0.07)):
        m.box((x, 1.335, 0.03 + 0.012 * i), (0.012, 0.97, 0.012), "khr_wire")


# --- Small life -----------------------------------------------------------------------

def ashtray(m):
    """A sprat tin full of butts. Origin: bottom centre."""
    m.cyl((0, 0.05, 0), 0.037, 0.1, "khr_tin", segs=10)
    m.cyl((0, 0.055, 0), 0.0375, 0.05, "khr_label", segs=10)
    m.cyl((0, 0.097, 0), 0.033, 0.004, "khr_ash", segs=10)
    rng = random.Random(7)
    for i in range(6):
        a = i * 1.05 + rng.uniform(-0.3, 0.3)
        r = rng.uniform(0.006, 0.022)
        tilt = (rng.uniform(-0.6, 0.6), 0, rng.uniform(-0.6, 0.6))
        base = (math.cos(a) * r, 0.105, math.sin(a) * r)
        m.cyl(base, 0.0045, 0.024, "khr_filter", rot=(-math.pi / 2 + tilt[0], 0, tilt[2]), segs=5)


def butts(m):
    """Butts, burnt matches and a crumpled paper on the floor. Origin: floor."""
    rng = random.Random(11)
    for _ in range(7):
        x, z, yaw = rng.uniform(-0.35, 0.35), rng.uniform(-0.25, 0.25), rng.uniform(0, math.pi)
        dx, dz = math.cos(yaw) * 0.011, -math.sin(yaw) * 0.011
        m.cyl((x - dx, 0.0045, z - dz), 0.0045, 0.022, "khr_filter", rot=(0, yaw + math.pi / 2, 0), segs=5)
        m.cyl((x + dx, 0.0045, z + dz), 0.0045, 0.02, "khr_paper", rot=(0, yaw + math.pi / 2, 0), segs=5)
    for _ in range(4):
        x, z, yaw = rng.uniform(-0.4, 0.4), rng.uniform(-0.3, 0.3), rng.uniform(0, math.pi)
        m.box((x, 0.0015, z), (0.042, 0.003, 0.003), "khr_matchwood", rot=(0, yaw, 0))
        m.box((x + math.cos(yaw) * 0.021, 0.002, z - math.sin(yaw) * 0.021), (0.007, 0.004, 0.004), "khr_soot", rot=(0, yaw, 0))
    m.ball((0.28, 0.022, -0.2), 0.035, "khr_paper", segs=6, rings=4, squash=(1.1, 0.65, 0.9))


def ceiling_soot(m):
    """Burnt matches stuck to the ceiling. Origin: ceiling surface.
    The scorch itself is a soft Decal in the scene, flat polygons read as debris."""
    rng = random.Random(3)
    for _ in range(7):
        x, z = rng.uniform(-0.15, 0.2), rng.uniform(-0.06, 0.15)
        tilt = (rng.uniform(-0.35, 0.35), 0, rng.uniform(-0.35, 0.35))
        m.box((x, -0.0045, z), (0.006, 0.007, 0.006), "khr_soot")
        m.box((x, -0.028, z), (0.0025, 0.045, 0.0025), "khr_matchwood", rot=tilt)


def roof_ladder(m):
    """Steel ladder to a padlocked roof hatch. Origin: wall face at the floor, front +Z."""
    for s in (-1, 1):
        m.box((s * 0.2, 1.41, 0.12), (0.04, 2.82, 0.04), "mat_steel")
        for y in (0.5, 2.3):
            m.box((s * 0.2, y, 0.06), (0.03, 0.03, 0.12), "mat_steel")
    for i in range(9):
        m.cyl((0, 0.3 + 0.3 * i, 0.12), 0.011, 0.4, "mat_steel", axis="x", segs=6)
    for z in (0.02, 0.73):
        m.box((0, 2.80, z), (0.74, 0.04, 0.04), "mat_steel")
    for s in (-1, 1):
        m.box((s * 0.35, 2.80, 0.375), (0.04, 0.04, 0.71), "mat_steel")
    m.box((0, 2.79, 0.375), (0.66, 0.02, 0.66), "mat_steel")
    m.box((0, 2.765, 0.7), (0.03, 0.03, 0.05), "mat_steel")              # hasp
    m.box((0, 2.715, 0.735), (0.05, 0.055, 0.022), "khr_tin")             # padlock
    m.box((0, 2.755, 0.735), (0.032, 0.03, 0.007), "khr_tin")


def doormat(m):
    m.box((0, 0.006, 0), (0.62, 0.012, 0.42), "khr_rag_edge")
    m.box((0, 0.0075, 0), (0.54, 0.012, 0.34), "khr_rag")


def flower_pot(m):
    """A dead plant in a clay pot. Origin: bottom centre."""
    m.cyl((0, 0.06, 0), 0.06, 0.12, "khr_clay", segs=8, radius2=0.08)
    m.cyl((0, 0.112, 0), 0.072, 0.006, "khr_soil", segs=8)
    for i, (tx, tz, h) in enumerate(((0.25, 0.1, 0.22), (-0.2, 0.15, 0.18), (0.05, -0.3, 0.25))):
        m.box((0.015 * (i - 1), 0.115 + h / 2, 0.01 * i), (0.006, h, 0.006), "khr_dry", rot=(tx, 0, tz))
    for x, y, z, r in ((0.04, 0.2, 0.02, 0.6), (-0.04, 0.17, 0.03, -0.8), (0.03, 0.115, -0.04, 0.2)):
        m.box((x, y, z), (0.05, 0.004, 0.025), "khr_dry", rot=(0.4, r, 0.5))


def chute_hopper(m):
    """Refuse-chute loading hatch. Origin: chute front face at the hatch centre, front +Z."""
    m.box((0, 0, 0.015), (0.6, 0.5, 0.03), "mat_enamel")
    m.box((0, -0.01, 0.075), (0.5, 0.42, 0.02), "mat_enamel", rot=(-0.2, 0, 0))
    for s in (-1, 1):
        m.box((s * 0.25, -0.01, 0.055), (0.02, 0.42, 0.08), "mat_enamel")
    m.box((0, 0.16, 0.13), (0.24, 0.025, 0.03), "khr_black")
    m.box((0, -0.235, 0.05), (0.52, 0.03, 0.07), "mat_steel")
    for dy in (-0.7, 0.9, 1.5):
        m.box((0, dy, -0.38), (0.74, 0.05, 0.8), "mat_steel")


BUILDERS = {
    "door_padding": door_padding,
    "door_fittings": door_fittings,
    "radiator": radiator,
    "bulb_lamp": bulb_lamp,
    "floor_panel": floor_panel,
    "ashtray": ashtray,
    "butts": butts,
    "ceiling_soot": ceiling_soot,
    "roof_ladder": roof_ladder,
    "doormat": doormat,
    "flower_pot": flower_pot,
    "chute_hopper": chute_hopper,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = os.path.abspath(argv[0] if argv else "art/models")
    only = set(argv[1:])
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    for name, build in BUILDERS.items():
        if only and name not in only:
            continue
        model = Model(name)
        build(model)
        model.export(out_dir)


main()
