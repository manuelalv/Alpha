"""
Alpha v0.5.0 — Genera assets interactivos separados (puertas con pivote en bisagra,
casilleros con puerta animable y modelos 3D dedicados para la pantalla de Inspección RE4):
  - locker_frame.glb + locker_door.glb (pivote en bisagra izquierda para abrir/forcejear!)
  - door_frame.glb + door_leaf.glb (pivote en bisagra izquierda para abrir interiores o traquetear!)
  - inspect_flashlight.glb (linterna táctica 3D detallada para inspección 360°)
  - inspect_slip407.glb (talón de ingreso #407 3D con reverso oculto para inspección 360°)
"""
import math
import os
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "models"))
TEX_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "textures"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_color, roughness=0.78, metallic=0.1, emission=None, emission_strength=0.0, tex_file=None):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if tex_file:
            tex_path = os.path.join(TEX_DIR, tex_file)
            if os.path.exists(tex_path):
                tex_node = nt.nodes.new("ShaderNodeTexImage")
                tex_node.image = bpy.data.images.load(tex_path)
                mix_node = nt.nodes.new("ShaderNodeMix")
                mix_node.data_type = "RGBA"
                mix_node.blend_type = "MULTIPLY"
                mix_node.inputs["Factor"].default_value = 0.78
                mix_node.inputs["A"].default_value = (*base_color, 1.0)
                nt.links.new(tex_node.outputs["Color"], mix_node.inputs["B"])
                nt.links.new(mix_node.outputs["Result"], bsdf.inputs["Base Color"])
        if emission is not None and emission_strength > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(name, size, loc=(0, 0, 0), rot=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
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


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"[Alpha Interactive] Exportado: {path}")


def build_locker_parts():
    # 1. Cuerpo hueco del casillero (con estantes interiores reales)
    clear_scene()
    m_body = make_mat("LockerRust", (0.56, 0.60, 0.54), roughness=0.84, metallic=0.55, tex_file="rusted_metal_albedo.png")
    m_in = make_mat("LockerDarkIn", (0.08, 0.08, 0.07), roughness=0.95, metallic=0.25)
    m_rust = make_mat("LockerRustBot", (0.34, 0.15, 0.08), roughness=0.92, metallic=0.35)

    add_box("Back", (0.60, 0.04, 1.96), (0, 0.24, 1.04), mat=m_body)
    add_box("SideL", (0.04, 0.50, 1.96), (-0.28, 0.0, 1.04), mat=m_body)
    add_box("SideR", (0.04, 0.50, 1.96), (0.28, 0.0, 1.04), mat=m_body)
    add_box("Top", (0.60, 0.52, 0.05), (0, 0.0, 2.02), mat=m_body)
    add_box("Bottom", (0.56, 0.48, 0.05), (0, 0.0, 0.08), mat=m_in)
    add_box("ShelfTop", (0.52, 0.44, 0.028), (0, 0.01, 1.50), mat=m_in)
    add_box("ShelfMid", (0.52, 0.44, 0.028), (0, 0.01, 0.96), mat=m_in)
    add_box("BasePlinth", (0.62, 0.54, 0.08), (0, 0.0, 0.04), mat=m_rust)
    export_glb("locker_frame.glb")

    # 2. Puerta del casillero con pivote EXACTO en bisagra izquierda (X=0, Y=0)
    clear_scene()
    m_body = make_mat("LockerDoorRust", (0.58, 0.62, 0.56), roughness=0.82, metallic=0.55, tex_file="rusted_metal_albedo.png")
    m_dark = make_mat("LockerVent", (0.09, 0.08, 0.07), roughness=0.88, metallic=0.45)
    m_rust = make_mat("LockerDoorRustBot", (0.34, 0.15, 0.08), roughness=0.92, metallic=0.35)

    add_box("DoorLeaf", (0.52, 0.032, 1.88), (0.26, 0.0, 1.04), mat=m_body)
    add_box("RustStrip", (0.52, 0.036, 0.24), (0.26, 0.0, 0.24), mat=m_rust)
    for i in range(5):
        add_box(f"Vent_{i}", (0.30, 0.040, 0.022), (0.26, -0.004, 1.62 + i * 0.048), mat=m_dark)
    add_box("Handle", (0.038, 0.055, 0.15), (0.45, -0.032, 1.06), mat=m_dark)
    export_glb("locker_door.glb")


