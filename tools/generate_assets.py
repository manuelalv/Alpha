"""
Alpha — Generador procedural de modelos 3D en Blender 4.0 (exporta .glb).
Ejecutar con: blender --background --python tools/generate_assets.py
"""
import math
import os
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "models"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_color, roughness=0.75, metallic=0.1, emission=None, emission_strength=0.0):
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


def add_box(name, size, location=(0, 0, 0), rotation=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cylinder(name, radius, depth, location=(0, 0, 0), rotation=(0, 0, 0), vertices=16, mat=None):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth, location=location, rotation=rotation
    )
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"[Alpha Assets] Exportado: {path}")


def build_rusty_locker():
    clear_scene()
    m_body = make_mat("LockerRust", (0.20, 0.22, 0.19), roughness=0.82, metallic=0.55)
    m_dark = make_mat("LockerDark", (0.08, 0.07, 0.06), roughness=0.9, metallic=0.3)
    m_rust = make_mat("RustAccent", (0.28, 0.14, 0.08), roughness=0.92, metallic=0.35)

    # Cuerpo principal
    add_box("LockerBody", (0.58, 0.50, 2.0), (0, 0, 1.0), mat=m_body)
    # Base / zócalo
    add_box("LockerBase", (0.60, 0.52, 0.08), (0, 0, 0.04), mat=m_dark)
    # Marco frontal / puerta ligeramente en relieve
    add_box("LockerDoor", (0.52, 0.03, 1.84), (0, -0.26, 1.02), mat=m_body)
    # Franja oxidada inferior
    add_box("LockerRustStrip", (0.53, 0.035, 0.28), (0, -0.26, 0.24), mat=m_rust)
    # Rejillas de ventilación superiores
    for i in range(4):
        add_box(f"Vent_{i}", (0.34, 0.04, 0.028), (0, -0.265, 1.66 + i * 0.055), mat=m_dark)
    # Manija
    add_box("Handle", (0.04, 0.06, 0.14), (0.18, -0.29, 1.05), mat=m_dark)
    export_glb("rusty_locker.glb")


def build_chainlink_fence():
    clear_scene()
    m_iron = make_mat("RustyIron", (0.22, 0.17, 0.13), roughness=0.80, metallic=0.72)
    m_wire = make_mat("ChainWire", (0.30, 0.26, 0.22), roughness=0.68, metallic=0.80)

    # Postes verticales y rieles
    width = 2.6
    height = 2.6
    add_cylinder("PostL", 0.045, height, (-width / 2, 0, height / 2), vertices=10, mat=m_iron)
    add_cylinder("PostR", 0.045, height, (width / 2, 0, height / 2), vertices=10, mat=m_iron)
    add_cylinder("RailTop", 0.032, width, (0, 0, height - 0.06), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_iron)
    add_cylinder("RailMid", 0.024, width, (0, 0, height / 2), rotation=(0, math.pi / 2, 0), vertices=8, mat=m_iron)
    add_cylinder("RailBot", 0.032, width, (0, 0, 0.10), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_iron)

    # Malla romboidal simplificada para móvil (pocos vértices, buena silueta)
    step = 0.26
    idx = 0
    x = -width / 2 + 0.14
    while x < width / 2 - 0.08:
        add_box(f"WireV_{idx}", (0.012, 0.012, height - 0.18), (x, 0, height / 2), mat=m_wire)
        idx += 1
        x += step
    z = 0.26
    while z < height - 0.12:
        add_box(f"WireH_{idx}", (width - 0.08, 0.012, 0.012), (0, 0, z), mat=m_wire)
        idx += 1
        z += step

    export_glb("chainlink_fence.glb")


