#!/usr/bin/env python3
"""
AlphaUE5 — Script Python Headless para UnrealEditor-Cmd: Importación automática de assets
y creación de materiales base + instancias PBR / Decals / Emisivo.

Ejecución en UE5 headless:
  UnrealEditor-Cmd AlphaUE5/AlphaUE5.uproject -run=pythonscript \
    -script=AlphaUE5/Tools/import_ue5_assets.py -nop4 -unattended -nosplash -NullRHI
"""
import json
import os
import unreal

PROJECT_DIR = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
MANIFEST_PATH = os.path.join(PROJECT_DIR, "RawAssets", "ue5_import_manifest.json")

COMPLEX_COLLISION_MESHES = {"SM_LockerFrame", "SM_DoorFrame"}

COMPRESSION_MAP = {
    "TC_Default": unreal.TextureCompressionSettings.TC_DEFAULT,
    "TC_Normalmap": unreal.TextureCompressionSettings.TC_NORMALMAP,
    "TC_Masks": unreal.TextureCompressionSettings.TC_MASKS,
    "TC_UserInterface2D": unreal.TextureCompressionSettings.TC_EDITOR_ICON,
}


def ensure_dir(game_path):
    if not unreal.EditorAssetLibrary.does_directory_exist(game_path):
        unreal.EditorAssetLibrary.make_directory(game_path)


def make_fbx_options():
    opts = unreal.FbxImportUI()
    opts.import_mesh = True
    opts.import_as_skeletal = False
    opts.import_textures = False
    opts.import_materials = True
    opts.automated_import_should_detect_type = False
    opts.mesh_type_to_import = unreal.FBXImportType.FBXIT_STATIC_MESH

    sm = opts.static_mesh_import_data
    sm.combine_meshes = True
    sm.auto_generate_collision = True
    sm.generate_lightmap_u_vs = True
    sm.import_uniform_scale = 1.0
    sm.convert_scene = True
    sm.normal_import_method = unreal.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS
    sm.normal_generation_method = unreal.FBXNormalGenerationMethod.MIKK_T_SPACE
    return opts


def import_models(manifest):
    tasks = []
    imported_meta = []
    for rec in manifest.get("models", []):
        src = os.path.join(PROJECT_DIR, rec["fbx_relpath"])
        if not os.path.isfile(src):
            unreal.log_warning(f"[AlphaImport] FBX no encontrado: {src}")
            continue
        dest_dir = rec["ue_content_path"]
        ensure_dir(dest_dir)
        asset_name = os.path.splitext(os.path.basename(src))[0]

        task = unreal.AssetImportTask()
        task.filename = src
        task.destination_path = dest_dir
        task.destination_name = asset_name
        task.replace_existing = True
        task.automated = True
        task.save = True
        task.options = make_fbx_options()
        tasks.append(task)
        imported_meta.append((f"{dest_dir}/{asset_name}", asset_name))

    if tasks:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)

    # Configurar colisión compleja-como-simple en marcos huecos (puertas y casilleros)
    for asset_path, asset_name in imported_meta:
        mesh = unreal.EditorAssetLibrary.load_asset(asset_path)
        if not isinstance(mesh, unreal.StaticMesh):
            continue
        body_setup = mesh.get_editor_property("body_setup")
        if body_setup and asset_name in COMPLEX_COLLISION_MESHES:
            body_setup.set_editor_property(
                "collision_trace_flag",
                unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE,
            )
            unreal.EditorAssetLibrary.save_loaded_asset(mesh)

    unreal.log(f"[AlphaImport] {len(tasks)} modelos FBX importados.")


