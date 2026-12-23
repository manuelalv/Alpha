"""Alpha v0.6.0 — Renderiza iconos 3D reales (EEVEE, fondo transparente) desde los modelos GLB para el maletín."""
import bpy, math, os
from mathutils import Vector, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
MOD = os.path.join(ROOT, "assets", "models")
OUT = os.path.join(ROOT, "assets", "icons", "items")

ITEMS = [
    # nombre, glb, rotación (grados XYZ), tinte opcional
    ("r_flashlight", "inspect_flashlight.glb", (-25, 0, 200), None),
    ("r_radio", "pocket_radio.glb", (-12, 0, 160), None),
    ("r_slip407", "inspect_slip407.glb", (-62, 0, 14), None),
    ("r_key_407", "key_item.glb", (-35, 0, 205), (0.85, 0.62, 0.18)),
    ("r_key_archives", "key_item.glb", (-35, 0, 205), (0.62, 0.66, 0.70)),
    ("r_key_isolation", "key_item.glb", (-35, 0, 205), (0.62, 0.22, 0.16)),
]


def render(name, glb, rot, tint):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(MOD, glb))
    objs = [o for o in bpy.data.objects if o.type == "MESH"]
    root = bpy.data.objects.new("root", None)
    sc.collection.objects.link(root)
    for o in objs:
        if o.parent is None:
            o.parent = root
    root.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    bpy.context.view_layer.update()
    if tint:
        for o in objs:
            for m in o.data.materials:
                b = m.node_tree.nodes.get("Principled BSDF")
                if b:
                    b.inputs["Base Color"].default_value = (*tint, 1)
                    b.inputs["Metallic"].default_value = 0.8
                    b.inputs["Roughness"].default_value = 0.35
    pts = []
    for o in objs:
        for c in o.bound_box:
            pts.append(o.matrix_world @ Vector(c))
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (mn + mx) / 2
    size = max(mx.x - mn.x, mx.z - mn.z) * 1.18
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = size
    co = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(co)
    co.location = ctr + Vector((0, -6, 0))
    co.rotation_euler = (math.radians(90), 0, 0)
    sc.camera = co
    for loc, e, col in (((-2, -3, 3), 500, (1, 0.93, 0.82)), ((3, -2, 1), 220, (0.5, 0.75, 0.7)), ((0, 3, 2), 160, (1, 0.6, 0.4))):
        ld = bpy.data.lights.new("l", "AREA")
        ld.energy = e
        ld.size = 3
        ld.color = col
        lo = bpy.data.objects.new("l", ld)
        lo.location = ctr + Vector(loc)
        sc.collection.objects.link(lo)
        d = ctr - lo.location
        lo.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.05, 0.05, 1)
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


for it in ITEMS:
    render(*it)
