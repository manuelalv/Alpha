"""
Alpha v0.4.0 — Generador en Blender 4.0 del protagonista jugable: MATEO REYES (mateo_character.glb)
Diseñado para mostrarse en tiempo real en la pantalla de Inventario estilo Resident Evil 4
con chaqueta de supervivencia verde oliva desgastada (homenaje James Sunderland / Leon Kennedy),
correa táctica, radio portátil en el cinturón, linterna en el hombro, pantalones oscuros y botas.
"""
import math
import os
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "models"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_color, roughness=0.78, metallic=0.05, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission is not None and emission_strength > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(name, size, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cyl(name, r, h, loc=(0, 0, 0), rot=(0, 0, 0), seg=16, mat=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=h, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_sphere(name, r, scale=(1, 1, 1), loc=(0, 0, 0), rot=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=r, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def build_mateo():
    clear_scene()
    m_skin = make_mat("Skin", (0.64, 0.49, 0.40), roughness=0.68, metallic=0.0)
    m_hair = make_mat("Hair", (0.09, 0.075, 0.06), roughness=0.78, metallic=0.05)
    m_jacket = make_mat("OliveJacket", (0.18, 0.22, 0.17), roughness=0.86, metallic=0.04)
    m_shirt = make_mat("DarkShirt", (0.11, 0.115, 0.12), roughness=0.88, metallic=0.02)
    m_jeans = make_mat("DarkJeans", (0.12, 0.15, 0.19), roughness=0.90, metallic=0.02)
    m_boot = make_mat("Boots", (0.09, 0.07, 0.055), roughness=0.62, metallic=0.10)
    m_leather = make_mat("StrapLeather", (0.14, 0.10, 0.07), roughness=0.58, metallic=0.15)
    m_metal = make_mat("GearMetal", (0.45, 0.44, 0.42), roughness=0.35, metallic=0.85)
    m_led = make_mat("RadioGlow", (0.95, 0.65, 0.20), roughness=0.3, emission=(0.95, 0.62, 0.18), emission_strength=1.5)
    m_eye = make_mat("EyeDark", (0.06, 0.06, 0.06), roughness=0.2, metallic=0.1)

    # Botas y suelas (postura natural ligeramente abierta)
    for sx, ang in ((-0.12, 0.10), (0.12, -0.10)):
        add_box(f"BootSole_{sx}", (0.12, 0.27, 0.05), (sx, -0.03, 0.025), (0, 0, ang), m_boot, 0.01)
        add_box(f"BootUpper_{sx}", (0.11, 0.22, 0.16), (sx, -0.01, 0.11), (0, 0, ang), m_boot, 0.02)
        # Piernas (pantalón oscuro)
        add_cyl(f"Shin_{sx}", 0.062, 0.42, (sx, 0.01, 0.36), (0.02, 0, 0), 16, m_jeans)
        add_cyl(f"Thigh_{sx}", 0.076, 0.44, (sx * 0.96, 0.0, 0.72), (-0.02, 0, 0), 16, m_jeans)

    # Pelvis y cinturón con hebilla + radio portátil 88.7 en la cadera derecha
    add_box("Pelvis", (0.34, 0.20, 0.18), (0, 0.0, 0.94), mat=m_jeans, bevel=0.035)
    add_box("Belt", (0.36, 0.215, 0.045), (0, 0.0, 0.98), mat=m_leather, bevel=0.008)
    add_box("BeltBuckle", (0.065, 0.03, 0.052), (0, -0.108, 0.98), mat=m_metal, bevel=0.005)
    # Radio portátil acoplada al cinturón derecho
    add_box("BeltRadio", (0.065, 0.095, 0.13), (0.20, -0.02, 0.94), mat=m_leather, bevel=0.008)
    add_box("BeltRadioDial", (0.015, 0.055, 0.032), (0.232, -0.02, 0.96), mat=m_led)
    add_cyl("BeltRadioAnt", 0.004, 0.18, (0.21, 0.01, 1.07), (0, 0.12, 0), 8, m_metal)

    # Torso: camiseta interior + chaqueta verde oliva abierta al frente + cuello levantado
    add_box("InnerTorso", (0.35, 0.19, 0.48), (0, 0.0, 1.24), mat=m_shirt, bevel=0.03)
    add_box("JacketBack", (0.40, 0.12, 0.54), (0, 0.065, 1.24), mat=m_jacket, bevel=0.03)
    add_box("JacketLeft", (0.16, 0.22, 0.54), (-0.13, 0.0, 1.24), mat=m_jacket, bevel=0.025)
    add_box("JacketRight", (0.16, 0.22, 0.54), (0.13, 0.0, 1.24), mat=m_jacket, bevel=0.025)
    # Bolsillos de pecho y cuello
    add_box("PocketL", (0.095, 0.025, 0.10), (-0.12, -0.115, 1.32), mat=m_jacket, bevel=0.008)
    add_box("PocketR", (0.095, 0.025, 0.10), (0.12, -0.115, 1.32), mat=m_jacket, bevel=0.008)
    add_box("CollarBack", (0.24, 0.14, 0.09), (0, 0.04, 1.52), mat=m_jacket, bevel=0.015)

    # Correa cruzada de pecho + linterna táctica en bolsillo izquierdo
    add_box("CrossStrap", (0.045, 0.24, 0.58), (0.0, 0.0, 1.25), (0, 0.55, 0), mat=m_leather, bevel=0.006)
    add_cyl("ChestLight", 0.018, 0.13, (-0.13, -0.125, 1.33), (0.08, 0, 0), 12, m_metal)

    # Hombros, brazos y manos (pose natural de alerta serena)
    for sx, arm_rot in ((-0.25, 0.10), (0.25, -0.10)):
        add_sphere(f"Shoulder_{sx}", 0.075, (1.0, 1.0, 1.0), (sx, 0.0, 1.43), mat=m_jacket)
        add_cyl(f"UpperArm_{sx}", 0.056, 0.30, (sx * 1.08, 0.0, 1.28), (0.04, arm_rot, 0), 14, m_jacket)
        add_cyl(f"ForeArm_{sx}", 0.048, 0.28, (sx * 1.15, -0.05, 1.02), (0.26, arm_rot * 0.5, 0), 14, m_jacket)
        add_sphere(f"Hand_{sx}", 0.042, (0.85, 1.15, 0.95), (sx * 1.16, -0.10, 0.87), mat=m_skin)

    # Cuello, cabeza proporcionada, rasgos sutiles y cabello estilizado
    add_cyl("Neck", 0.052, 0.12, (0, 0.0, 1.54), seg=14, mat=m_skin)
    add_sphere("Head", 0.112, (0.88, 0.96, 1.12), (0, -0.01, 1.68), mat=m_skin)
    add_box("Jaw", (0.13, 0.13, 0.09), (0, -0.02, 1.61), mat=m_skin, bevel=0.032)
    add_box("Nose", (0.024, 0.038, 0.045), (0, -0.115, 1.665), (0.25, 0, 0), mat=m_skin, bevel=0.006)
    add_sphere("EyeL", 0.012, (1, 0.7, 0.8), (-0.038, -0.102, 1.69), mat=m_eye)
    add_sphere("EyeR", 0.012, (1, 0.7, 0.8), (0.038, -0.102, 1.69), mat=m_eye)
    add_box("BrowL", (0.038, 0.015, 0.010), (-0.038, -0.108, 1.712), (0, 0, 0.08), mat=m_hair)
    add_box("BrowR", (0.038, 0.015, 0.010), (0.038, -0.108, 1.712), (0, 0, -0.08), mat=m_hair)

    # Cabello castaño oscuro despeinado
    add_sphere("HairCap", 0.120, (0.94, 1.02, 0.95), (0, 0.012, 1.73), mat=m_hair)
    add_box("HairFringeL", (0.08, 0.05, 0.05), (-0.05, -0.085, 1.76), (0.2, 0.15, 0.3), mat=m_hair, bevel=0.015)
    add_box("HairFringeR", (0.09, 0.05, 0.048), (0.04, -0.092, 1.765), (0.18, -0.12, -0.22), mat=m_hair, bevel=0.015)
    add_box("HairBack", (0.17, 0.09, 0.13), (0, 0.07, 1.67), mat=m_hair, bevel=0.03)

    path = os.path.join(OUT_DIR, "mateo_character.glb")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"[Alpha Assets v0.4.0] Exportado Mateo Reyes: {path}")


if __name__ == "__main__":
    build_mateo()