def import_textures(entries, label):
    tasks = []
    post_cfg = []
    for rec in entries:
        src = os.path.join(PROJECT_DIR, rec["file"])
        if not os.path.isfile(src):
            unreal.log_warning(f"[AlphaImport] Textura no encontrada: {src}")
            continue
        dest_dir = rec["ue_content_path"]
        ensure_dir(dest_dir)
        asset_name = os.path.splitext(os.path.basename(src))[0]

        task = unreal.AssetImportTask()
        task.filename = src
        task.destination_path = dest_dir
        task.destination_name = asset_name
        task.replace_existing = True
        task.automated = True
        task.save = False
        tasks.append(task)
        post_cfg.append((f"{dest_dir}/{asset_name}", rec.get("compression", "TC_Default"), bool(rec.get("srgb", True))))

    if tasks:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)

    for asset_path, comp_name, srgb in post_cfg:
        tex = unreal.EditorAssetLibrary.load_asset(asset_path)
        if not isinstance(tex, unreal.Texture2D):
            continue
        comp_enum = COMPRESSION_MAP.get(comp_name, unreal.TextureCompressionSettings.TC_DEFAULT)
        tex.set_editor_property("compression_settings", comp_enum)
        tex.set_editor_property("srgb", srgb)
        if comp_name == "TC_UserInterface2D":
            tex.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_UI)
        if hasattr(tex, "post_edit_change"):
            tex.post_edit_change()
        unreal.EditorAssetLibrary.save_loaded_asset(tex)

    unreal.log(f"[AlphaImport] {len(tasks)} texturas ({label}) importadas y configuradas.")


def import_audio(entries):
    tasks = []
    for rec in entries:
        src = os.path.join(PROJECT_DIR, rec["file"])
        if not os.path.isfile(src):
            unreal.log_warning(f"[AlphaImport] WAV no encontrado: {src}")
            continue
        dest_dir = rec["ue_content_path"]
        ensure_dir(dest_dir)
        asset_name = os.path.splitext(os.path.basename(src))[0]

        task = unreal.AssetImportTask()
        task.filename = src
        task.destination_path = dest_dir
        task.destination_name = asset_name
        task.replace_existing = True
        task.automated = True
        task.save = True
        tasks.append(task)

    if tasks:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
    unreal.log(f"[AlphaImport] {len(tasks)} archivos WAV importados.")


def create_or_load_material(name, package_path="/Game/Materials"):
    ensure_dir(package_path)
    full_path = f"{package_path}/{name}"
    if unreal.EditorAssetLibrary.does_asset_exist(full_path):
        unreal.EditorAssetLibrary.delete_asset(full_path)
    factory = unreal.MaterialFactoryNew()
    return unreal.AssetToolsHelpers.get_asset_tools().create_asset(name, package_path, unreal.Material, factory)