def build_old_barrel():
    clear_scene()
    m_barrel = make_mat("BarrelRust", (0.29, 0.14, 0.09), roughness=0.86, metallic=0.58)
    m_rib = make_mat("BarrelDark", (0.16, 0.09, 0.06), roughness=0.90, metallic=0.50)

    add_cylinder("BarrelBody", 0.30, 0.92, (0, 0, 0.46), vertices=18, mat=m_barrel)
    for z in (0.03, 0.30, 0.62, 0.89):
        add_cylinder(f"Rib_{int(z*100)}", 0.318, 0.04, (0, 0, z), vertices=18, mat=m_rib)
    # Tapón superior
    add_cylinder("Cap", 0.04, 0.03, (0.14, 0.08, 0.93), vertices=10, mat=m_rib)
    export_glb("old_barrel.glb")


def build_pocket_radio():
    clear_scene()
    m_case = make_mat("RadioCase", (0.25, 0.23, 0.18), roughness=0.78, metallic=0.15)
    m_grille = make_mat("RadioGrille", (0.09, 0.09, 0.08), roughness=0.92, metallic=0.25)
    m_dial = make_mat("RadioDial", (0.68, 0.56, 0.30), roughness=0.45, metallic=0.05, emission=(0.7, 0.5, 0.18), emission_strength=0.6)
    m_metal = make_mat("RadioMetal", (0.55, 0.55, 0.52), roughness=0.35, metallic=0.9)

    add_box("Case", (0.34, 0.12, 0.21), (0, 0, 0.105), mat=m_case)
    # Rejilla del altavoz
    add_box("Speaker", (0.17, 0.02, 0.14), (-0.06, -0.062, 0.105), mat=m_grille)
    # Dial iluminado tenue
    add_box("Dial", (0.10, 0.018, 0.05), (0.09, -0.062, 0.14), mat=m_dial)
    # Perillas
    add_cylinder("Knob1", 0.022, 0.03, (0.065, -0.072, 0.075), rotation=(math.pi / 2, 0, 0), vertices=12, mat=m_metal)
    add_cylinder("Knob2", 0.018, 0.03, (0.125, -0.072, 0.075), rotation=(math.pi / 2, 0, 0), vertices=12, mat=m_metal)
    # Antena
    add_cylinder("Antenna", 0.006, 0.34, (0.11, 0.01, 0.34), rotation=(0, -0.18, 0), vertices=8, mat=m_metal)
    export_glb("pocket_radio.glb")


def build_hospital_door():
    clear_scene()
    m_frame = make_mat("DoorFrame", (0.14, 0.15, 0.14), roughness=0.82, metallic=0.6)
    m_door = make_mat("DoorPaint", (0.28, 0.30, 0.26), roughness=0.78, metallic=0.25)
    m_glass = make_mat("DoorGlass", (0.16, 0.22, 0.20), roughness=0.25, metallic=0.1)
    m_metal = make_mat("DoorMetal", (0.36, 0.32, 0.28), roughness=0.5, metallic=0.8)

    # Marco
    add_box("FrameL", (0.10, 0.22, 2.25), (-0.58, 0, 1.125), mat=m_frame)
    add_box("FrameR", (0.10, 0.22, 2.25), (0.58, 0, 1.125), mat=m_frame)
    add_box("FrameTop", (1.26, 0.22, 0.12), (0, 0, 2.25), mat=m_frame)
    # Hoja
    add_box("DoorSlab", (1.06, 0.07, 2.16), (0, 0, 1.08), mat=m_door)
    # Ventanilla superior
    add_box("Window", (0.44, 0.082, 0.42), (0, 0, 1.62), mat=m_glass)
    # Barra metálica / manija
    add_box("PushBar", (0.72, 0.05, 0.06), (0, -0.065, 1.02), mat=m_metal)
    export_glb("hospital_door.glb")


