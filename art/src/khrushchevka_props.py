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
    "mat_snow": ((0.62, 0.66, 0.74), 0.95, 0.0),
    "mat_car_beige": ((0.62, 0.56, 0.42), 0.75, 0.1),
    "mat_car_green": ((0.22, 0.38, 0.33), 0.75, 0.1),
    "mat_car_red": ((0.46, 0.13, 0.08), 0.75, 0.1),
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
    # Yard.
    "khr_ice": ((0.55, 0.62, 0.7), 0.1, 0.0),
    "khr_paint_blue": ((0.12, 0.25, 0.32), 0.6, 0.1),
    "khr_paint_green": ((0.12, 0.26, 0.2), 0.6, 0.1),
    "khr_rust": ((0.26, 0.12, 0.06), 0.9, 0.2),
    "khr_tyre_white": ((0.6, 0.6, 0.56), 0.8, 0.0),
    "khr_tyre_blue": ((0.15, 0.3, 0.5), 0.8, 0.0),
    "khr_tyre_red": ((0.45, 0.1, 0.07), 0.8, 0.0),
    "khr_rubber": ((0.04, 0.04, 0.04), 0.9, 0.0),
    "khr_carpet": ((0.22, 0.035, 0.035), 1.0, 0.0),
    "khr_carpet_dark": ((0.1, 0.04, 0.05), 1.0, 0.0),
    "khr_linen": ((0.42, 0.42, 0.41), 0.95, 0.0),
    "khr_bag": ((0.03, 0.03, 0.035), 0.35, 0.0),
    "khr_cardboard": ((0.36, 0.27, 0.16), 1.0, 0.0),
    "khr_cream_rug": ((0.38, 0.31, 0.2), 1.0, 0.0),
    "khr_wood": ((0.3, 0.22, 0.13), 0.9, 0.0),
    "khr_car_glass": ((0.07, 0.085, 0.095), 0.12, 0.3, 0.5),
    "khr_rim": ((0.2, 0.2, 0.2), 0.6, 0.5),
    "khr_seat": ((0.12, 0.07, 0.05), 0.7, 0.0),
    "khr_trim": ((0.07, 0.06, 0.055), 0.8, 0.0),
    "khr_lamp": ((0.7, 0.7, 0.62), 0.1, 0.3),
    "khr_taillight": ((0.4, 0.03, 0.02), 0.2, 0.0),
    "khr_amber": ((0.6, 0.3, 0.05), 0.2, 0.0),
    "khr_plate": ((0.72, 0.72, 0.68), 0.6, 0.0),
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

    def rod3(self, a, b, thick, mat, segs=6):
        """A round bar between two arbitrary points."""
        a, b = Vector(a), Vector(b)
        d = b - a
        verts = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segs,
            radius1=thick / 2, radius2=thick / 2, depth=d.length)["verts"]
        rot = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        bmesh.ops.transform(self.bm, matrix=Matrix.Translation((a + b) / 2) @ rot, verts=verts)
        self._paint(verts, mat)

    def hull(self, points, mat, open_bottom=False):
        """Convex hull of the given points; open_bottom drops the downward-facing faces."""
        verts = [self.bm.verts.new(Vector(p)) for p in points]
        res = bmesh.ops.convex_hull(self.bm, input=verts)
        waste = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
        bmesh.ops.delete(self.bm, geom=waste, context="VERTS")
        faces = [g for g in res["geom"] if isinstance(g, bmesh.types.BMFace) and g.is_valid]
        self._paint([g for g in res["geom"] if isinstance(g, bmesh.types.BMVert) and g.is_valid], mat)
        if open_bottom:
            centre = sum((f.calc_center_median() for f in faces), Vector()) / len(faces)
            for f in faces:
                f.normal_update()
                if (f.calc_center_median() - centre).dot(f.normal) < 0:
                    f.normal_flip()
            bmesh.ops.delete(self.bm, geom=[f for f in faces if f.normal.y < -0.9], context="FACES_ONLY")

    def solid(self, build, mat, cutters=(), bevel=0.0, segs=2):
        """Builds geometry in a scratch model, cuts cylinders out of it and rounds its edges.

        cutters: (centre, radius, length, axis) cylinders or ("box", centre, size) boxes,
        subtracted with an exact boolean.
        """
        scratch = Model("_solid")
        build(scratch)
        mesh = bpy.data.meshes.new("_solid")
        scratch.bm.to_mesh(mesh)
        scratch.bm.free()
        obj = bpy.data.objects.new("_solid", mesh)
        bpy.context.scene.collection.objects.link(obj)
        temp = [obj]
        for cutter in cutters:
            cut = Model("_cut")
            if cutter[0] == "box":
                cut.box(cutter[1], cutter[2], mat)
            else:
                centre, radius, length, axis = cutter
                cut.cyl(centre, radius, length, mat, axis=axis, segs=20)
            cut_mesh = bpy.data.meshes.new("_cut")
            cut.bm.to_mesh(cut_mesh)
            cut.bm.free()
            cut_obj = bpy.data.objects.new("_cut", cut_mesh)
            bpy.context.scene.collection.objects.link(cut_obj)
            cut_obj.hide_render = True
            temp.append(cut_obj)
            mod = obj.modifiers.new("cut", "BOOLEAN")
            mod.operation, mod.object, mod.solver = "DIFFERENCE", cut_obj, "EXACT"
        if bevel:
            mod = obj.modifiers.new("round", "BEVEL")
            mod.width, mod.segments = bevel, segs
            mod.limit_method, mod.angle_limit = "ANGLE", math.radians(35)
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        result = bpy.data.meshes.new_from_object(evaluated)
        first = len(self.bm.verts)
        self.bm.from_mesh(result)
        self.bm.verts.ensure_lookup_table()
        assert len(self.bm.verts) > first, "from_mesh did not append"
        self._paint(self.bm.verts[first:], mat)
        for o in temp:
            data = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(data)
        bpy.data.meshes.remove(result)

    def _grime(self):
        """Vertex colours: dirt rising from the ground, a little blotchy."""
        layer = self.bm.loops.layers.float_color.new("Col")
        for face in self.bm.faces:
            for loop in face.loops:
                p = loop.vert.co
                d = max(0.0, min(1.0, (0.85 - p.y) / 0.6)) ** 1.2
                n = (math.sin(p.x * 13.1 + p.z * 7.7) * math.sin(p.z * 5.3 - p.y * 11.0) + 1) * 0.5
                d = min(1.0, d * (0.75 + 0.5 * n))
                loop[layer] = (1 - 0.72 * d, 1 - 0.77 * d, 1 - 0.83 * d, 1.0)

    def surface(self, points, quads, mat):
        """Raw quads (index tuples into points), wound counter-clockwise seen from above."""
        verts = [self.bm.verts.new(p) for p in points]
        self.bm.verts.index_update()
        for q in quads:
            self.bm.faces.new([verts[i] for i in q])
        self._paint(verts, mat)
        self.keep_winding = True

    def export(self, out_dir):
        if getattr(self, "grime", False):
            self._grime()
        bmesh.ops.transform(self.bm, matrix=TO_BLENDER, verts=self.bm.verts)
        if not getattr(self, "keep_winding", False):
            bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for face in mesh.polygons:
            face.use_smooth = False
        for mat in self.mats:
            mesh.materials.append(material(mat))
        colours = {}
        if "Col" in mesh.color_attributes:
            mesh.color_attributes.active_color = mesh.color_attributes["Col"]
            mesh.color_attributes.active_color_index = 0
            mesh.color_attributes.render_color_index = 0
            colours = {"export_vertex_color": "ACTIVE"}
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        path = os.path.join(out_dir, "khr_%s.glb" % self.name)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                                  export_yup=True, export_apply=True, export_animations=False, **colours)
        bpy.data.objects.remove(obj)
        print("exported", path, len(mesh.polygons), "faces")


