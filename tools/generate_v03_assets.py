"""
Alpha v0.3.0 — Generador de modelos 3D en Blender 4.0 (exporta .glb con texturas PBR).
Incluye props del dormitorio de la cinemática inicial + arquitectura detallada del Sanatorio Santa Clara:
  Hospital / Sanatorio:
    - rusty_locker.glb, hospital_door.glb, chainlink_fence.glb, fluorescent_fixture.glb
    - old_barrel.glb, pocket_radio.glb, key_item.glb, wheelchair.glb
    - hospital_gurney.glb, wooden_desk.glb, wall_pipes.glb
    - wall_pillar.glb [NUEVO], ceiling_beam.glb [NUEVO]
  Dormitorio (Cinemática inicial):
    - bedroom_bed.glb [NUEVO], nightstand.glb [NUEVO], bedroom_window.glb [NUEVO]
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


def add_box(name, size, location=(0, 0, 0), rotation=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cylinder(name, radius, depth, location=(0, 0, 0), rotation=(0, 0, 0), vertices=14, mat=None):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth, location=location, rotation=rotation
    )
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_torus(name, major_r, minor_r, location=(0, 0, 0), rotation=(0, 0, 0), major_seg=20, minor_seg=8, mat=None):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major_r, minor_radius=minor_r,
        major_segments=major_seg, minor_segments=minor_seg,
        location=location, rotation=rotation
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


def build_bedroom_bed():
    """Cama de Mateo para la cinemática inicial al despertar."""
    clear_scene()
    m_wood = make_mat("BedWood", (0.20, 0.14, 0.10), roughness=0.82, metallic=0.04)
    m_sheet = make_mat("Sheet", (0.52, 0.53, 0.50), roughness=0.92, metallic=0.0)
    m_blanket = make_mat("Blanket", (0.18, 0.21, 0.20), roughness=0.95, metallic=0.0)
    m_pillow = make_mat("Pillow", (0.66, 0.65, 0.60), roughness=0.90, metallic=0.0)

    # Estructura de madera y cabecera
    add_box("BaseFrame", (1.42, 2.08, 0.24), (0, 0, 0.26), mat=m_wood)
    add_box("Headboard", (1.46, 0.08, 1.08), (0, 1.02, 0.58), mat=m_wood)
    add_box("Footboard", (1.46, 0.07, 0.52), (0, -1.02, 0.30), mat=m_wood)
    for lx in (-0.68, 0.68):
        for ly in (-1.0, 1.0):
            add_box(f"Leg_{lx}_{ly}", (0.08, 0.08, 0.24), (lx, ly, 0.12), mat=m_wood)
    # Colchón + sábana + cobija desordenada
    add_box("Mattress", (1.34, 1.96, 0.24), (0, 0, 0.48), mat=m_sheet)
    add_box("BlanketMain", (1.38, 1.32, 0.10), (0, -0.32, 0.58), rotation=(0.02, 0.01, 0.03), mat=m_blanket)
    add_box("BlanketFold", (1.36, 0.26, 0.08), (0, 0.28, 0.62), rotation=(0.08, 0, -0.02), mat=m_blanket)
    # Almohadas
    add_box("PillowL", (0.56, 0.34, 0.13), (-0.32, 0.74, 0.66), rotation=(-0.12, 0, 0.05), mat=m_pillow)
    add_box("PillowR", (0.56, 0.34, 0.12), (0.34, 0.72, 0.65), rotation=(-0.08, 0, -0.08), mat=m_pillow)
    export_glb("bedroom_bed.glb")


def build_nightstand():
    """Mesa de noche con reloj detenido (03:17) y el sobre manchado de ceniza #407."""
    clear_scene()
    m_wood = make_mat("NightWood", (0.22, 0.15, 0.10), roughness=0.84, metallic=0.04)
    m_dark = make_mat("NightDark", (0.11, 0.09, 0.08), roughness=0.85, metallic=0.15)
    m_clock_glow = make_mat("ClockLED", (0.95, 0.16, 0.12), roughness=0.25, emission=(0.98, 0.15, 0.10), emission_strength=2.6)
    m_env = make_mat("Envelope", (0.76, 0.71, 0.60), roughness=0.86, metallic=0.0)
    m_seal = make_mat("RedSeal", (0.60, 0.10, 0.09), roughness=0.65, metallic=0.05)

    add_box("Body", (0.52, 0.44, 0.56), (0, 0, 0.32), mat=m_wood)
    add_box("Top", (0.56, 0.48, 0.04), (0, 0, 0.61), mat=m_wood)
    add_box("Drawer", (0.46, 0.03, 0.16), (0, -0.225, 0.47), mat=m_dark)
    add_box("Knob", (0.08, 0.03, 0.02), (0, -0.245, 0.47), mat=m_env)
    # Despertador digital detenido en rojo tenue
    add_box("ClockCase", (0.16, 0.09, 0.08), (-0.14, 0.04, 0.67), rotation=(0, 0, 0.25), mat=m_dark)
    add_box("ClockFace", (0.12, 0.015, 0.042), (-0.128, -0.003, 0.675), rotation=(0, 0, 0.25), mat=m_clock_glow)
    # Sobre manchado de ceniza con sello rojo (#407)
    add_box("LetterEnv", (0.21, 0.14, 0.012), (0.11, -0.05, 0.636), rotation=(0, 0, -0.22), mat=m_env)
    add_box("LetterStamp", (0.045, 0.032, 0.014), (0.13, -0.06, 0.638), rotation=(0, 0, -0.22), mat=m_seal)
    export_glb("nightstand.glb")


