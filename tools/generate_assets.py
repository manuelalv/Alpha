"""
Alpha v0.2.0 — Generador mejorado de modelos 3D en Blender 4.0 (exporta .glb con texturas PBR).
Incluye 8 modelos rediseñados con mayor detalle + 4 nuevos props clínicos y arquitectónicos:
  - rusty_locker.glb (puerta entreabierta, marco hundido, estante interior, óxido)
  - hospital_door.glb (paneles biselados, ventanilla con rejilla, kickplate, barra antipánico)
  - chainlink_fence.glb (malla romboidal diagonal real + alambre de púas + candado)
  - fluorescent_fixture.glb (varillas colgantes, carcasa biselada, tubos gemelos)
  - old_barrel.glb (aros marcados, tapa hundida, franja industrial)
  - pocket_radio.glb (radio transistor 80s con dial, rejilla, asa y antena inclinada)
  - key_item.glb (llave antigua de pabellón en latón con argolla y etiqueta)
  - stalker_entity.glb ("El Vigía": asimétrico, camisa desgarrada, cabeza vendada, abrazadera)
  - wheelchair.glb [NUEVO] (silla de ruedas clínica oxidada)
  - hospital_gurney.glb [NUEVO] (camilla hospitalaria con ruedas y colchón manchado)
  - wooden_desk.glb [NUEVO] (escritorio de recepción/archivos con cajones y expedientes)
  - wall_pipes.glb [NUEVO] (tuberías oxidadas y caja de registro para paredes)

Ejecutar con: blender --background --python tools/generate_assets.py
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
                mix_node.inputs["Factor"].default_value = 0.75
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


def build_rusty_locker():
    clear_scene()
    m_body = make_mat("LockerRust", (0.58, 0.62, 0.56), roughness=0.84, metallic=0.55, tex_file="rusted_metal_albedo.png")
    m_inside = make_mat("LockerInside", (0.07, 0.07, 0.06), roughness=0.95, metallic=0.25)
    m_dark = make_mat("LockerDark", (0.10, 0.09, 0.08), roughness=0.88, metallic=0.45)
    m_rust = make_mat("RustAccent", (0.34, 0.15, 0.08), roughness=0.92, metallic=0.35)

    # Carcasa hueca (espalda, lados, techo, piso y estante)
    add_box("Back", (0.58, 0.04, 1.94), (0, 0.23, 1.03), mat=m_body)
    add_box("SideL", (0.04, 0.48, 1.94), (-0.27, 0.01, 1.03), mat=m_body)
    add_box("SideR", (0.04, 0.48, 1.94), (0.27, 0.01, 1.03), mat=m_body)
    add_box("Top", (0.58, 0.50, 0.05), (0, 0, 2.00), mat=m_body)
    add_box("Bottom", (0.58, 0.50, 0.05), (0, 0, 0.08), mat=m_inside)
    add_box("Shelf", (0.50, 0.42, 0.03), (0, 0.02, 1.48), mat=m_inside)
    # Zócalo oxidado
    add_box("Base", (0.60, 0.52, 0.08), (0, 0, 0.04), mat=m_rust)
    # Puerta ligeramente entreabierta (rotada desde bisagra izquierda)
    door_angle = -0.16
    cx, cy = -0.25, -0.24
    dx, dy = 0.25 * math.cos(door_angle), 0.25 * math.sin(door_angle)
    add_box("Door", (0.50, 0.032, 1.84), (cx + dx, cy + dy, 1.04), rotation=(0, 0, door_angle), mat=m_body)
    # Rejillas de ventilación y portatarjetas en la puerta
    for i in range(5):
        vx = cx + 0.25 * math.cos(door_angle)
        vy = cy + 0.25 * math.sin(door_angle) - 0.018
        add_box(f"Vent_{i}", (0.30, 0.025, 0.022), (vx, vy, 1.62 + i * 0.048), rotation=(0, 0, door_angle), mat=m_dark)
    # Manija y aldaba de candado
    hx = cx + 0.44 * math.cos(door_angle)
    hy = cy + 0.44 * math.sin(door_angle) - 0.03
    add_box("Handle", (0.035, 0.05, 0.14), (hx, hy, 1.06), rotation=(0, 0, door_angle), mat=m_dark)
    add_box("RustBase", (0.50, 0.036, 0.24), (cx + dx, cy + dy, 0.24), rotation=(0, 0, door_angle), mat=m_rust)

    export_glb("rusty_locker.glb")


def build_chainlink_fence():
    clear_scene()
    m_iron = make_mat("RustyIron", (0.48, 0.36, 0.28), roughness=0.82, metallic=0.72, tex_file="rusted_metal_albedo.png")
    m_wire = make_mat("ChainWire", (0.34, 0.29, 0.24), roughness=0.68, metallic=0.82)
    m_lock = make_mat("Padlock", (0.52, 0.36, 0.14), roughness=0.55, metallic=0.78)

    width = 2.6
    height = 2.65
    # Postes con base atornillada
    for side, px in (("L", -width / 2), ("R", width / 2)):
        add_cylinder(f"Post_{side}", 0.05, height, (px, 0, height / 2), vertices=12, mat=m_iron)
        add_box(f"PostBase_{side}", (0.18, 0.18, 0.05), (px, 0, 0.025), mat=m_iron)
    # Rieles horizontales
    for name, rz, rad in (("RailTop", height - 0.18, 0.032), ("RailMid", height * 0.48, 0.024), ("RailBot", 0.10, 0.032)):
        add_cylinder(name, rad, width, (0, 0, rz), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_iron)

    # Malla romboidal diagonal real (estética Silent Hill)
    idx = 0
    for offset in [i * 0.26 for i in range(-8, 9)]:
        # Diagonal /
        x_mid = offset
        if abs(x_mid) <= width * 0.48:
            add_box(f"DiagA_{idx}", (0.011, 0.011, 2.25), (x_mid, 0, height * 0.48), rotation=(0, 0.58, 0), mat=m_wire)
            add_box(f"DiagB_{idx}", (0.011, 0.011, 2.25), (x_mid, 0, height * 0.48), rotation=(0, -0.58, 0), mat=m_wire)
            idx += 1

    # Alambre de púas en la parte superior
    for bx in (-0.95, -0.45, 0.05, 0.55, 1.0):
        add_torus(f"Barb_{idx}", 0.11, 0.009, (bx, 0, height - 0.02), rotation=(math.pi / 2, 0.25, 0), major_seg=14, minor_seg=6, mat=m_wire)
        idx += 1

    # Placa central y candado oxidado
    add_box("LockPlate", (0.18, 0.04, 0.28), (0, -0.02, 1.15), mat=m_iron)
    add_box("PadlockBody", (0.09, 0.05, 0.11), (0, -0.05, 1.12), mat=m_lock)
    add_torus("PadlockShackle", 0.035, 0.009, (0, -0.05, 1.19), rotation=(math.pi / 2, 0, 0), major_seg=12, minor_seg=6, mat=m_wire)

    export_glb("chainlink_fence.glb")


def build_old_barrel():
    clear_scene()
    m_barrel = make_mat("BarrelRust", (0.62, 0.34, 0.22), roughness=0.86, metallic=0.58, tex_file="rusted_metal_albedo.png")
    m_rib = make_mat("BarrelDark", (0.16, 0.09, 0.06), roughness=0.90, metallic=0.52)
    m_band = make_mat("HazardBand", (0.45, 0.34, 0.12), roughness=0.88, metallic=0.25)

    add_cylinder("BarrelBody", 0.30, 0.92, (0, 0, 0.46), vertices=20, mat=m_barrel)
    add_cylinder("CenterBand", 0.304, 0.16, (0, 0, 0.50), vertices=20, mat=m_band)
    for z in (0.03, 0.30, 0.62, 0.89):
        add_torus(f"Rib_{int(z*100)}", 0.306, 0.018, (0, 0, z), major_seg=20, minor_seg=8, mat=m_rib)
    # Tapones superiores
    add_cylinder("CapBig", 0.042, 0.03, (0.14, 0.08, 0.93), vertices=12, mat=m_rib)
    add_cylinder("CapSmall", 0.022, 0.025, (-0.15, -0.06, 0.925), vertices=10, mat=m_rib)
    export_glb("old_barrel.glb")


def build_pocket_radio():
    clear_scene()
    m_case = make_mat("RadioCase", (0.28, 0.25, 0.20), roughness=0.76, metallic=0.18)
    m_grille = make_mat("RadioGrille", (0.08, 0.08, 0.07), roughness=0.92, metallic=0.30)
    m_dial = make_mat("RadioDial", (0.82, 0.64, 0.28), roughness=0.35, metallic=0.05, emission=(0.88, 0.58, 0.16), emission_strength=1.1)
    m_metal = make_mat("RadioMetal", (0.60, 0.58, 0.54), roughness=0.38, metallic=0.88)

    add_box("Case", (0.36, 0.13, 0.22), (0, 0, 0.11), mat=m_case)
    add_box("Bezel", (0.34, 0.02, 0.19), (0, -0.065, 0.11), mat=m_grille)
    # Rejilla del altavoz con ranuras
    for i in range(5):
        add_box(f"Slit_{i}", (0.15, 0.025, 0.012), (-0.075, -0.072, 0.055 + i * 0.026), mat=m_metal)
    # Dial iluminado con aguja roja
    add_box("Dial", (0.11, 0.02, 0.055), (0.09, -0.070, 0.145), mat=m_dial)
    # Perillas
    add_cylinder("Knob1", 0.024, 0.032, (0.062, -0.082, 0.075), rotation=(math.pi / 2, 0, 0), vertices=14, mat=m_metal)
    add_cylinder("Knob2", 0.018, 0.032, (0.125, -0.082, 0.075), rotation=(math.pi / 2, 0, 0), vertices=14, mat=m_metal)
    # Asa superior metálica
    add_box("HandleTop", (0.28, 0.022, 0.018), (0, 0, 0.265), mat=m_metal)
    add_box("HandleL", (0.018, 0.022, 0.06), (-0.13, 0, 0.235), mat=m_metal)
    add_box("HandleR", (0.018, 0.022, 0.06), (0.13, 0, 0.235), mat=m_metal)
    # Antena telescópica inclinada
    add_cylinder("Antenna", 0.006, 0.40, (0.12, 0.01, 0.37), rotation=(0, -0.22, 0), vertices=8, mat=m_metal)
    export_glb("pocket_radio.glb")


def build_hospital_door():
    clear_scene()
    m_frame = make_mat("DoorFrame", (0.16, 0.17, 0.16), roughness=0.82, metallic=0.62)
    m_door = make_mat("DoorPaint", (0.56, 0.60, 0.54), roughness=0.78, metallic=0.20, tex_file="rusted_metal_albedo.png")
    m_glass = make_mat("DoorGlass", (0.14, 0.20, 0.18), roughness=0.22, metallic=0.12)
    m_steel = make_mat("DoorSteel", (0.42, 0.40, 0.36), roughness=0.48, metallic=0.82)

    # Marco profundo
    add_box("FrameL", (0.11, 0.26, 2.28), (-0.59, 0, 1.14), mat=m_frame)
    add_box("FrameR", (0.11, 0.26, 2.28), (0.59, 0, 1.14), mat=m_frame)
    add_box("FrameTop", (1.30, 0.26, 0.12), (0, 0, 2.26), mat=m_frame)
    # Hoja
    add_box("DoorSlab", (1.06, 0.075, 2.18), (0, 0, 1.09), mat=m_door)
    # Placa metálica inferior (kickplate)
    add_box("KickPlate", (1.02, 0.084, 0.34), (0, 0, 0.19), mat=m_steel)
    # Ventanilla con marco y barrotes internos
    add_box("WindowFrame", (0.48, 0.095, 0.48), (0, 0, 1.64), mat=m_frame)
    add_box("WindowGlass", (0.40, 0.088, 0.40), (0, 0, 1.64), mat=m_glass)
    add_box("WinMullionV", (0.02, 0.092, 0.40), (0, 0, 1.64), mat=m_frame)
    add_box("WinMullionH", (0.40, 0.092, 0.02), (0, 0, 1.64), mat=m_frame)
    # Barra antipánico
    add_box("PushBar", (0.76, 0.055, 0.065), (0, -0.07, 1.02), mat=m_steel)
    add_box("PushMountL", (0.06, 0.07, 0.10), (-0.36, -0.055, 1.02), mat=m_frame)
    add_box("PushMountR", (0.06, 0.07, 0.10), (0.36, -0.055, 1.02), mat=m_frame)
    export_glb("hospital_door.glb")


def build_key_item():
    clear_scene()
    m_brass = make_mat(
        "OldBrass", (0.84, 0.66, 0.28), roughness=0.35, metallic=0.88,
        emission=(0.88, 0.64, 0.20), emission_strength=0.45
    )
    m_tag = make_mat("KeyTag", (0.58, 0.52, 0.40), roughness=0.75, metallic=0.15)
    add_torus("BowRing", 0.085, 0.018, (0, 0, 0.24), rotation=(math.pi / 2, 0, 0), major_seg=16, minor_seg=8, mat=m_brass)
    add_cylinder("Shaft", 0.018, 0.28, (0, 0, 0.04), vertices=12, mat=m_brass)
    add_box("Collar", (0.048, 0.048, 0.022), (0, 0, 0.14), mat=m_brass)
    add_box("Tooth1", (0.085, 0.022, 0.036), (0.042, 0, -0.06), mat=m_brass)
    add_box("Tooth2", (0.060, 0.022, 0.028), (0.030, 0, 0.00), mat=m_brass)
    # Etiqueta clínica colgando
    add_box("Tag", (0.11, 0.014, 0.055), (-0.11, 0.02, 0.29), rotation=(0.15, 0.3, 0.25), mat=m_tag)
    export_glb("key_item.glb")


def build_fluorescent_fixture():
    clear_scene()
    m_housing = make_mat("Housing", (0.20, 0.21, 0.19), roughness=0.76, metallic=0.68)
    m_rod = make_mat("Rod", (0.14, 0.14, 0.13), roughness=0.85, metallic=0.75)
    m_tube = make_mat(
        "TubeGlow", (0.88, 0.94, 0.78), roughness=0.2, metallic=0.0,
        emission=(0.84, 0.92, 0.72), emission_strength=2.4
    )
    # Varillas colgantes del techo
    add_cylinder("RodL", 0.012, 0.24, (-0.52, 0, 0.14), vertices=8, mat=m_rod)
    add_cylinder("RodR", 0.012, 0.24, (0.52, 0, 0.14), vertices=8, mat=m_rod)
    # Carcasa + tapas laterales
    add_box("HousingBox", (1.46, 0.24, 0.08), (0, 0, 0.02), mat=m_housing)
    add_box("CapL", (0.04, 0.26, 0.11), (-0.73, 0, 0.0), mat=m_rod)
    add_box("CapR", (0.04, 0.26, 0.11), (0.73, 0, 0.0), mat=m_rod)
    # Tubos gemelos
    add_cylinder("Tube1", 0.022, 1.38, (0, -0.055, -0.04), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_tube)
    add_cylinder("Tube2", 0.022, 1.38, (0, 0.055, -0.04), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_tube)
    export_glb("fluorescent_fixture.glb")


def build_stalker_entity():
    """'El Vigía' — Entidad humanoide asimétrica con camisa desgarrada, cabeza vendada y abrazadera."""
    clear_scene()
    m_bandage = make_mat("Bandage", (0.48, 0.44, 0.37), roughness=0.92, metallic=0.02)
    m_coat = make_mat("TatteredCoat", (0.12, 0.11, 0.10), roughness=0.96, metallic=0.04)
    m_rust = make_mat("LegBrace", (0.34, 0.16, 0.09), roughness=0.80, metallic=0.72)
    m_stain = make_mat("DarkStain", (0.24, 0.06, 0.05), roughness=0.85, metallic=0.05)

    # Piernas asimétricas + abrazadera metálica en la pierna derecha
    add_cylinder("LegL", 0.082, 0.96, (-0.14, 0.02, 0.48), rotation=(0.08, 0, 0.05), vertices=10, mat=m_coat)
    add_cylinder("LegR", 0.078, 0.96, (0.14, -0.04, 0.48), rotation=(-0.09, 0, -0.06), vertices=10, mat=m_coat)
    add_torus("BraceTop", 0.095, 0.015, (0.15, -0.03, 0.68), major_seg=12, minor_seg=6, mat=m_rust)
    add_torus("BraceBot", 0.090, 0.015, (0.13, -0.05, 0.30), major_seg=12, minor_seg=6, mat=m_rust)
    add_cylinder("BraceRod", 0.014, 0.42, (0.23, -0.04, 0.49), vertices=8, mat=m_rust)

    # Torso encorvado con correas de camisa de fuerza
    add_box("Torso", (0.46, 0.28, 0.80), (0.02, 0.06, 1.30), rotation=(0.19, 0.08, 0), mat=m_coat)
    add_box("ChestStain", (0.28, 0.295, 0.36), (0.02, 0.07, 1.32), rotation=(0.19, 0.08, 0), mat=m_stain)
    add_box("Strap1", (0.48, 0.30, 0.06), (0.02, 0.06, 1.46), rotation=(0.19, 0.08, 0.12), mat=m_bandage)
    add_box("Strap2", (0.48, 0.30, 0.06), (0.02, 0.06, 1.18), rotation=(0.19, 0.08, -0.10), mat=m_bandage)

    # Cabeza vendada inclinada inquietantemente (sin rostro estilo Silent Hill)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.15, location=(0.06, 0.16, 1.84))
    head = bpy.context.active_object
    head.name = "BandagedHead"
    head.scale = (0.88, 1.04, 1.18)
    head.rotation_euler = (0.24, 0.42, 0.08)
    head.data.materials.append(m_bandage)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    # Venda manchada cruzando la cara
    add_box("FaceBand", (0.26, 0.22, 0.07), (0.06, 0.17, 1.85), rotation=(0.24, 0.42, 0.12), mat=m_stain)

    # Brazos exageradamente largos
    add_cylinder("ArmL", 0.052, 1.12, (-0.31, 0.13, 1.12), rotation=(0.26, 0, 0.16), vertices=8, mat=m_bandage)
    add_cylinder("ArmR", 0.052, 1.15, (0.33, 0.16, 1.08), rotation=(0.34, 0, -0.18), vertices=8, mat=m_bandage)

    export_glb("stalker_entity.glb")


def build_wheelchair():
    """Silla de ruedas clínica oxidada — ícono visual de Silent Hill."""
    clear_scene()
    m_frame = make_mat("ChairFrame", (0.44, 0.40, 0.36), roughness=0.72, metallic=0.78, tex_file="rusted_metal_albedo.png")
    m_seat = make_mat("ChairSeat", (0.16, 0.13, 0.11), roughness=0.92, metallic=0.05)
    m_tire = make_mat("Tire", (0.07, 0.07, 0.07), roughness=0.95, metallic=0.02)

    # Asiento y respaldo
    add_box("Seat", (0.48, 0.46, 0.05), (0, 0, 0.50), mat=m_seat)
    add_box("Backrest", (0.48, 0.05, 0.48), (0, 0.22, 0.76), rotation=(-0.08, 0, 0), mat=m_seat)
    # Bastidores y descansabrazos
    for sx in (-0.25, 0.25):
        add_cylinder(f"PostBack_{sx}", 0.018, 0.56, (sx, 0.23, 0.76), vertices=8, mat=m_frame)
        add_box(f"ArmRest_{sx}", (0.04, 0.42, 0.035), (sx, 0.02, 0.72), mat=m_seat)
        add_cylinder(f"FrontLeg_{sx}", 0.016, 0.44, (sx, -0.22, 0.28), vertices=8, mat=m_frame)
        # Rueda grande trasera + rayos
        wx = sx * 1.18
        add_torus(f"Wheel_{sx}", 0.30, 0.022, (wx, 0.12, 0.32), rotation=(0, math.pi / 2, 0), major_seg=20, minor_seg=8, mat=m_tire)
        for ang in (0.0, math.pi / 4, math.pi / 2, 3 * math.pi / 4):
            add_box(f"Spoke_{sx}_{int(ang*10)}", (0.01, 0.58, 0.01), (wx, 0.12, 0.32), rotation=(ang, 0, 0), mat=m_frame)
        # Ruedita delantera
        add_torus(f"Caster_{sx}", 0.08, 0.018, (sx, -0.24, 0.09), rotation=(0, math.pi / 2, 0), major_seg=12, minor_seg=6, mat=m_tire)
    # Reposapiés
    add_box("Footrest", (0.44, 0.16, 0.025), (0, -0.32, 0.14), mat=m_frame)
    export_glb("wheelchair.glb")


def build_hospital_gurney():
    """Camilla médica oxidada con barandales y colchón desgastado."""
    clear_scene()
    m_frame = make_mat("GurneySteel", (0.50, 0.48, 0.44), roughness=0.72, metallic=0.78, tex_file="rusted_metal_albedo.png")
    m_mattress = make_mat("Mattress", (0.44, 0.42, 0.36), roughness=0.92, metallic=0.02)
    m_stain = make_mat("MattressStain", (0.26, 0.14, 0.10), roughness=0.95, metallic=0.02)
    m_wheel = make_mat("GurneyWheel", (0.08, 0.08, 0.08), roughness=0.90, metallic=0.1)

    # Plataforma y colchón
    add_box("Deck", (0.78, 1.92, 0.06), (0, 0, 0.78), mat=m_frame)
    add_box("Mattress", (0.74, 1.86, 0.11), (0, 0, 0.865), mat=m_mattress)
    add_box("Pillow", (0.52, 0.32, 0.09), (0, 0.70, 0.94), mat=m_mattress)
    add_box("Stain", (0.44, 0.56, 0.01), (0.04, 0.10, 0.922), mat=m_stain)
    # Patas, bandeja inferior y ruedas
    add_box("LowerTray", (0.62, 1.48, 0.03), (0, 0, 0.28), mat=m_frame)
    for lx in (-0.34, 0.34):
        for ly in (-0.82, 0.82):
            add_cylinder(f"Leg_{lx}_{ly}", 0.022, 0.68, (lx, ly, 0.44), vertices=8, mat=m_frame)
            add_cylinder(f"Wheel_{lx}_{ly}", 0.075, 0.035, (lx, ly, 0.08), rotation=(0, math.pi / 2, 0), vertices=12, mat=m_wheel)
    # Barandales laterales
    for sx in (-0.39, 0.39):
        add_cylinder(f"RailTop_{sx}", 0.016, 1.35, (sx, 0, 1.06), rotation=(math.pi / 2, 0, 0), vertices=8, mat=m_frame)
        add_cylinder(f"RailPostA_{sx}", 0.014, 0.28, (sx, -0.60, 0.92), vertices=8, mat=m_frame)
        add_cylinder(f"RailPostB_{sx}", 0.014, 0.28, (sx, 0.60, 0.92), vertices=8, mat=m_frame)
    export_glb("hospital_gurney.glb")


def build_wooden_desk():
    """Escritorio antiguo de recepción/archivos con cajones y expedientes."""
    clear_scene()
    m_wood = make_mat("OldWood", (0.24, 0.17, 0.12), roughness=0.88, metallic=0.05)
    m_dark = make_mat("WoodDark", (0.14, 0.10, 0.07), roughness=0.92, metallic=0.08)
    m_paper = make_mat("Paper", (0.76, 0.72, 0.62), roughness=0.85, metallic=0.0)
    m_folder = make_mat("Folder", (0.52, 0.40, 0.24), roughness=0.88, metallic=0.0)

    # Cubierta y laterales
    add_box("Top", (1.38, 0.72, 0.06), (0, 0, 0.76), mat=m_wood)
    add_box("PedestalR", (0.42, 0.66, 0.72), (0.44, 0, 0.37), mat=m_wood)
    add_box("LegL1", (0.06, 0.06, 0.73), (-0.62, -0.29, 0.365), mat=m_dark)
    add_box("LegL2", (0.06, 0.06, 0.73), (-0.62, 0.29, 0.365), mat=m_dark)
    add_box("BackPanel", (1.28, 0.04, 0.56), (0, 0.30, 0.45), mat=m_dark)
    # 3 cajones con tiradores
    for i, dz in enumerate((0.18, 0.39, 0.60)):
        add_box(f"Drawer_{i}", (0.38, 0.03, 0.17), (0.44, -0.34, dz), mat=m_dark)
        add_box(f"Pull_{i}", (0.10, 0.035, 0.025), (0.44, -0.365, dz), mat=m_folder)
    # Expedientes y papeles sobre el escritorio (narrativa ambiental)
    add_box("Folder1", (0.28, 0.34, 0.018), (-0.22, -0.04, 0.80), rotation=(0, 0, 0.18), mat=m_folder)
    add_box("Paper1", (0.22, 0.28, 0.008), (-0.18, -0.02, 0.813), rotation=(0, 0, 0.25), mat=m_paper)
    add_box("Paper2", (0.22, 0.28, 0.008), (0.26, 0.08, 0.796), rotation=(0, 0, -0.32), mat=m_paper)
    export_glb("wooden_desk.glb")


def build_wall_pipes():
    """Tramo de tuberías oxidadas + caja eléctrica para dar relieve a las paredes."""
    clear_scene()
    m_pipe = make_mat("PipeRust", (0.42, 0.26, 0.18), roughness=0.80, metallic=0.72, tex_file="rusted_metal_albedo.png")
    m_clamp = make_mat("Clamp", (0.15, 0.14, 0.13), roughness=0.85, metallic=0.78)

    add_cylinder("PipeBig", 0.055, 3.6, (0, 0, 2.55), rotation=(0, math.pi / 2, 0), vertices=12, mat=m_pipe)
    add_cylinder("PipeSmall", 0.028, 3.6, (0, 0.02, 2.38), rotation=(0, math.pi / 2, 0), vertices=10, mat=m_pipe)
    for cx in (-1.3, 0.0, 1.3):
        add_box(f"Clamp_{cx}", (0.06, 0.14, 0.30), (cx, 0.04, 2.47), mat=m_clamp)
    # Caja de registro eléctrica
    add_box("JunctionBox", (0.24, 0.12, 0.30), (0.65, 0.03, 1.68), mat=m_clamp)
    add_cylinder("ConduitDown", 0.018, 0.72, (0.65, 0.02, 2.15), vertices=8, mat=m_pipe)
    export_glb("wall_pipes.glb")


if __name__ == "__main__":
    build_rusty_locker()
    build_chainlink_fence()
    build_old_barrel()
    build_pocket_radio()
    build_hospital_door()
    build_key_item()
    build_fluorescent_fixture()
    build_stalker_entity()
    build_wheelchair()
    build_hospital_gurney()
    build_wooden_desk()
    build_wall_pipes()
    print("[Alpha Assets v0.2.0] Todos los 12 modelos 3D generados con éxito.")