def build_door_parts():
    # 1. Marco de puerta de hospital (hueco caminable)
    clear_scene()
    m_frame = make_mat("DoorFrame", (0.16, 0.17, 0.16), roughness=0.82, metallic=0.62)
    add_box("FrameL", (0.11, 0.28, 2.30), (-0.60, 0, 1.15), mat=m_frame)
    add_box("FrameR", (0.11, 0.28, 2.30), (0.60, 0, 1.15), mat=m_frame)
    add_box("FrameTop", (1.32, 0.28, 0.14), (0, 0, 2.30), mat=m_frame)
    export_glb("door_frame.glb")

    # 2. Hoja de puerta con pivote EXACTO en la bisagra izquierda (X=0, Y=0)
    clear_scene()
    m_door = make_mat("DoorLeafMat", (0.54, 0.58, 0.52), roughness=0.78, metallic=0.22, tex_file="rusted_metal_albedo.png")
    m_frame = make_mat("DoorTrim", (0.16, 0.17, 0.16), roughness=0.80, metallic=0.62)
    m_glass = make_mat("DoorGlass", (0.14, 0.20, 0.18), roughness=0.20, metallic=0.12)
    m_steel = make_mat("DoorSteel", (0.44, 0.42, 0.38), roughness=0.45, metallic=0.85)

    add_box("Slab", (1.08, 0.075, 2.20), (0.54, 0, 1.10), mat=m_door)
    add_box("KickPlate", (1.04, 0.084, 0.36), (0.54, 0, 0.20), mat=m_steel)
    add_box("WinFrame", (0.46, 0.092, 0.48), (0.54, 0, 1.64), mat=m_frame)
    add_box("WinGlass", (0.38, 0.086, 0.40), (0.54, 0, 1.64), mat=m_glass)
    add_box("WinCrossV", (0.02, 0.090, 0.40), (0.54, 0, 1.64), mat=m_frame)
    add_box("WinCrossH", (0.38, 0.090, 0.02), (0.54, 0, 1.64), mat=m_frame)
    # Manija metálica y barra antipánico
    add_box("PushBar", (0.72, 0.055, 0.06), (0.54, -0.07, 1.02), mat=m_steel)
    add_box("HandleBack", (0.14, 0.05, 0.03), (0.94, 0.065, 1.02), mat=m_steel)
    export_glb("door_leaf.glb")


def build_inspect_items():
    # 1. Linterna táctica 3D detallada para inspección RE4
    clear_scene()
    m_body = make_mat("FlashBody", (0.16, 0.17, 0.16), roughness=0.48, metallic=0.78)
    m_grip = make_mat("FlashGrip", (0.09, 0.09, 0.09), roughness=0.88, metallic=0.15)
    m_btn = make_mat("FlashBtn", (0.62, 0.16, 0.12), roughness=0.42, metallic=0.2)
    m_lens = make_mat("FlashLens", (0.98, 0.94, 0.80), roughness=0.1, emission=(0.95, 0.90, 0.72), emission_strength=1.2)

    add_cyl("Tube", 0.035, 0.28, (0, 0, 0), (0, math.pi / 2, 0), 20, m_body)
    add_cyl("Grip", 0.038, 0.14, (-0.03, 0, 0), (0, math.pi / 2, 0), 20, m_grip)
    add_cyl("Head", 0.055, 0.08, (0.16, 0, 0), (0, math.pi / 2, 0), 22, m_body)
    add_cyl("Lens", 0.048, 0.012, (0.202, 0, 0), (0, math.pi / 2, 0), 22, m_lens)
    add_box("Switch", (0.042, 0.018, 0.022), (0.06, 0, 0.042), mat=m_btn)
    export_glb("inspect_flashlight.glb")

    # 2. Talón de Ingreso #407 3D (con sello rojo por un lado y mancha de ceniza al reverso)
    clear_scene()
    m_paper = make_mat("SlipPaper", (0.82, 0.77, 0.66), roughness=0.88)
    m_red = make_mat("SlipRed", (0.64, 0.13, 0.11), roughness=0.65)
    m_ink = make_mat("SlipInk", (0.18, 0.16, 0.14), roughness=0.82)
    add_box("Card", (0.28, 0.008, 0.36), (0, 0, 0), mat=m_paper)
    add_box("HeaderBar", (0.22, 0.010, 0.045), (0, -0.002, 0.125), mat=m_red)
    for i in range(5):
        add_box(f"Line_{i}", (0.20, 0.010, 0.012), (0, -0.002, 0.05 - i * 0.038), mat=m_ink)
    # Sello oculto en el reverso ("M.R. — 03:17")
    add_box("BackStamp", (0.14, 0.010, 0.06), (0, 0.003, -0.02), (0, 0.18, 0), m_red)
    export_glb("inspect_slip407.glb")


if __name__ == "__main__":
    build_locker_parts()
    build_door_parts()
    build_inspect_items()
    print("[Alpha v0.5.0] Todos los assets interactivos y de inspección generados.")
