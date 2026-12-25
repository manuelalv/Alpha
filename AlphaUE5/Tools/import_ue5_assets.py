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
        mat = unreal.EditorAssetLibrary.load_asset(full_path)
        unreal.MaterialEditingLibrary.delete_all_material_expressions(mat)
        return mat
    factory = unreal.MaterialFactoryNew()
    return unreal.AssetToolsHelpers.get_asset_tools().create_asset(name, package_path, unreal.Material, factory)


def build_base_materials():
    mel = unreal.MaterialEditingLibrary

    # === 1. M_SanatoriumPBR ===
    m_pbr = create_or_load_material("M_SanatoriumPBR")
    uv = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureCoordinate, -820, 0)
    tiling = mel.create_material_expression(m_pbr, unreal.MaterialExpressionScalarParameter, -820, 120)
    tiling.set_editor_property("parameter_name", "UVTiling")
    tiling.set_editor_property("default_value", 1.0)
    uv_mul = mel.create_material_expression(m_pbr, unreal.MaterialExpressionMultiply, -620, 40)
    mel.connect_material_expressions(uv, "", uv_mul, "A")
    mel.connect_material_expressions(tiling, "", uv_mul, "B")

    t_base = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -400, -240)
    t_base.set_editor_property("parameter_name", "BaseColorTex")
    mel.connect_material_expressions(uv_mul, "", t_base, "UVs")

    tint = mel.create_material_expression(m_pbr, unreal.MaterialExpressionVectorParameter, -400, -440)
    tint.set_editor_property("parameter_name", "TintColor")
    tint.set_editor_property("default_value", unreal.LinearColor(1.0, 1.0, 1.0, 1.0))

    base_mul = mel.create_material_expression(m_pbr, unreal.MaterialExpressionMultiply, -140, -240)
    mel.connect_material_expressions(t_base, "RGB", base_mul, "A")
    mel.connect_material_expressions(tint, "RGB", base_mul, "B")
    mel.connect_material_property(base_mul, "", unreal.MaterialProperty.MP_BASE_COLOR)

    metallic = mel.create_material_expression(m_pbr, unreal.MaterialExpressionScalarParameter, -140, -80)
    metallic.set_editor_property("parameter_name", "MetallicValue")
    metallic.set_editor_property("default_value", 0.05)
    mel.connect_material_property(metallic, "", unreal.MaterialProperty.MP_METALLIC)

    t_rough = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -400, 40)
    t_rough.set_editor_property("parameter_name", "RoughnessTex")
    t_rough.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    mel.connect_material_expressions(uv_mul, "", t_rough, "UVs")
    mel.connect_material_property(t_rough, "R", unreal.MaterialProperty.MP_ROUGHNESS)

    t_norm = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -400, 280)
    t_norm.set_editor_property("parameter_name", "NormalTex")
    t_norm.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
    mel.connect_material_expressions(uv_mul, "", t_norm, "UVs")
    mel.connect_material_property(t_norm, "RGB", unreal.MaterialProperty.MP_NORMAL)

    t_ao = mel.create_material_expression(m_pbr, unreal.MaterialExpressionTextureSampleParameter2D, -400, 520)
    t_ao.set_editor_property("parameter_name", "AOTex")
    t_ao.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    mel.connect_material_expressions(uv_mul, "", t_ao, "UVs")
    mel.connect_material_property(t_ao, "R", unreal.MaterialProperty.MP_AMBIENT_OCCLUSION)

    mel.recompile_material(m_pbr)
    unreal.EditorAssetLibrary.save_loaded_asset(m_pbr)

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
    e_str.set_editor_property("default_value", 3.5)

    e_mul = mel.create_material_expression(m_emi, unreal.MaterialExpressionMultiply, -180, 20)
    mel.connect_material_expressions(e_col, "RGB", e_mul, "A")
    mel.connect_material_expressions(e_str, "", e_mul, "B")
    mel.connect_material_property(e_col, "RGB", unreal.MaterialProperty.MP_BASE_COLOR)
    mel.connect_material_property(e_mul, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)

    mel.recompile_material(m_emi)
    unreal.EditorAssetLibrary.save_loaded_asset(m_emi)

    return m_pbr, m_dec, m_emi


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


def build_material_instances(m_pbr, m_dec, m_emi):
    pbr_sets = [
        ("MI_FloorTile", "floor_tile", 0.10, 4.0, unreal.LinearColor(0.96, 0.97, 0.93, 1.0)),
        ("MI_WallHospital", "wall_hospital", 0.06, 2.5, unreal.LinearColor(0.96, 0.97, 0.94, 1.0)),
        ("MI_WallRust", "otherworld_rust", 0.48, 3.0, unreal.LinearColor(0.96, 0.88, 0.84, 1.0)),
        ("MI_CeilingConcrete", "ceiling_concrete", 0.02, 3.0, unreal.LinearColor(0.88, 0.90, 0.88, 1.0)),
    ]
    for mi_name, prefix, metal, tile, tint in pbr_sets:
        create_material_instance(
            mi_name,
            m_pbr,
            tex_params={
                "BaseColorTex": f"/Game/Materials/Textures/T_{prefix}_albedo",
                "NormalTex": f"/Game/Materials/Textures/T_{prefix}_normal",
                "RoughnessTex": f"/Game/Materials/Textures/T_{prefix}_roughness",
                "AOTex": f"/Game/Materials/Textures/T_{prefix}_ao",
            },
            scalar_params={"MetallicValue": metal, "UVTiling": tile},
            vec_params={"TintColor": tint},
        )

    decal_sets = [
        ("MI_DecalPuddle", "T_decal_puddle", 0.05, 0.92),
        ("MI_DecalBlood", "T_decal_blood", 0.35, 0.88),
        ("MI_DecalStain", "T_decal_stain", 0.90, 0.78),
        ("MI_DecalStreaks", "T_decal_streaks", 0.90, 0.75),
        ("MI_DecalPaper", "T_decal_paper", 0.85, 0.98),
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
        scalar_params={"EmissiveStrength": 4.5},
        vec_params={"EmissiveColor": unreal.LinearColor(0.84, 0.92, 0.78, 1.0)},
    )
    unreal.log("[AlphaImport] Materiales base (M_SanatoriumPBR, M_SanatoriumDecal, M_TintedEmissive) e instancias generados.")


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

    m_pbr, m_dec, m_emi = build_base_materials()
    build_material_instances(m_pbr, m_dec, m_emi)
    unreal.log("[AlphaImport] Importación headless UE5 completada con éxito.")


if __name__ == "__main__":
    main()