def build_bedroom_window():
    """Ventana del dormitorio envuelta en niebla blanca-grisácea con cortinas."""
    clear_scene()
    m_frame = make_mat("WinFrame", (0.20, 0.19, 0.17), roughness=0.86, metallic=0.05)
    m_curtain = make_mat("Curtain", (0.34, 0.33, 0.29), roughness=0.94, metallic=0.0)
    m_fog_pane = make_mat(
        "FogGlowPane", (0.64, 0.68, 0.66), roughness=0.45,
        emission=(0.56, 0.60, 0.58), emission_strength=1.55
    )

    # Panel de niebla luminosa detrás del vidrio
    add_box("FogBackdrop", (1.62, 0.04, 1.72), (0, 0.08, 0), mat=m_fog_pane)
    # Marco y parteluces
    add_box("FrameTop", (1.76, 0.16, 0.10), (0, 0, 0.88), mat=m_frame)
    add_box("FrameBot", (1.84, 0.22, 0.10), (0, -0.02, -0.88), mat=m_frame)
    add_box("FrameL", (0.10, 0.16, 1.76), (-0.83, 0, 0), mat=m_frame)
    add_box("FrameR", (0.10, 0.16, 1.76), (0.83, 0, 0), mat=m_frame)
    add_box("MullionV", (0.045, 0.09, 1.66), (0, 0.01, 0), mat=m_frame)
    add_box("MullionH", (1.66, 0.09, 0.045), (0, 0.01, 0.08), mat=m_frame)
    # Barra de cortina y cortinas semiabiertas
    add_cylinder("CurtainRod", 0.018, 2.25, (0, -0.10, 1.00), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_frame)
    add_box("CurtainL", (0.36, 0.08, 2.05), (-0.88, -0.10, -0.02), rotation=(0, 0, 0.05), mat=m_curtain)
    add_box("CurtainR", (0.36, 0.08, 2.05), (0.88, -0.10, -0.02), rotation=(0, 0, -0.05), mat=m_curtain)
    export_glb("bedroom_window.glb")


def build_wall_pillar():
    """Pilastra arquitectónica de concreto + zócalo para dar relieve real al pasillo."""
    clear_scene()
    m_concrete = make_mat("PillarConcrete", (0.50, 0.52, 0.48), roughness=0.90, metallic=0.05, tex_file="rusted_metal_albedo.png")
    m_base = make_mat("PillarBase", (0.14, 0.15, 0.14), roughness=0.82, metallic=0.15)
    add_box("Shaft", (0.32, 0.24, 3.20), (0, 0, 1.60), mat=m_concrete)
    add_box("BasePlinth", (0.38, 0.30, 0.22), (0, 0, 0.11), mat=m_base)
    add_box("CapTrim", (0.38, 0.30, 0.16), (0, 0, 3.12), mat=m_base)
    export_glb("wall_pillar.glb")


def build_ceiling_beam():
    """Viga estructural de concreto transversal en el techo del sanatorio."""
    clear_scene()
    m_beam = make_mat("CeilingBeam", (0.36, 0.38, 0.35), roughness=0.92, metallic=0.05, tex_file="rusted_metal_albedo.png")
    m_pipe = make_mat("BeamPipe", (0.30, 0.18, 0.12), roughness=0.78, metallic=0.70)
    add_box("BeamMain", (4.55, 0.28, 0.30), (0, 0, 0), mat=m_beam)
    add_cylinder("PipeAcross", 0.032, 4.5, (0, 0.18, -0.06), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_pipe)
    export_glb("ceiling_beam.glb")


if __name__ == "__main__":
    build_bedroom_bed()
    build_nightstand()
    build_bedroom_window()
    build_wall_pillar()
    build_ceiling_beam()
    print("[Alpha Assets v0.3.0] Nuevos modelos de dormitorio y arquitectura generados.")