def build_base_materials():
    mel = unreal.MaterialEditingLibrary

    # === 1. M_SanatoriumPBR (World-Aligned Triplanar UV — sin estiramiento en muros/suelos/techos) ===
    m_pbr = create_or_load_material("M_SanatoriumPBR")
    world_pos = mel.create_material_expression(m_pbr, unreal.MaterialExpressionWorldPosition, -1420, -40)
    tile_cm = mel.create_material_expression(m_pbr, unreal.MaterialExpressionScalarParameter, -1420, 120)
    tile_cm.set_editor_property("parameter_name", "WorldTileSizeCm")
    tile_cm.set_editor_property("default_value", 240.0)

    scaled_wp = mel.create_material_expression(m_pbr, unreal.MaterialExpressionDivide, -1200, 20)
    mel.connect_material_expressions(world_pos, "", scaled_wp, "A")
    mel.connect_material_expressions(tile_cm, "", scaled_wp, "B")

    # Proyecciones XY (suelos/techos), XZ (muros N/S), YZ (muros E/O)
    mask_xy = mel.create_material_expression(m_pbr, unreal.MaterialExpressionComponentMask, -980, -140)
    mask_xy.set_editor_property("r", True)
    mask_xy.set_editor_property("g", True)
    mask_xy.set_editor_property("b", False)
    mel.connect_material_expressions(scaled_wp, "", mask_xy, "")

    mask_xz = mel.create_material_expression(m_pbr, unreal.MaterialExpressionComponentMask, -980, 0)
    mask_xz.set_editor_property("r", True)
    mask_xz.set_editor_property("g", False)
    mask_xz.set_editor_property("b", True)
    mel.connect_material_expressions(scaled_wp, "", mask_xz, "")

    mask_yz = mel.create_material_expression(m_pbr, unreal.MaterialExpressionComponentMask, -980, 140)
    mask_yz.set_editor_property("r", False)
    mask_yz.set_editor_property("g", True)
    mask_yz.set_editor_property("b", True)
    mel.connect_material_expressions(scaled_wp, "", mask_yz, "")

    vnorm = mel.create_material_expression(m_pbr, unreal.MaterialExpressionVertexNormalWS, -1420, 320)
    abs_n = mel.create_material_expression(m_pbr, unreal.MaterialExpressionAbs, -1220, 320)
    mel.connect_material_expressions(vnorm, "", abs_n, "")

    nx = mel.create_material_expression(m_pbr, unreal.MaterialExpressionComponentMask, -1040, 280)
    nx.set_editor_property("r", True)
    nx.set_editor_property("g", False)
    nx.set_editor_property("b", False)
    mel.connect_material_expressions(abs_n, "", nx, "")

    nz = mel.create_material_expression(m_pbr, unreal.MaterialExpressionComponentMask, -1040, 380)
    nz.set_editor_property("r", False)
    nz.set_editor_property("g", False)
    nz.set_editor_property("b", True)
    mel.connect_material_expressions(abs_n, "", nz, "")

    # Selección limpia de plano de proyección por normal dominante
    nx_sharp = mel.create_material_expression(m_pbr, unreal.MaterialExpressionPower, -860, 280)
    mel.connect_material_expressions(nx, "", nx_sharp, "Base")
    p_const = mel.create_material_expression(m_pbr, unreal.MaterialExpressionConstant, -1020, 480)
    p_const.set_editor_property("r", 8.0)
    mel.connect_material_expressions(p_const, "", nx_sharp, "Exp")

    nz_sharp = mel.create_material_expression(m_pbr, unreal.MaterialExpressionPower, -860, 380)
    mel.connect_material_expressions(nz, "", nz_sharp, "Base")
    mel.connect_material_expressions(p_const, "", nz_sharp, "Exp")

    uv_walls = mel.create_material_expression(m_pbr, unreal.MaterialExpressionLinearInterpolate, -700, 60)
    mel.connect_material_expressions(mask_xz, "", uv_walls, "A")
    mel.connect_material_expressions(mask_yz, "", uv_walls, "B")
    mel.connect_material_expressions(nx_sharp, "", uv_walls, "Alpha")

    uv_final = mel.create_material_expression(m_pbr, unreal.MaterialExpressionLinearInterpolate, -540, 20)
    mel.connect_material_expressions(uv_walls, "", uv_final, "A")
    mel.connect_material_expressions(mask_xy, "", uv_final, "B")
    mel.connect_material_expressions(nz_sharp, "", uv_final, "Alpha")

    def_albedo = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Textures/T_wall_hospital_albedo")
    def_rough = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Textures/T_wall_hospital_roughness")
    def_norm = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Textures/T_wall_hospital_normal")
    def_ao = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Textures/T_wall_hospital_ao")

    t_base = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -340, -240)
    t_base.set_editor_property("parameter_name", "BaseColorTex")
    if def_albedo:
        t_base.set_editor_property("texture", def_albedo)
    mel.connect_material_expressions(uv_final, "", t_base, "UVs")

    tint = mel.create_material_expression(m_pbr, unreal.MaterialExpressionVectorParameter, -340, -440)
    tint.set_editor_property("parameter_name", "TintColor")
    tint.set_editor_property("default_value", unreal.LinearColor(0.85, 0.87, 0.84, 1.0))

    base_mul = mel.create_material_expression(m_pbr, unreal.MaterialExpressionMultiply, -120, -240)
    mel.connect_material_expressions(t_base, "RGB", base_mul, "A")
    mel.connect_material_expressions(tint, "RGB", base_mul, "B")
    mel.connect_material_property(base_mul, "", unreal.MaterialProperty.MP_BASE_COLOR)

    metallic = mel.create_material_expression(m_pbr, unreal.MaterialExpressionScalarParameter, -120, -80)
    metallic.set_editor_property("parameter_name", "MetallicValue")
    metallic.set_editor_property("default_value", 0.05)
    mel.connect_material_property(metallic, "", unreal.MaterialProperty.MP_METALLIC)

    t_rough = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -340, 40)
    t_rough.set_editor_property("parameter_name", "RoughnessTex")
    if def_rough:
        t_rough.set_editor_property("texture", def_rough)
    t_rough.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
    mel.connect_material_expressions(uv_final, "", t_rough, "UVs")
    mel.connect_material_property(t_rough, "R", unreal.MaterialProperty.MP_ROUGHNESS)

    t_norm = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -340, 280)
    t_norm.set_editor_property("parameter_name", "NormalTex")
    if def_norm:
        t_norm.set_editor_property("texture", def_norm)
    t_norm.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
    mel.connect_material_expressions(uv_final, "", t_norm, "UVs")
    mel.connect_material_property(t_norm, "RGB", unreal.MaterialProperty.MP_NORMAL)

    t_ao = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -340, 520)
    t_ao.set_editor_property("parameter_name", "AOTex")
    if def_ao:
        t_ao.set_editor_property("texture", def_ao)
    t_ao.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
    mel.connect_material_expressions(uv_final, "", t_ao, "UVs")
    mel.connect_material_property(t_ao, "R", unreal.MaterialProperty.MP_AMBIENT_OCCLUSION)

    mel.recompile_material(m_pbr)
    unreal.EditorAssetLibrary.save_loaded_asset(m_pbr)

    # === 1b. M_PropPBR (para Mateo Reyes y props con UV propios y tonos PBR realistas) ===
    m_prop = create_or_load_material("M_PropPBR")
    p_col = mel.create_material_expression(m_prop, unreal.MaterialExpressionVectorParameter, -320, -120)
    p_col.set_editor_property("parameter_name", "BaseColor")
    p_col.set_editor_property("default_value", unreal.LinearColor(0.18, 0.20, 0.18, 1.0))
    mel.connect_material_property(p_col, "RGB", unreal.MaterialProperty.MP_BASE_COLOR)

    p_met = mel.create_material_expression(m_prop, unreal.MaterialExpressionScalarParameter, -320, 60)
    p_met.set_editor_property("parameter_name", "Metallic")
    p_met.set_editor_property("default_value", 0.05)
    mel.connect_material_property(p_met, "", unreal.MaterialProperty.MP_METALLIC)

    p_rgh = mel.create_material_expression(m_prop, unreal.MaterialExpressionScalarParameter, -320, 180)
    p_rgh.set_editor_property("parameter_name", "Roughness")
    p_rgh.set_editor_property("default_value", 0.78)
    mel.connect_material_property(p_rgh, "", unreal.MaterialProperty.MP_ROUGHNESS)

    mel.recompile_material(m_prop)
    unreal.EditorAssetLibrary.save_loaded_asset(m_prop)

    # === 2. M_SanatoriumDecal ===
    m_dec = create_or_load_material("M_SanatoriumDecal")
    m_dec.set_editor_property("material_domain", unreal.MaterialDomain.MD_DEFERRED_DECAL)
    m_dec.set_editor_property("blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)

    t_dec = mel.create_material_expression(m_dec, unreal.MaterialExpressionTextureSampleParameter2D, -420, -100)
    t_dec.set_editor_property("parameter_name", "DecalTex")
    mel.connect_material_property(t_dec, "RGB", unreal.MaterialProperty.MP_BASE_COLOR)

    op_mul_param = mel.create_material_expression(m_dec, unreal.MaterialExpressionScalarParameter, -420, 140)
    op_mul_param.set_editor_property("parameter_name", "OpacityMultiplier")
    op_mul_param.set_editor_property("default_value", 0.90)
    op_mul = mel.create_material_expression(m_dec, unreal.MaterialExpressionMultiply, -180, 60)
    mel.connect_material_expressions(t_dec, "A", op_mul, "A")
    mel.connect_material_expressions(op_mul_param, "", op_mul, "B")
    mel.connect_material_property(op_mul, "", unreal.MaterialProperty.MP_OPACITY)

    d_rough = mel.create_material_expression(m_dec, unreal.MaterialExpressionScalarParameter, -180, 220)
    d_rough.set_editor_property("parameter_name", "RoughnessValue")
    d_rough.set_editor_property("default_value", 0.85)
    mel.connect_material_property(d_rough, "", unreal.MaterialProperty.MP_ROUGHNESS)

    mel.recompile_material(m_dec)
    unreal.EditorAssetLibrary.save_loaded_asset(m_dec)

    # === 3. M_TintedEmissive ===
    m_emi = create_or_load_material("M_TintedEmissive")
    e_col = mel.create_material_expression(m_emi, unreal.MaterialExpressionVectorParameter, -420, -80)
    e_col.set_editor_property("parameter_name", "EmissiveColor")
    e_col.set_editor_property("default_value", unreal.LinearColor(0.84, 0.92, 0.78, 1.0))

    e_str = mel.create_material_expression(m_emi, unreal.MaterialExpressionScalarParameter, -420, 120)
    e_str.set_editor_property("parameter_name", "EmissiveStrength")
    e_str.set_editor_property("default_value", 1.6)

    e_mul = mel.create_material_expression(m_emi, unreal.MaterialExpressionMultiply, -180, 20)
    mel.connect_material_expressions(e_col, "RGB", e_mul, "A")
    mel.connect_material_expressions(e_str, "", e_mul, "B")
    mel.connect_material_property(e_col, "RGB", unreal.MaterialProperty.MP_BASE_COLOR)
    mel.connect_material_property(e_mul, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)

    mel.recompile_material(m_emi)
    unreal.EditorAssetLibrary.save_loaded_asset(m_emi)

    return m_pbr, m_prop, m_dec, m_emi


def create_material_instance(name, parent, tex_params=None, scalar_params=None, vec_params=None, pkg="/Game/Materials/Instances"):
    ensure_dir(pkg)
    full = f"{pkg}/{name}"
    if unreal.EditorAssetLibrary.does_asset_exist(full):
        mi = unreal.EditorAssetLibrary.load_asset(full)
    else:
        factory = unreal.MaterialInstanceConstantFactoryNew()
        mi = unreal.AssetToolsHelpers.get_asset_tools().create_asset(name, pkg, unreal.MaterialInstanceConstant, factory)
    unreal.MaterialEditingLibrary.set_material_instance_parent(mi, parent)

    for k, tex_path in (tex_params or {}).items():
        tex = unreal.EditorAssetLibrary.load_asset(tex_path)
        if tex:
            unreal.MaterialEditingLibrary.set_material_instance_texture_parameter_value(mi, k, tex)
    for k, val in (scalar_params or {}).items():
        unreal.MaterialEditingLibrary.set_material_instance_scalar_parameter_value(mi, k, float(val))
    for k, col in (vec_params or {}).items():
        unreal.MaterialEditingLibrary.set_material_instance_vector_parameter_value(mi, k, col)

    unreal.MaterialEditingLibrary.update_material_instance(mi)
    unreal.EditorAssetLibrary.save_loaded_asset(mi)
    return mi


def assign_materials_to_meshes(m_pbr, m_prop, m_emi):
    """Asigna materiales PBR calibrados a Mateo Reyes y a todos los props del Pabellón Alpha."""
    # Paleta realista de Mateo Reyes (coincide con los 13 slots de generate_mateo.py)
    mateo_palette = {
        "Skin":       ((0.46, 0.31, 0.24), 0.58, 0.0),
        "Hair":       ((0.04, 0.028, 0.020), 0.65, 0.0),
        "Jacket":     ((0.10, 0.13, 0.095), 0.86, 0.0),
        "JacketDark": ((0.06, 0.08, 0.058), 0.88, 0.0),
        "Shirt":      ((0.22, 0.21, 0.19), 0.90, 0.0),
        "Jeans":      ((0.05, 0.068, 0.105), 0.90, 0.0),
        "Boots":      ((0.04, 0.030, 0.024), 0.48, 0.05),
        "Leather":    ((0.085, 0.050, 0.028), 0.46, 0.05),
        "Lips":       ((0.32, 0.19, 0.16), 0.56, 0.0),
        "EyeWhite":   ((0.68, 0.66, 0.63), 0.22, 0.0),
        "Iris":       ((0.06, 0.09, 0.10), 0.16, 0.0),
        "Metal":      ((0.24, 0.25, 0.27), 0.34, 0.88),
        "Lens":       ((0.72, 0.68, 0.54), 0.15, 0.10),
    }
    mateo_mis = {}
    for slot_key, (rgb, rough, metal) in mateo_palette.items():
        mateo_mis[slot_key.lower()] = create_material_instance(
            f"MI_Mateo_{slot_key}",
            m_prop,
            scalar_params={"Roughness": rough, "Metallic": metal},
            vec_params={"BaseColor": unreal.LinearColor(rgb[0], rgb[1], rgb[2], 1.0)},
            pkg="/Game/Materials/Instances/Mateo",
        )

    mateo_mesh = unreal.EditorAssetLibrary.load_asset("/Game/Characters/Mateo/SM_MateoReyes")
    if isinstance(mateo_mesh, unreal.StaticMesh):
        static_mats = mateo_mesh.get_editor_property("static_materials")
        for idx, sm_slot in enumerate(static_mats):
            sname = str(sm_slot.get_editor_property("material_slot_name")).lower()
            chosen = mateo_mis["jacket"]
            for key, mi_asset in mateo_mis.items():
                if key in sname:
                    chosen = mi_asset
                    break
            mateo_mesh.set_material(idx, chosen)
        unreal.EditorAssetLibrary.save_loaded_asset(mateo_mesh)
        unreal.log(f"[AlphaImport] Materiales PBR asignados a SM_MateoReyes ({len(static_mats)} slots).")

    # Instancias para muebles, puertas, casilleros y objetos de inspección
    mi_locker = create_material_instance(
        "MI_MetalLocker", m_pbr,
        tex_params={
            "BaseColorTex": "/Game/Materials/Textures/T_rusted_metal_albedo",
            "NormalTex": "/Game/Materials/Textures/T_rusted_metal_normal",
            "RoughnessTex": "/Game/Materials/Textures/T_otherworld_rust_roughness",
            "AOTex": "/Game/Materials/Textures/T_otherworld_rust_ao",
        },
        scalar_params={"MetallicValue": 0.55, "WorldTileSizeCm": 120.0},
        vec_params={"TintColor": unreal.LinearColor(0.46, 0.54, 0.48, 1.0)},
    )
    mi_rust_prop = create_material_instance(
        "MI_RustedProp", m_pbr,
        tex_params={
            "BaseColorTex": "/Game/Materials/Textures/T_otherworld_rust_albedo",
            "NormalTex": "/Game/Materials/Textures/T_otherworld_rust_normal",
            "RoughnessTex": "/Game/Materials/Textures/T_otherworld_rust_roughness",
            "AOTex": "/Game/Materials/Textures/T_otherworld_rust_ao",
        },
        scalar_params={"MetallicValue": 0.62, "WorldTileSizeCm": 110.0},
        vec_params={"TintColor": unreal.LinearColor(0.55, 0.48, 0.44, 1.0)},
    )
    mi_wood = create_material_instance(
        "MI_WoodDesk", m_pbr,
        tex_params={
            "BaseColorTex": "/Game/Materials/Textures/T_bedroom_wood_albedo",
            "NormalTex": "/Game/Materials/Textures/T_bedroom_wood_normal",
            "RoughnessTex": "/Game/Materials/Textures/T_bedroom_wood_roughness",
            "AOTex": "/Game/Materials/Textures/T_floor_tile_ao",
        },
        scalar_params={"MetallicValue": 0.02, "WorldTileSizeCm": 130.0},
        vec_params={"TintColor": unreal.LinearColor(0.58, 0.46, 0.36, 1.0)},
    )
    mi_door = create_material_instance(
        "MI_HospitalDoor", m_pbr,
        tex_params={
            "BaseColorTex": "/Game/Materials/Textures/T_wall_hospital_albedo",
            "NormalTex": "/Game/Materials/Textures/T_wall_hospital_normal",
            "RoughnessTex": "/Game/Materials/Textures/T_wall_hospital_roughness",
            "AOTex": "/Game/Materials/Textures/T_wall_hospital_ao",
        },
        scalar_params={"MetallicValue": 0.22, "WorldTileSizeCm": 160.0},
        vec_params={"TintColor": unreal.LinearColor(0.48, 0.54, 0.46, 1.0)},
    )
    mi_brass = create_material_instance(
        "MI_BrassKey", m_prop,
        scalar_params={"Roughness": 0.32, "Metallic": 0.90},
        vec_params={"BaseColor": unreal.LinearColor(0.68, 0.52, 0.22, 1.0)},
    )
    mi_dark_metal = create_material_instance(
        "MI_DarkTactical", m_prop,
        scalar_params={"Roughness": 0.38, "Metallic": 0.72},
        vec_params={"BaseColor": unreal.LinearColor(0.10, 0.11, 0.12, 1.0)},
    )
    mi_paper = create_material_instance(
        "MI_PaperNote", m_prop,
        scalar_params={"Roughness": 0.88, "Metallic": 0.0},
        vec_params={"BaseColor": unreal.LinearColor(0.68, 0.62, 0.50, 1.0)},
    )
    mi_fluor = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Instances/MI_FluorescentTube")

    mesh_mat_map = {
        "/Game/Props/Interactive/SM_DoorFrame": mi_door,
        "/Game/Props/Interactive/SM_DoorLeaf": mi_door,
        "/Game/Props/Interactive/SM_LockerFrame": mi_locker,
        "/Game/Props/Interactive/SM_LockerDoor": mi_locker,
        "/Game/Props/Interactive/SM_KeyItem": mi_brass,
        "/Game/Props/Interactive/SM_InspectFlashlight": mi_dark_metal,
        "/Game/Props/Interactive/SM_PocketRadio": mi_dark_metal,
        "/Game/Props/Interactive/SM_InspectSlip407": mi_paper,
        "/Game/Environment/PabellonAlpha/SM_HospitalDoor": mi_door,
        "/Game/Environment/PabellonAlpha/SM_RustyLocker": mi_locker,
        "/Game/Environment/PabellonAlpha/SM_HospitalGurney": mi_rust_prop,
        "/Game/Environment/PabellonAlpha/SM_Wheelchair": mi_rust_prop,
        "/Game/Environment/PabellonAlpha/SM_OldBarrel": mi_rust_prop,
        "/Game/Environment/PabellonAlpha/SM_WallPipes": mi_rust_prop,
        "/Game/Environment/PabellonAlpha/SM_ChainlinkFence": mi_rust_prop,
        "/Game/Environment/PabellonAlpha/SM_WoodenDesk": mi_wood,
        "/Game/Environment/PabellonAlpha/SM_FluorescentFixture": mi_fluor or mi_dark_metal,
    }
    for mesh_path, mat_inst in mesh_mat_map.items():
        sm = unreal.EditorAssetLibrary.load_asset(mesh_path)
        if isinstance(sm, unreal.StaticMesh) and mat_inst:
            slots = sm.get_editor_property("static_materials")
            for idx in range(max(1, len(slots))):
                sm.set_material(idx, mat_inst)
            unreal.EditorAssetLibrary.save_loaded_asset(sm)

    unreal.log("[AlphaImport] Materiales PBR asignados a todas las mallas de entorno y props interactivos.")


def build_material_instances(m_pbr, m_prop, m_dec, m_emi):
    pbr_sets = [
        ("MI_FloorTile", "floor_tile", 0.08, 220.0, unreal.LinearColor(0.76, 0.78, 0.74, 1.0)),
        ("MI_WallHospital", "wall_hospital", 0.04, 240.0, unreal.LinearColor(0.74, 0.77, 0.72, 1.0)),
        ("MI_WallRust", "otherworld_rust", 0.45, 210.0, unreal.LinearColor(0.76, 0.62, 0.56, 1.0)),
        ("MI_CeilingConcrete", "ceiling_concrete", 0.02, 260.0, unreal.LinearColor(0.62, 0.65, 0.62, 1.0)),
    ]
    for mi_name, prefix, metal, tile_cm, tint in pbr_sets:
        create_material_instance(
            mi_name,
            m_pbr,
            tex_params={
                "BaseColorTex": f"/Game/Materials/Textures/T_{prefix}_albedo",
                "NormalTex": f"/Game/Materials/Textures/T_{prefix}_normal",
                "RoughnessTex": f"/Game/Materials/Textures/T_{prefix}_roughness",
                "AOTex": f"/Game/Materials/Textures/T_{prefix}_ao",
            },
            scalar_params={"MetallicValue": metal, "WorldTileSizeCm": tile_cm},
            vec_params={"TintColor": tint},
        )

    decal_sets = [
        ("MI_DecalPuddle", "T_decal_puddle", 0.06, 0.90),
        ("MI_DecalBlood", "T_decal_blood", 0.35, 0.88),
        ("MI_DecalStain", "T_decal_stain", 0.90, 0.78),
        ("MI_DecalStreaks", "T_decal_streaks", 0.90, 0.75),
        ("MI_DecalPaper", "T_decal_paper", 0.85, 0.96),
    ]
    for mi_name, tex_name, rough, opacity in decal_sets:
        create_material_instance(
            mi_name,
            m_dec,
            tex_params={"DecalTex": f"/Game/Materials/Decals/{tex_name}"},
            scalar_params={"RoughnessValue": rough, "OpacityMultiplier": opacity},
        )

    create_material_instance(
        "MI_FluorescentTube",
        m_emi,
        scalar_params={"EmissiveStrength": 1.6},
        vec_params={"EmissiveColor": unreal.LinearColor(0.76, 0.86, 0.72, 1.0)},
    )
    assign_materials_to_meshes(m_pbr, m_prop, m_emi)
    unreal.log("[AlphaImport] Materiales base World-Aligned PBR e instancias generados.")


def main():
    if not os.path.isfile(MANIFEST_PATH):
        raise FileNotFoundError(f"No se encontró el manifiesto: {MANIFEST_PATH}")

    with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    import_models(manifest)
    import_textures(manifest.get("textures_pbr", []), "PBR")
    import_textures(manifest.get("textures_decals", []), "Decals RGBA")
    import_textures(manifest.get("textures_ui", []), "UI Icons")
    import_audio(manifest.get("audio_wav", []))

    m_pbr, m_prop, m_dec, m_emi = build_base_materials()
    build_material_instances(m_pbr, m_prop, m_dec, m_emi)
    unreal.log("[AlphaImport] Importación headless UE5 completada con éxito.")


if __name__ == "__main__":
    main()