def material(name):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    colour, rough, metal, *alpha = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if alpha:
        bsdf.inputs["Alpha"].default_value = alpha[0]
        for attr, value in (("surface_render_method", "BLENDED"), ("blend_method", "BLEND")):
            if hasattr(mat, attr):
                try:
                    setattr(mat, attr, value)
                except (TypeError, ValueError):
                    pass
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


# --- Yard -----------------------------------------------------------------------------
# Snow caps and icicles are modelled in yard space (place the node at the yard origin);
# the other yard props have their origin on the ground at their centre.

TOPS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "yard_tops.json")


def _snow_cap(m, name, depth, rng):
    """Lays a soft snow blanket over a sampled top surface (see sample_yard_tops.gd)."""
    import json
    with open(TOPS, encoding="utf-8") as f:
        top = json.load(f)[name]
    rows, step = top["rows"], top["step"]
    nz, nx = len(rows), len(rows[0])

    def kept(ix, iz):
        return 0 <= ix < nx and 0 <= iz < nz and rows[iz][ix] is not None

    # Distance (in cells) to the nearest bare cell: the blanket thins towards its edges.
    dist = [[0 if not kept(ix, iz) else 99 for ix in range(nx)] for iz in range(nz)]
    for _ in range(4):
        for iz in range(nz):
            for ix in range(nx):
                if dist[iz][ix]:
                    near = [dist[iz + dz][ix + dx] if kept(ix + dx, iz + dz) else 0
                            for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                    dist[iz][ix] = min(dist[iz][ix], min(near) + 1)
    points, index = [], {}
    for iz in range(nz):
        for ix in range(nx):
            if kept(ix, iz):
                d = dist[iz][ix]
                lift = 0.012 + min(depth, depth * (d - 1) / 3) * rng.uniform(0.8, 1.1) if d > 1 else 0.012
                index[(ix, iz)] = len(points)
                points.append((top["x0"] + ix * step, rows[iz][ix] + lift, top["z0"] + iz * step))
    quads = []
    for iz in range(nz - 1):
        for ix in range(nx - 1):
            corner = [(ix, iz), (ix, iz + 1), (ix + 1, iz + 1), (ix + 1, iz)]
            if all(c in index for c in corner):
                ys = [rows[c[1]][c[0]] for c in corner]
                if max(ys) - min(ys) < 0.12:
                    quads.append(tuple(index[c] for c in corner))
    m.surface(points, quads, "mat_snow")


def _loaf(m, half_w, y, z0, z1, depth, inset=0.12):
    """A rounded heap of snow on a flat panel (roof, bonnet, boot)."""
    def build(t):
        pts = []
        for dy, di in ((0, 0), (0.7, 0.35), (1, 1)):
            w, a, b = half_w - inset * di, z0 + inset * di, z1 - inset * di
            pts += [(sx * w, y + depth * dy, z) for sx in (-1, 1) for z in (a, b)]
        t.hull(pts, "mat_snow")
    m.solid(build, "mat_snow", bevel=min(0.04, depth * 0.4), segs=2)


def _cabin_ring(y, grow=0.0):
    """Glasshouse cross-section at height y: tapers from the belt (0.86) to the roof (1.39)."""
    t = (y - 0.86) / 0.53
    hx = 0.76 - 0.12 * t + grow
    zf = 0.92 - 0.68 * t + grow
    zr = -1.18 + 0.3 * t - grow
    return [(sx * hx, y, z) for sx in (-1, 1) for z in (zf, zr)]


def _car(m, paint, snow, drift):
    """Late-Soviet four-door saloon in the spirit of the small Fiat-derived sedans.

    4.12 x 1.61 m, front towards +Z, origin on the ground. Paint is an external
    material (weathered texture, triplanar); grime comes from vertex colours.
    """
    m.grime = True
    W, WT = 0.805, 0.78

    def lower(t):
        pts = []
        for sx in (-1, 1):
            pts += [(sx * W, 0.25, 1.93), (sx * W, 0.25, -1.93), (sx * W, 0.31, 2.05), (sx * W, 0.34, -2.05),
                    (sx * W, 0.64, 2.07), (sx * W, 0.66, -2.07), (sx * WT, 0.8, 2.03), (sx * WT, 0.85, -2.04),
                    (sx * WT, 0.87, 0.95), (sx * WT, 0.87, -1.2)]
        t.hull(pts, paint)
    # Wheel arches only at the sides; the cabin is hollowed out down to a low floor.
    cuts = [((sx * 0.8, 0.3, z), 0.37, 0.42, "x") for z in (1.21, -1.21) for sx in (-1, 1)]
    cuts.append(("box", (0, 0.86, -0.15), (1.46, 0.9, 1.9)))
    m.solid(lower, paint, cutters=cuts, bevel=0.03, segs=2)
    for z in (1.21, -1.21):
        for sx in (-1, 1):
            m.box((sx * 0.6, 0.5, z), (0.04, 0.36, 0.76), "khr_black")
            m.box((sx * 0.7, 0.69, z), (0.2, 0.04, 0.76), "khr_black")
    # Glasshouse: translucent dusty glass, roof and pillars in paint, the cabin inside.
    m.hull(_cabin_ring(0.86) + _cabin_ring(1.375), "khr_car_glass", open_bottom=True)
    m.solid(lambda t: t.hull(_cabin_ring(1.365, 0.016) + _cabin_ring(1.425, -0.01), paint), paint, bevel=0.03)
    for sx in (-1, 1):
        for a, b, thick in (((0.765, 0.87, 0.9), (0.648, 1.38, 0.255), 0.065),
                            ((0.775, 0.87, -0.25), (0.655, 1.38, -0.3), 0.07),
                            ((0.765, 0.87, -1.16), (0.648, 1.38, -0.87), 0.1)):
            m.rod3((sx * a[0], a[1], a[2]), (sx * b[0], b[1], b[2]), thick, paint)
        m.rod3((sx * 0.77, 0.875, 0.92), (sx * 0.77, 0.875, -1.18), 0.022, "khr_alu", segs=4)
        # Side: moulding, door shuts, handles, mirror, rust bubbling along the sill.
        m.box((sx * 0.81, 0.66, 0), (0.012, 0.022, 3.9), "khr_alu")
        for z in (0.9, -0.25, -1.17):
            m.box((sx * 0.807, 0.57, z), (0.006, 0.6, 0.01), "khr_black")
        for z in (0.62, -0.47):
            m.box((sx * 0.815, 0.78, z), (0.014, 0.022, 0.11), "khr_alu")
        m.rod3((sx * 0.8, 0.88, 0.8), (sx * 0.86, 0.95, 0.78), 0.018, "khr_alu", segs=4)
        m.ball((sx * 0.87, 0.97, 0.78), 0.045, "khr_alu", segs=6, rings=4, squash=(0.5, 1, 1))
        for z, l in ((0.45, 0.5), (-0.7, 0.35), (0.0, 0.18)):
            m.box((sx * 0.806, 0.31, z), (0.01, 0.08, l), "khr_rust")
    # Front: chrome grille between four round lamps, indicators under the bumper.
    m.box((0, 0.665, 2.07), (1.1, 0.16, 0.02), "khr_black")
    for y in (0.62, 0.665, 0.71):
        m.box((0, y, 2.082), (0.62, 0.012, 0.012), "khr_alu")
    for y in (0.585, 0.745):
        m.box((0, y, 2.08), (1.14, 0.016, 0.02), "khr_alu")
    for sx in (-1, 1):
        for x in (0.43, 0.62):
            m.cyl((sx * x, 0.665, 2.078), 0.08, 0.025, "khr_alu", axis="z", segs=10)
            m.cyl((sx * x, 0.665, 2.088), 0.066, 0.012, "khr_lamp", axis="z", segs=10)
        m.box((sx * 0.55, 0.35, 2.06), (0.13, 0.05, 0.03), "khr_amber")
        # Rear lamps with chrome bezels.
        m.box((sx * 0.58, 0.66, -2.073), (0.3, 0.14, 0.02), "khr_alu")
        m.box((sx * 0.62, 0.66, -2.083), (0.2, 0.12, 0.012), "khr_taillight")
        m.box((sx * 0.46, 0.66, -2.083), (0.06, 0.12, 0.012), "khr_amber")
        # Mud flaps behind the rear wheels.
        m.box((sx * 0.66, 0.24, -1.62), (0.2, 0.26, 0.012), "khr_rubber")
    # Thin chrome bumpers wrapping round the corners, rubber over-riders.
    for zs in (1, -1):
        m.solid(lambda t, zs=zs: t.box((0, 0.43, zs * 2.12), (1.5, 0.085, 0.06), "khr_alu"), "khr_alu", bevel=0.02)
        for sx in (-1, 1):
            m.rod3((sx * 0.74, 0.43, zs * 2.12), (sx * 0.83, 0.43, zs * 1.9), 0.07, "khr_alu")
            m.box((sx * 0.33, 0.43, zs * 2.15), (0.06, 0.14, 0.06), "khr_rubber")
    m.box((0, 0.32, 2.155), (0.52, 0.11, 0.01), "khr_plate")
    m.box((0, 0.6, -2.08), (0.52, 0.11, 0.01), "khr_plate")
    m.cyl((-0.45, 0.22, -2.06), 0.025, 0.14, "khr_black", axis="z", segs=6)
    # Wheels: rounded tyres, dull steel rims, small chrome caps.
    for z in (1.21, -1.21):
        for sx in (-1, 1):
            m.solid(lambda t, sx=sx, z=z: t.cyl((sx * 0.67, 0.3, z), 0.3, 0.18, "khr_rubber", axis="x", segs=14),
                    "khr_rubber", bevel=0.05, segs=2)
            m.cyl((sx * 0.755, 0.3, z), 0.19, 0.02, "khr_rim", axis="x", segs=12)
            m.cyl((sx * 0.765, 0.3, z), 0.08, 0.02, "khr_alu", axis="x", segs=8)
    # Cabin interior: floor, door cards, seats on runners, dash with binnacle, raked wheel.
    m.box((0, 0.42, -0.15), (1.44, 0.03, 1.88), "khr_rubber")
    for sx in (-1, 1):
        m.box((sx * 0.715, 0.62, -0.15), (0.02, 0.4, 1.8), "khr_trim")
        m.box((sx * 0.7, 0.76, 0.2), (0.05, 0.04, 0.35), "khr_seat")
        x = sx * 0.3
        m.box((x, 0.49, 0.06), (0.36, 0.1, 0.4), "khr_black")
        m.solid(lambda t, x=x: t.box((x, 0.6, 0.06), (0.48, 0.13, 0.5), "khr_seat", rot=(0.08, 0, 0)),
                "khr_seat", bevel=0.03)
        m.solid(lambda t, x=x: t.box((x, 0.93, -0.22), (0.48, 0.6, 0.11), "khr_seat", rot=(-0.18, 0, 0)),
                "khr_seat", bevel=0.03)
        m.box((x, 1.27, -0.29), (0.26, 0.15, 0.08), "khr_seat", rot=(-0.18, 0, 0))
    m.solid(lambda t: t.box((0, 0.62, -0.72), (1.2, 0.14, 0.5), "khr_seat"), "khr_seat", bevel=0.03)
    m.solid(lambda t: t.box((0, 0.9, -0.94), (1.2, 0.5, 0.1), "khr_seat", rot=(-0.15, 0, 0)), "khr_seat", bevel=0.03)
    m.box((0, 0.885, -1.08), (1.36, 0.02, 0.16), "khr_trim")
    m.box((0, 0.82, 0.68), (1.42, 0.2, 0.26), "khr_trim")
    m.box((0, 0.73, 0.6), (1.38, 0.04, 0.1), "khr_black")
    m.box((-0.3, 0.94, 0.6), (0.36, 0.09, 0.12), "khr_black")
    for gx in (-0.38, -0.22):
        m.cyl((gx, 0.94, 0.535), 0.045, 0.01, "khr_alu", axis="z", segs=8)
    m.box((0.32, 0.79, 0.545), (0.32, 0.1, 0.01), "khr_black")
    # Steering column and a wheel raked back towards the driver.
    m.rod3((-0.3, 0.78, 0.7), (-0.3, 0.98, 0.45), 0.04, "khr_black")
    centre, r, rake = Vector((-0.3, 1.0, 0.43)), 0.17, math.radians(28)
    up = Vector((0, math.cos(rake), math.sin(rake)))
    ring = [centre + r * (math.cos(a) * Vector((1, 0, 0)) + math.sin(a) * up)
            for a in (2 * math.pi * i / 12 for i in range(13))]
    for a, b in zip(ring, ring[1:]):
        m.rod3(a, b, 0.025, "khr_black", segs=4)
    for k in (0, 6):
        m.rod3(centre, ring[k], 0.02, "khr_black", segs=4)
    m.rod3((0, 0.43, 0.3), (0.02, 0.72, 0.25), 0.02, "khr_alu", segs=4)
    m.ball((0.02, 0.74, 0.25), 0.03, "khr_black", segs=6, rings=4)
    # Wipers parked at the screen base, antenna on the wing.
    for x in (-0.45, 0.12):
        m.rod3((x, 0.885, 0.88), (x + 0.42, 0.9, 0.85), 0.015, "khr_black", segs=4)
    m.rod3((-0.72, 0.84, 1.75), (-0.76, 1.6, 1.6), 0.008, "khr_alu", segs=4)
    # Snow: roof, bonnet, boot; a heavy fall also blinds the screens.
    _loaf(m, 0.6, 1.425, -0.84, 0.2, 0.08 + 0.13 * snow)
    _loaf(m, 0.74, 0.84, 0.97, 2.0, 0.05 + 0.1 * snow, inset=0.1)
    _loaf(m, 0.74, 0.86, -2.0, -1.24, 0.05 + 0.1 * snow, inset=0.1)
    if snow > 0.6:
        for zb, zt, zo in ((0.9, 0.26, 0.05), (-1.17, -0.88, -0.07)):
            pts = ([(sx * 0.74, 0.87, zb) for sx in (-1, 1)] + [(sx * 0.62, 1.38, zt) for sx in (-1, 1)]
                   + [(sx * 0.68, 0.98, zb + zo) for sx in (-1, 1)] + [(sx * 0.58, 1.42, zt + zo) for sx in (-1, 1)])
            m.solid(lambda t, pts=pts: t.hull(pts, "mat_snow"), "mat_snow", bevel=0.03)
    if drift:
        # Lumpy bank of shovelled snow: overlapping hulls along each side.
        rng = random.Random(int(snow * 100))
        for side, reach, height in ((1, 0.8, 0.3 + 0.32 * snow), (-1, 0.45, 0.16 + 0.1 * snow)):
            zs = [-2.0, -1.3, -0.6, 0.1, 0.8, 1.5, 2.1]
            hs = [height * rng.uniform(0.55, 1.15) * (0.5 if abs(z) > 1.8 else 1.0) for z in zs]
            for (za, ha), (zb, hb) in zip(zip(zs, hs), zip(zs[1:], hs[1:])):
                pts = []
                for z, h in ((za, ha), (zb, hb)):
                    r = reach * rng.uniform(0.75, 1.2)
                    pts += [(side * 0.8, 0.0, z), (side * 0.8, h, z), (side * (0.8 + r * 0.35), h * 0.85, z),
                            (side * (0.8 + r * 0.7), h * 0.4, z), (side * (0.8 + r), 0.0, z)]
                m.solid(lambda t, pts=pts: t.hull(pts, "mat_snow"), "mat_snow", bevel=0.05)


def car_beige(m):
    _car(m, "mat_car_beige", snow=0.2, drift=False)


def car_green(m):
    _car(m, "mat_car_green", snow=0.45, drift=True)


def car_red(m):
    """Abandoned for the winter: snowed in up to the windows."""
    _car(m, "mat_car_red", snow=1.0, drift=True)


def porch_snow(m):
    rng = random.Random(3)
    _snow_cap(m, "Крыльцо 17", 0.14, rng)
    # Icicles under the front edge of the canopy (underside 2.795, edge z -13.98).
    x = -1.72
    while x < 1.8:
        length = rng.choice((0.06, 0.1, 0.16, 0.25, 0.38)) * rng.uniform(0.7, 1.2)
        r = 0.012 + length * 0.05
        m.cyl((x, 2.8 - length / 2, -14.0), r, length, "khr_ice", segs=4,
              rot=(math.pi / 2, 0, 0), radius2=0.002)
        x += rng.uniform(0.06, 0.2)


def carpet_rack(m):
    """Carpet-beating rack with a rug left on it. Bar along X, 2.6 m wide."""
    for s in (-1, 1):
        m.rod3((s * 1.3, 0, 0), (s * 1.3, 1.95, 0), 0.06, "khr_paint_blue")
        m.rod3((s * 1.3, 0, -0.45), (s * 1.3, 1.2, 0), 0.04, "khr_paint_blue")
        m.rod3((s * 1.3, 0, 0), (s * 1.3, 0.25, 0), 0.07, "khr_rust")
    m.rod3((-1.4, 1.95, 0), (1.4, 1.95, 0), 0.05, "khr_paint_blue")
    m.rod3((-1.3, 0.75, 0), (1.3, 0.75, 0), 0.035, "khr_paint_blue")
    for x in (-0.9, 0.2, 0.7):
        m.box((x, 1.95, 0), (0.09, 0.06, 0.06), "khr_rust")
    # Rug folded over the top bar: longer side facing +Z.
    for side, drop, tilt in ((1, 1.25, 0.1), (-1, 0.9, -0.06)):
        m.box((-0.1, 1.95 - drop / 2, side * 0.04), (1.5, drop, 0.015), "khr_carpet", rot=(tilt, 0, 0))
        m.box((-0.1, 1.95 - drop + 0.06, side * 0.045), (1.5, 0.06, 0.017), "khr_carpet_dark", rot=(tilt, 0, 0))
        for x in (-0.82, 0.62):
            m.box((x, 1.95 - drop / 2, side * 0.045), (0.06, drop, 0.017), "khr_carpet_dark", rot=(tilt, 0, 0))
    m.box((-0.1, 1.3, 0.11), (0.5, 0.42, 0.012), "khr_cream_rug", rot=(0.1, 0, 0.785))
    m.box((-0.1, 1.3, 0.115), (0.24, 0.2, 0.013), "khr_carpet_dark", rot=(0.1, 0, 0.785))
    m.box((-0.1, 1.99, 0), (1.5, 0.035, 0.12), "mat_snow")


def _tyre_arc(m, centre, radius, tube, mat, start, end, segs, plane="xy"):
    pts = []
    for i in range(segs + 1):
        a = start + (end - start) * i / segs
        c, s = math.cos(a) * radius, math.sin(a) * radius
        pts.append(Vector(centre) + (Vector((c, s, 0)) if plane == "xy" else Vector((c, 0, s))))
    for a, b in zip(pts, pts[1:]):
        m.rod3(a, b, tube, mat, segs=6)


def tyre_border(m):
    """Ten half-buried painted tyres along X (6.2 m) edging a front garden."""
    colours = ("khr_tyre_white", "khr_tyre_blue", "khr_tyre_white", "khr_tyre_red")
    for i in range(10):
        x = -2.79 + i * 0.62
        _tyre_arc(m, (x, -0.04, 0), 0.27, 0.13, colours[i % 4], 0.15, math.pi - 0.15, 6)


def tyre_swan(m):
    """Swan cut from a car tyre: white ring body, raised wings, curved neck. Faces +X."""
    _tyre_arc(m, (0, 0.1, 0), 0.3, 0.12, "khr_tyre_white", 0, 2 * math.pi, 10, plane="xz")
    for s in (-1, 1):
        m.box((-0.08, 0.2, s * 0.24), (0.42, 0.03, 0.12), "khr_tyre_white", rot=(s * 0.35, 0, 0.15))
    m.box((-0.36, 0.22, 0), (0.12, 0.05, 0.16), "khr_tyre_white", rot=(0, 0, 0.6))
    neck = [(0.3, 0.12), (0.36, 0.3), (0.34, 0.48), (0.27, 0.62), (0.3, 0.72), (0.38, 0.74)]
    for (ax, ay), (bx, by) in zip(neck, neck[1:]):
        m.rod3((ax, ay, 0), (bx, by, 0), 0.07, "khr_tyre_white")
    m.cyl((0.45, 0.73, 0), 0.025, 0.12, "khr_tyre_red", segs=4, rot=(0, math.pi / 2, 0), radius2=0.004)
    m.box((0.33, 0.76, 0), (0.06, 0.03, 0.08), "khr_rubber")


def laundry(m):
    """Two T-poles 6 m apart along X with frozen sheets on sagging lines."""
    for s in (-1, 1):
        m.rod3((s * 3, 0, 0), (s * 3, 2.15, 0), 0.07, "khr_paint_green")
        m.rod3((s * 3, 2.1, -0.6), (s * 3, 2.1, 0.6), 0.05, "khr_paint_green")
        m.rod3((s * 3, 0, 0), (s * 3, 0.3, 0), 0.08, "khr_rust")
    sags = {}
    for z in (-0.5, -0.17, 0.17, 0.5):
        pts = [Vector((x, 2.12 - 0.16 * (1 - (x / 3) ** 2), z)) for x in (-3, -2, -1, 0, 1, 2, 3)]
        sags[z] = pts
        for a, b in zip(pts, pts[1:]):
            m.rod3(a, b, 0.012, "khr_wire", segs=4)
    # Sheets frozen stiff on the second line, a towel on the third.
    for x0, w, h in ((-2.2, 1.1, 1.0), (-0.8, 0.9, 1.15)):
        y = 1.97 - 0.16 * (1 - ((x0 + w / 2) / 3) ** 2) + 0.15
        for k, tilt in enumerate((0.05, -0.03, 0.08)):
            m.box((x0 + w * (k + 0.5) / 3, y - h / 2, -0.17 + tilt * h / 2), (w / 3 + 0.004, h, 0.02),
                  "khr_linen", rot=(tilt, 0, 0))
        for px in (x0 + 0.05, x0 + w - 0.05):
            m.box((px, y + 0.02, -0.17), (0.02, 0.06, 0.04), "khr_wood")
    m.box((1.2, 1.78, 0.17), (0.5, 0.6, 0.02), "khr_rag_edge", rot=(-0.03, 0, 0))


def trash_bags(m):
    rng = random.Random(9)
    for x, z, r in ((0, 0, 0.3), (0.45, 0.2, 0.26), (0.15, 0.55, 0.28), (-0.4, 0.35, 0.22)):
        m.ball((x, r * 0.62, z), r, "khr_bag", segs=7, rings=5,
               squash=(rng.uniform(0.9, 1.15), 0.75, rng.uniform(0.85, 1.1)))
        m.cyl((x, r * 1.2, z), 0.035, 0.12, "khr_bag", segs=5, radius2=0.012)
    m.box((-0.2, 0.15, -0.5), (0.55, 0.3, 0.4), "khr_cardboard", rot=(0, 0.4, 0.08))
    m.box((-0.2, 0.31, -0.5), (0.5, 0.03, 0.36), "mat_snow", rot=(0, 0.4, 0.08))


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
    "car_beige": car_beige,
    "car_green": car_green,
    "car_red": car_red,
    "porch_snow": porch_snow,
    "carpet_rack": carpet_rack,
    "tyre_border": tyre_border,
    "tyre_swan": tyre_swan,
    "laundry": laundry,
    "trash_bags": trash_bags,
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
