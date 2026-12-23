"""
Alpha v0.5.0 — Escultura orgánica en Blender 4.0 de MATEO REYES (mateo_character.glb)
Usa Subdivision Surface (nivel 2), sombreado suave (shade_smooth), proporciones anatómicas
naturales, rostro esculpido suavizado, cabello en mechones orgánicos, chaqueta con solapas y
pliegues reales, jeans entallados, botas anatómicas y equipamiento táctico (radio + linterna).
"""
import math
import os
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "models"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_color, roughness=0.75, metallic=0.04, subsurface=0.0, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if subsurface > 0.0 and "Subsurface Weight" in bsdf.inputs:
            bsdf.inputs["Subsurface Weight"].default_value = subsurface
        if emission is not None and emission_strength > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def smooth_subsurf(obj, levels=2):
    mod = obj.modifiers.new("Subsurf", "SUBSURF")
    mod.levels = levels
    mod.render_levels = levels
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier="Subsurf")
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def add_organic_limb(name, p0, p1, r0, r1, r_mid, mat, seg=18, sub=1):
    """Crea una extremidad o segmento anatómico ahusado y suave entre dos puntos 3D."""
    import bmesh
    from mathutils import Vector, Matrix

    v0 = Vector(p0)
    v1 = Vector(p1)
    axis = v1 - v0
    length = axis.length
    if length < 1e-5:
        return None
    z_dir = axis.normalized()
    up = Vector((0, 0, 1)) if abs(z_dir.z) < 0.95 else Vector((0, 1, 0))
    x_dir = up.cross(z_dir).normalized()
    y_dir = z_dir.cross(x_dir).normalized()

    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()

    rings = [
        (0.0, r0 * 0.88),
        (0.08, r0),
        (0.32, (r0 + r_mid) * 0.52),
        (0.55, r_mid),
        (0.82, (r_mid + r1) * 0.52),
        (0.94, r1),
        (1.0, r1 * 0.85),
    ]
    ring_verts = []
    for t, rad in rings:
        center = v0 + axis * t
        verts = []
        for i in range(seg):
            ang = 2.0 * math.pi * i / seg
            pos = center + (x_dir * math.cos(ang) + y_dir * math.sin(ang)) * rad
            verts.append(bm.verts.new(pos))
        ring_verts.append(verts)

    for r_i in range(len(ring_verts) - 1):
        a = ring_verts[r_i]
        b = ring_verts[r_i + 1]
        for i in range(seg):
            ni = (i + 1) % seg
            bm.faces.new((a[i], a[ni], b[ni], b[i]))

    # Cap ends
    bm.faces.new(list(reversed(ring_verts[0])))
    bm.faces.new(ring_verts[-1])

    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if sub > 0:
        smooth_subsurf(obj, sub)
    else:
        for p in obj.data.polygons:
            p.use_smooth = True
    return obj


def add_sculpt_part(name, kind, scale, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, sub=2):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=1.0, location=loc, rotation=rot)
    elif kind == "cube":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=1.0, depth=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    if sub > 0:
        smooth_subsurf(obj, sub)
    else:
        for p in obj.data.polygons:
            p.use_smooth = True
    return obj