def build_key_item():
    clear_scene()
    m_brass = make_mat(
        "OldBrass", (0.78, 0.62, 0.26), roughness=0.35, metallic=0.88,
        emission=(0.85, 0.62, 0.20), emission_strength=0.35
    )
    add_cylinder("Bow", 0.09, 0.025, (0, 0, 0.22), rotation=(math.pi / 2, 0, 0), vertices=14, mat=m_brass)
    add_box("Shaft", (0.032, 0.024, 0.26), (0, 0, 0.04), mat=m_brass)
    add_box("Tooth1", (0.08, 0.024, 0.035), (0.04, 0, -0.05), mat=m_brass)
    add_box("Tooth2", (0.06, 0.024, 0.030), (0.03, 0, 0.01), mat=m_brass)
    export_glb("key_item.glb")


def build_fluorescent_fixture():
    clear_scene()
    m_housing = make_mat("Housing", (0.18, 0.19, 0.17), roughness=0.75, metallic=0.65)
    m_tube = make_mat(
        "TubeGlow", (0.86, 0.92, 0.76), roughness=0.2, metallic=0.0,
        emission=(0.84, 0.92, 0.72), emission_strength=2.2
    )
    add_box("HousingBox", (1.45, 0.22, 0.09), (0, 0, 0.045), mat=m_housing)
    add_cylinder("Tube1", 0.022, 1.32, (0, -0.05, -0.02), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_tube)
    add_cylinder("Tube2", 0.022, 1.32, (0, 0.05, -0.02), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_tube)
    export_glb("fluorescent_fixture.glb")


def build_stalker_entity():
    """Silueta humanoide retorcida estilo Silent Hill para patrullar en la niebla."""
    clear_scene()
    m_flesh = make_mat("EntitySkin", (0.26, 0.22, 0.20), roughness=0.88, metallic=0.05)
    m_coat = make_mat("EntityCoat", (0.11, 0.09, 0.08), roughness=0.95, metallic=0.02)
    m_eye = make_mat("EntityEye", (0.65, 0.14, 0.10), roughness=0.3, emission=(0.75, 0.12, 0.08), emission_strength=1.4)

    # Piernas largas y ligeramente flexionadas
    add_cylinder("LegL", 0.085, 0.95, (-0.13, 0.02, 0.48), rotation=(0.06, 0, 0.04), vertices=10, mat=m_coat)
    add_cylinder("LegR", 0.085, 0.95, (0.13, -0.02, 0.48), rotation=(-0.05, 0, -0.04), vertices=10, mat=m_coat)
    # Torso encorvado
    add_box("Torso", (0.44, 0.26, 0.78), (0, 0.04, 1.28), rotation=(0.14, 0, 0), mat=m_coat)
    # Cabeza inclinada inquietantemente
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=10, radius=0.145, location=(0.03, 0.12, 1.82))
    head = bpy.context.active_object
    head.name = "Head"
    head.scale = (0.9, 1.05, 1.15)
    head.rotation_euler = (0.18, 0.28, 0.0)
    head.data.materials.append(m_flesh)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    # Dos puntos de luz tenues en los ojos
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.018, location=(-0.025, 0.25, 1.84))
    e1 = bpy.context.active_object
    e1.data.materials.append(m_eye)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.018, location=(0.065, 0.245, 1.82))
    e2 = bpy.context.active_object
    e2.data.materials.append(m_eye)

    # Brazos exageradamente largos
    add_cylinder("ArmL", 0.055, 1.05, (-0.30, 0.10, 1.12), rotation=(0.22, 0, 0.14), vertices=8, mat=m_flesh)
    add_cylinder("ArmR", 0.055, 1.05, (0.31, 0.12, 1.10), rotation=(0.28, 0, -0.16), vertices=8, mat=m_flesh)

    export_glb("stalker_entity.glb")


if __name__ == "__main__":
    build_rusty_locker()
    build_chainlink_fence()
    build_old_barrel()
    build_pocket_radio()
    build_hospital_door()
    build_key_item()
    build_fluorescent_fixture()
    build_stalker_entity()
    print("[Alpha Assets] Todos los modelos 3D generados con éxito.")
