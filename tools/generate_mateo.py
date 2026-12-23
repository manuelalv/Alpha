"""
Alpha v0.6.0 — Mateo Reyes (mateo_character.glb)
Un solo cuerpo continuo (Skin + Subsurf) sin mallas duplicadas ni solapadas,
chaqueta táctica verde oliva con cuello y solapas pegadas, cinturón 3D real,
jeans azul oscuro, botas sólidas apoyadas en el suelo, rostro limpio con
mandíbula definida y cabello ajustado estilo protagonista de survival horror.
"""
import math
import os
import bpy
from mathutils import Vector

OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models"))


def mat(name, col, rough=0.78, metal=0.0, sss=0.0, sheen=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if sss and "Subsurface Weight" in b.inputs:
        b.inputs["Subsurface Weight"].default_value = sss
    if sheen and "Sheen Weight" in b.inputs:
        b.inputs["Sheen Weight"].default_value = sheen
    return m


def smooth(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


def add_sphere(name, loc, scale, material, rot=(0, 0, 0), seg=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    o.rotation_euler = rot
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    smooth(o)
    o.data.materials.append(material)
    return o


def add_box(name, loc, size, material, rot=(0, 0, 0), bevel=0.004, seg=2):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    o.rotation_euler = rot
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    if bevel > 0.0:
        md = o.modifiers.new("Bevel", "BEVEL")
        md.width = bevel
        md.segments = seg
        bpy.ops.object.modifier_apply(modifier="Bevel")
    smooth(o)
    o.data.materials.append(material)
    return o


def add_tube(name, p0, p1, r0, r1, material, seg=16):
    v0, v1 = Vector(p0), Vector(p1)
    d = v1 - v0
    length = d.length
    if length < 1e-5:
        return None
    bpy.ops.mesh.primitive_cone_add(
        vertices=seg, radius1=r0, radius2=r1, depth=length, location=(v0 + v1) * 0.5
    )
    o = bpy.context.active_object
    o.name = name
    o.rotation_euler = d.normalized().to_track_quat("Z", "Y").to_euler()
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    smooth(o)
    o.data.materials.append(material)
    return o


def add_torus_oval(name, loc, rx, ry, tube_r, height_s, material, seg=28):
    bpy.ops.mesh.primitive_torus_add(
        major_segments=seg, minor_segments=10,
        major_radius=1.0, minor_radius=tube_r, location=loc
    )
    o = bpy.context.active_object
    o.name = name
    o.scale = (rx, ry, height_s)
    bpy.ops.object.transform_apply(scale=True)
    smooth(o)
    o.data.materials.append(material)
    return o


def add_strap_curve(name, pts, width, thickness, material):
    curve_data = bpy.data.curves.new(name + "_c", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.resolution_u = 10
    spline = curve_data.splines.new("POLY")
    spline.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        spline.points[i].co = (p[0], p[1], p[2], 1.0)
    curve_data.extrude = width * 0.5
    curve_data.bevel_depth = thickness * 0.5
    curve_data.bevel_resolution = 2
    obj = bpy.data.objects.new(name, curve_data)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.data.materials.append(material)
    smooth(o)
    return o


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Paleta realista y sombría (estilo James Sunderland / Leon RE4R)
    m_skin = mat("Skin", (0.48, 0.34, 0.27), rough=0.58, sss=0.20)
    m_hair = mat("Hair", (0.045, 0.030, 0.022), rough=0.65, sheen=0.22)
    m_jacket = mat("Jacket", (0.115, 0.138, 0.105), rough=0.88, sheen=0.35)
    m_jacket_dk = mat("JacketDark", (0.072, 0.088, 0.068), rough=0.90, sheen=0.28)
    m_shirt = mat("Shirt", (0.28, 0.27, 0.24), rough=0.92)
    m_jeans = mat("Jeans", (0.055, 0.074, 0.112), rough=0.92, sheen=0.18)
    m_boots = mat("Boots", (0.042, 0.032, 0.026), rough=0.46)
    m_leather = mat("Leather", (0.09, 0.055, 0.032), rough=0.44)
    m_lips = mat("Lips", (0.36, 0.21, 0.18), rough=0.58)
    m_eye_w = mat("EyeWhite", (0.82, 0.80, 0.77), rough=0.18)
    m_iris = mat("Iris", (0.06, 0.09, 0.10), rough=0.12)
    m_metal = mat("Metal", (0.25, 0.26, 0.28), rough=0.32, metal=0.88)
    m_lens = mat("Lens", (0.88, 0.84, 0.68), rough=0.10)

    # === 1. CUERPO CONTINUO (SOLO TORSO + BRAZOS + PIERNAS + CUELLO) ===
    # La cabeza se esculpe aparte en su posición exacta para una mandíbula limpia (sin "cuello columna")
    body_mats = [m_skin, m_jacket, m_jacket_dk, m_shirt, m_jeans, m_boots]
    S, JK, JD, SH, JE, BO = range(len(body_mats))

    J = {}
    BONES = []

    def j(name, pos, rx, ry, parent=None):
        J[name] = (len(J), pos, rx, ry)
        BONES.append((name, parent))

    j("pelvis", (0, 0.0, 0.96), 0.156, 0.106)
    j("waist", (0, 0.0, 1.07), 0.148, 0.104, "pelvis")
    j("chest", (0, -0.004, 1.32), 0.180, 0.116, "waist")
    j("clav", (0, 0.0, 1.45), 0.128, 0.090, "chest")
    j("neck", (0, 0.004, 1.56), 0.044, 0.046, "clav")
    j("neck_top", (0, 0.004, 1.62), 0.040, 0.042, "neck")

    for s, n in ((-1, "L"), (1, "R")):
        j("sh" + n, (s * 0.212, 0.006, 1.430), 0.068, 0.066, "clav")
        j("el" + n, (s * 0.252, 0.014, 1.155), 0.052, 0.052, "sh" + n)
        j("wr" + n, (s * 0.236, -0.050, 0.930), 0.036, 0.034, "el" + n)
        j("ha" + n, (s * 0.232, -0.066, 0.858), 0.030, 0.020, "wr" + n)

        j("hip" + n, (s * 0.096, 0.0, 0.942), 0.092, 0.096, "pelvis")
        j("kn" + n, (s * 0.096, -0.010, 0.510), 0.068, 0.072, "hip" + n)
        j("an" + n, (s * 0.096, 0.002, 0.105), 0.048, 0.050, "kn" + n)
        j("to" + n, (s * 0.098, -0.118, 0.040), 0.046, 0.038, "an" + n)

    me = bpy.data.meshes.new("MateoBody")
    verts = [None] * len(J)
    for n, (i, p, rx, ry) in J.items():
        verts[i] = p
    edges = [(J[n][0], J[p][0]) for n, p in BONES if p]
    me.from_pydata(verts, edges, [])
    me.update()

    ob = bpy.data.objects.new("MateoBody", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)

    sk = ob.modifiers.new("Skin", "SKIN")
    sk.use_smooth_shade = True
    sk.branch_smoothing = 0.85
    ob.data.skin_vertices[0].data[J["pelvis"][0]].use_root = True
    for n, (i, p, rx, ry) in J.items():
        ob.data.skin_vertices[0].data[i].radius = (rx, ry)
    bpy.ops.object.modifier_apply(modifier="Skin")

    ss = ob.modifiers.new("Sub", "SUBSURF")
    ss.levels = 2
    ss.render_levels = 2
    bpy.ops.object.modifier_apply(modifier="Sub")

    for m in body_mats:
        ob.data.materials.append(m)

    # Asignación limpia sin zig-zag (el cinturón es un aro 3D real aparte)
    for p in ob.data.polygons:
        p.use_smooth = True
        c = p.center
        ax, y, z = abs(c.x), c.y, c.z
        if z > 1.525 and ax < 0.075:
            p.material_index = S
        elif z < 0.135:
            p.material_index = BO
        elif z < 0.920 and ax > 0.180:
            p.material_index = S
        elif z < 0.960 and ax < 0.180:
            p.material_index = JE
        elif ax < 0.052 and y < -0.070 and 1.02 < z < 1.50:
            p.material_index = SH
        else:
            p.material_index = JK

    # === 2. CABEZA ESCULPIDA LIMPIA (mandíbula definida, cráneo real) ===
    head = add_sphere("Head", (0, -0.004, 1.682), (0.088, 0.104, 0.114), m_skin, seg=32, rings=22)
    for v in head.data.vertices:
        # Afinamiento natural de mandíbula y barbilla
        if v.co.z < 1.655:
            t = max(0.0, (1.655 - v.co.z) / 0.09)
            v.co.x *= 1.0 - 0.34 * t
            if v.co.y < 0:
                v.co.y *= 1.0 + 0.05 * t
            else:
                v.co.y *= 1.0 - 0.25 * t
        # Frente más plana y pómulos suaves
        if v.co.y < -0.06 and 1.66 < v.co.z < 1.72:
            v.co.y += 0.008
    head.data.update()
    smooth(head)

    # Cabello ajustado al cráneo cubriendo toda la coronilla y frente superior
    hair = add_sphere("HairCap", (0, 0.008, 1.728), (0.097, 0.116, 0.096), m_hair, rot=(0.12, 0, 0), seg=32, rings=20)
    for v in hair.data.vertices:
        if v.co.y < -0.042 and v.co.z < 1.716:
            v.co.y += 0.036
        if v.co.y > 0.045 and v.co.z < 1.668:
            v.co.z -= 0.032
    hair.data.update()
    smooth(hair)

    for s in (-1, 1):
        add_sphere(f"Sideburn_{s}", (s * 0.084, -0.008, 1.680), (0.013, 0.022, 0.040), m_hair, seg=14, rings=10)
        add_sphere(f"Ear_{s}", (s * 0.086, 0.006, 1.666), (0.010, 0.019, 0.028), m_skin, rot=(0, s * -0.10, 0), seg=14, rings=10)
        # Ojos con párpado superior oscuro y cejas visibles
        add_sphere(f"Eye_{s}", (s * 0.031, -0.089, 1.682), (0.0125, 0.0085, 0.0095), m_eye_w, seg=16, rings=10)
        add_sphere(f"Iris_{s}", (s * 0.031, -0.0965, 1.682), (0.0062, 0.0042, 0.0062), m_iris, seg=14, rings=8)
        add_box(f"Lash_{s}", (s * 0.031, -0.095, 1.6895), (0.025, 0.008, 0.0032), m_hair, bevel=0.001, seg=1)
        add_box(f"Brow_{s}", (s * 0.032, -0.094, 1.703), (0.030, 0.009, 0.0065), m_hair, rot=(0, 0, s * -0.08), bevel=0.0015, seg=1)

    add_box("Nose", (0, -0.102, 1.656), (0.014, 0.021, 0.032), m_skin, rot=(0.24, 0, 0), bevel=0.005, seg=2)
    add_sphere("Mouth", (0, -0.093, 1.622), (0.023, 0.008, 0.0052), m_lips, seg=16, rings=8)

    # === 3. CHAQUETA: CUELLO, SOLAPAS PLANAS Y BOLSILLOS RECTANGULARES ===
    add_torus_oval("JacketCollar", (0, 0.004, 1.505), 0.072, 0.078, 0.34, 0.090, m_jacket_dk)
    for s in (-1, 1):
        # Solapas rectas planas pegadas al pecho
        add_box(
            f"Lapel_{s}", (s * 0.064, -0.104, 1.385), (0.038, 0.014, 0.195), m_jacket_dk,
            rot=(0.08, s * -0.08, s * 0.04), bevel=0.004, seg=2
        )
        # Bolsillos tácticos de pecho con solapa superior
        add_box(
            f"Pocket_{s}", (s * 0.112, -0.110, 1.300), (0.056, 0.014, 0.066), m_jacket_dk,
            rot=(0, s * -0.26, 0), bevel=0.003, seg=1
        )
        add_box(
            f"PocketFlap_{s}", (s * 0.112, -0.116, 1.330), (0.060, 0.016, 0.018), m_jacket,
            rot=(0, s * -0.26, 0), bevel=0.003, seg=1
        )

    # === 4. CINTURÓN 3D REAL + RADIO + CORREA + LINTERNA ===
    add_torus_oval("BeltRing", (0, 0.0, 0.962), 0.152, 0.106, 0.145, 0.165, m_leather)
    add_box("Buckle", (0, -0.122, 0.962), (0.038, 0.016, 0.030), m_metal, bevel=0.003, seg=1)

    # Radio portátil bien apoyada sobre la cadera derecha
    add_box("RadioBody", (0.168, -0.015, 0.922), (0.038, 0.052, 0.095), m_metal, rot=(0, 0, -0.08), bevel=0.005, seg=2)
    add_tube("RadioAnt", (0.172, -0.015, 0.970), (0.176, -0.015, 1.090), 0.0045, 0.003, m_metal, seg=10)

    # Correa de cuero ajustada al pecho y espalda
    add_strap_curve(
        "ChestStrapFront",
        [(-0.145, -0.048, 1.472), (-0.088, -0.118, 1.362), (0.0, -0.125, 1.230), (0.095, -0.114, 1.090), (0.142, -0.072, 0.972)],
        width=0.026, thickness=0.012, material=m_leather
    )
    add_strap_curve(
        "ChestStrapBack",
        [(-0.145, 0.068, 1.472), (-0.072, 0.120, 1.345), (0.025, 0.122, 1.205), (0.108, 0.104, 1.072), (0.142, 0.072, 0.972)],
        width=0.026, thickness=0.012, material=m_leather
    )
    # Linterna táctica sujeta directamente en la parte frontal de la correa
    add_tube("FlashBody", (-0.110, -0.122, 1.298), (-0.100, -0.126, 1.402), 0.014, 0.015, m_metal, seg=14)
    add_tube("FlashHead", (-0.100, -0.126, 1.398), (-0.098, -0.128, 1.425), 0.019, 0.022, m_metal, seg=14)
    add_tube("FlashLens", (-0.098, -0.128, 1.423), (-0.097, -0.129, 1.430), 0.018, 0.018, m_lens, seg=14)

    # Suelas gruesas fusionadas con las botas (asentadas en z = 0)
    for s in (-1, 1):
        add_box(f"BootSole_{s}", (s * 0.098, -0.056, 0.020), (0.088, 0.185, 0.040), m_boots, bevel=0.012, seg=2)

    path = os.path.join(OUT_DIR, "mateo_character.glb")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_materials="EXPORT",
    )
    print("Mateo v0.6.0 final exportado:", path)


if __name__ == "__main__":
    build()