def build_organic_mateo():
    clear_scene()
    m_skin = make_mat("MateoSkin", (0.64, 0.48, 0.39), roughness=0.58, metallic=0.0, subsurface=0.15)
    m_lips = make_mat("MateoLips", (0.50, 0.32, 0.28), roughness=0.45)
    m_hair = make_mat("MateoHair", (0.08, 0.065, 0.052), roughness=0.68, metallic=0.05)
    m_jacket = make_mat("MateoJacket", (0.17, 0.21, 0.16), roughness=0.84, metallic=0.04)
    m_jacket_dark = make_mat("MateoJacketTrim", (0.11, 0.14, 0.11), roughness=0.88, metallic=0.05)
    m_shirt = make_mat("MateoShirt", (0.11, 0.115, 0.12), roughness=0.86)
    m_jeans = make_mat("MateoJeans", (0.11, 0.14, 0.18), roughness=0.88)
    m_boot = make_mat("MateoBoots", (0.08, 0.065, 0.055), roughness=0.50, metallic=0.12)
    m_leather = make_mat("MateoLeather", (0.15, 0.10, 0.07), roughness=0.52, metallic=0.14)
    m_metal = make_mat("MateoMetal", (0.52, 0.50, 0.46), roughness=0.32, metallic=0.88)
    m_led = make_mat("RadioGlow", (0.95, 0.64, 0.20), roughness=0.25, emission=(0.95, 0.62, 0.18), emission_strength=1.8)
    m_eye_w = make_mat("EyeWhite", (0.82, 0.80, 0.78), roughness=0.18)
    m_eye_i = make_mat("EyeIris", (0.12, 0.10, 0.08), roughness=0.10)

    # === 1. BOTAS Y PIERNAS ANATÓMICAS (pose relajada natural, ligera contrapposto) ===
    # Pierna izquierda (apoyada) y derecha (ligeramente adelantada)
    for sx, z_fwd, yaw in ((-0.105, 0.02, 0.12), (0.11, -0.04, -0.14)):
        # Bota esculpida suavizada
        add_sculpt_part(f"BootFoot_{sx}", "cube", (0.105, 0.255, 0.075), (sx, z_fwd - 0.04, 0.042), (0, 0, yaw), m_boot, 2)
        add_sculpt_part(f"BootAnkle_{sx}", "cyl", (0.056, 0.062, 0.14), (sx, z_fwd + 0.01, 0.13), (0, 0, yaw), m_boot, 1)
        # Pantorrilla y muslo ahusados orgánicos
        add_organic_limb(f"Calf_{sx}", (sx, z_fwd + 0.01, 0.17), (sx * 0.96, z_fwd * 0.5, 0.52), 0.058, 0.066, 0.068, m_jeans, 18, 1)
        add_organic_limb(f"Thigh_{sx}", (sx * 0.96, z_fwd * 0.5, 0.50), (sx * 0.88, 0.0, 0.92), 0.068, 0.086, 0.082, m_jeans, 18, 1)

    # === 2. CADERA, CINTURÓN Y RADIO PORTÁTIL 88.7 ===
    add_sculpt_part("Pelvis", "sphere", (0.175, 0.125, 0.125), (0, 0.0, 0.93), mat=m_jeans, sub=1)
    add_sculpt_part("Belt", "cyl", (0.172, 0.126, 0.042), (0, 0.0, 0.99), mat=m_leather, sub=1)
    add_sculpt_part("BeltBuckle", "cube", (0.056, 0.024, 0.048), (0, -0.124, 0.99), mat=m_metal, sub=1)

    # Radio portátil 88.7 en la cadera derecha
    add_sculpt_part("BeltRadio", "cube", (0.058, 0.085, 0.125), (0.195, -0.015, 0.95), (0, 0.08, 0), m_leather, 1)
    add_sculpt_part("RadioDial", "cube", (0.014, 0.052, 0.028), (0.224, -0.015, 0.97), mat=m_led, sub=0)
    add_organic_limb("RadioAnt", (0.20, 0.01, 1.01), (0.23, 0.02, 1.18), 0.004, 0.0025, 0.0032, m_metal, 8, 0)

    # === 3. TORSO Y CHAQUETA DE SUPERVIVENCIA ESCULPIDA (SIN CAJAS CUADRADAS!) ===
    # Camiseta interior anatómica (cintura estrecha -> pecho ancho)
    add_organic_limb("InnerTorso", (0, 0.0, 0.98), (0, -0.01, 1.48), 0.150, 0.172, 0.168, m_shirt, 22, 1)
    # Espalda y laterales curvos de la chaqueta abierta al frente
    add_sculpt_part("JacketBack", "sphere", (0.205, 0.125, 0.285), (0, 0.032, 1.24), mat=m_jacket, sub=2)
    add_sculpt_part("JacketLeftSide", "sphere", (0.115, 0.135, 0.285), (-0.112, -0.008, 1.235), (0, 0.06, 0.06), m_jacket, 2)
    add_sculpt_part("JacketRightSide", "sphere", (0.115, 0.135, 0.285), (0.112, -0.008, 1.235), (0, -0.06, -0.06), m_jacket, 2)
    # Solapas levantadas de la chaqueta + cuello alto estilo Silent Hill 2
    add_sculpt_part("CollarBack", "cyl", (0.125, 0.115, 0.095), (0, 0.025, 1.505), (0.12, 0, 0), m_jacket_dark, 1)
    add_sculpt_part("LapelL", "cube", (0.065, 0.032, 0.24), (-0.072, -0.122, 1.38), (0.10, 0.16, -0.18), m_jacket_dark, 2)
    add_sculpt_part("LapelR", "cube", (0.065, 0.032, 0.24), (0.072, -0.122, 1.38), (0.10, -0.16, 0.18), m_jacket_dark, 2)
    # Bolsillos con volumen suavizado
    add_sculpt_part("PocketL", "cube", (0.088, 0.024, 0.098), (-0.125, -0.126, 1.31), (0, 0.22, 0), m_jacket_dark, 2)
    add_sculpt_part("PocketR", "cube", (0.088, 0.024, 0.098), (0.125, -0.126, 1.31), (0, -0.22, 0), m_jacket_dark, 2)

    # Correa cruzada de cuero + linterna táctica metálica en el pecho izquierdo
    add_organic_limb("ChestStrapFront", (-0.14, -0.115, 1.46), (0.15, -0.125, 1.00), 0.020, 0.020, 0.020, m_leather, 12, 0)
    add_organic_limb("ChestStrapBack", (-0.14, 0.115, 1.46), (0.15, 0.115, 1.00), 0.020, 0.020, 0.020, m_leather, 12, 0)
    add_organic_limb("ChestFlashlight", (-0.135, -0.138, 1.28), (-0.132, -0.145, 1.40), 0.016, 0.022, 0.017, m_metal, 14, 0)

    # === 4. HOMBROS, BRAZOS Y MANOS NATURALES ===
    # Brazo izquierdo relajado ligeramente flexionado, derecho cerca de la cadera
    for sx, elbow, wrist in (
        (-1, (-0.265, 0.01, 1.18), (-0.245, -0.085, 0.94)),
        (1, (0.265, 0.00, 1.18), (0.240, -0.075, 0.95)),
    ):
        sh = (sx * 0.205, 0.01, 1.42)
        add_sculpt_part(f"Deltoid_{sx}", "sphere", (0.078, 0.074, 0.080), sh, mat=m_jacket, sub=1)
        add_organic_limb(f"UpperArm_{sx}", sh, elbow, 0.064, 0.054, 0.060, m_jacket, 16, 1)
        add_organic_limb(f"ForeArm_{sx}", elbow, wrist, 0.052, 0.042, 0.048, m_jacket, 16, 1)
        # Mano esculpida
        hand_p = (wrist[0] * 0.98, wrist[1] - 0.025, wrist[2] - 0.055)
        add_sculpt_part(f"Hand_{sx}", "sphere", (0.032, 0.044, 0.056), hand_p, (0.25, 0, sx * -0.15), m_skin, 1)

    # === 5. CUELLO, CABEZA ANATÓMICA Y CABELLO ORGÁNICO EN MECHONES ===
    add_organic_limb("Neck", (0, 0.01, 1.47), (0, -0.005, 1.60), 0.058, 0.050, 0.052, m_skin, 16, 1)

    # Cráneo + mandíbula esculpida suavizada
    add_sculpt_part("Cranium", "sphere", (0.098, 0.112, 0.118), (0, 0.002, 1.70), mat=m_skin, sub=2)
    add_sculpt_part("Jawline", "sphere", (0.076, 0.084, 0.082), (0, -0.020, 1.635), (0.15, 0, 0), m_skin, 2)
    add_sculpt_part("Chin", "sphere", (0.038, 0.036, 0.032), (0, -0.088, 1.592), mat=m_skin, sub=1)
    # Pómulos y orejas
    for sx in (-1, 1):
        add_sculpt_part(f"Cheek_{sx}", "sphere", (0.038, 0.034, 0.032), (sx * 0.056, -0.078, 1.662), mat=m_skin, sub=1)
        add_sculpt_part(f"Ear_{sx}", "sphere", (0.014, 0.026, 0.038), (sx * 0.098, 0.004, 1.675), (0, sx * 0.15, 0), m_skin, 1)
    # Nariz, cejas, ojos realistas y labios
    add_sculpt_part("NoseBridge", "cube", (0.020, 0.032, 0.046), (0, -0.106, 1.672), (0.26, 0, 0), m_skin, 2)
    add_sculpt_part("Mouth", "sphere", (0.026, 0.012, 0.008), (0, -0.096, 1.622), mat=m_lips, sub=1)
    for sx in (-1, 1):
        add_sculpt_part(f"EyeBall_{sx}", "sphere", (0.014, 0.012, 0.011), (sx * 0.035, -0.094, 1.692), mat=m_eye_w, sub=0)
        add_sculpt_part(f"Iris_{sx}", "sphere", (0.007, 0.006, 0.007), (sx * 0.035, -0.103, 1.692), mat=m_eye_i, sub=0)
        add_sculpt_part(f"Brow_{sx}", "cube", (0.036, 0.014, 0.009), (sx * 0.036, -0.101, 1.712), (0, 0, sx * -0.10), m_hair, 1)

    # Cabello despeinado en capas suaves (estilo protagonista survival horror)
    add_sculpt_part("HairVolume", "sphere", (0.108, 0.122, 0.105), (0, 0.014, 1.735), (0.10, 0, 0), m_hair, 2)
    add_sculpt_part("HairBack", "sphere", (0.098, 0.068, 0.098), (0, 0.072, 1.675), mat=m_hair, sub=2)
    # Mechones frontales cayendo hacia un lado
    add_sculpt_part("Strand1", "cube", (0.068, 0.042, 0.056), (-0.048, -0.078, 1.755), (0.32, 0.20, 0.36), m_hair, 2)
    add_sculpt_part("Strand2", "cube", (0.078, 0.044, 0.052), (0.036, -0.088, 1.762), (0.28, -0.18, -0.28), m_hair, 2)
    add_sculpt_part("Strand3", "cube", (0.048, 0.038, 0.068), (-0.088, -0.032, 1.725), (0.12, 0.15, 0.25), m_hair, 2)
    add_sculpt_part("Strand4", "cube", (0.048, 0.038, 0.068), (0.088, -0.032, 1.725), (0.12, -0.15, -0.25), m_hair, 2)

    path = os.path.join(OUT_DIR, "mateo_character.glb")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"[Alpha Assets v0.5.0] Mateo Reyes orgánico exportado: {path}")


if __name__ == "__main__":
    build_organic_mateo()
