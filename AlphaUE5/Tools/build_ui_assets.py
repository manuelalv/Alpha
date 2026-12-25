#!/usr/bin/env python3
"""
AlphaUE5 — Script Python Headless para UnrealEditor-Cmd:
Genera automáticamente los assets de UI/UMG y el estudio de captura 3D en /Game/UI/:
  - Material UI M_UI_FilmGrainVignette (viñeta oscura + grano fílmico animado estilo RE4R)
  - RenderTarget RT_MateoPreview (512x768 RGBA8)
  - WidgetBlueprints: WBP_TouchHUD, WBP_InventoryMenu, WBP_InspectModal
    heredando de UAlphaTouchHUDWidget, UAlphaInventoryWidget y UAlphaInspectModalWidget
  - Actor Blueprint aislado BP_MateoPreviewStage (heredando de AAlphaPreviewStage)
    con iluminación dramática lateral y SceneCaptureComponent2D -> RT_MateoPreview.

Ejecución en UE5 headless:
  UnrealEditor-Cmd AlphaUE5/AlphaUE5.uproject -run=pythonscript \
    -script=AlphaUE5/Tools/build_ui_assets.py -nop4 -unattended -nosplash -NullRHI
"""
import unreal

UI_PKG = "/Game/UI"


def ensure_dir(path):
    if not unreal.EditorAssetLibrary.does_directory_exist(path):
        unreal.EditorAssetLibrary.make_directory(path)


def build_film_grain_vignette_material():
    ensure_dir(UI_PKG)
    mat_name = "M_UI_FilmGrainVignette"
    full_path = f"{UI_PKG}/{mat_name}"
    mel = unreal.MaterialEditingLibrary

    if unreal.EditorAssetLibrary.does_asset_exist(full_path):
        mat = unreal.EditorAssetLibrary.load_asset(full_path)
        mel.delete_all_material_expressions(mat)
    else:
        factory = unreal.MaterialFactoryNew()
        mat = unreal.AssetToolsHelpers.get_asset_tools().create_asset(mat_name, UI_PKG, unreal.Material, factory)

    mat.set_editor_property("material_domain", unreal.MaterialDomain.MD_UI)
    mat.set_editor_property("blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)

    uv = mel.create_material_expression(mat, unreal.MaterialExpressionTextureCoordinate, -920, -120)
    center_uv = mel.create_material_expression(mat, unreal.MaterialExpressionConstant2Vector, -920, 20)
    center_uv.set_editor_property("r", 0.60)
    center_uv.set_editor_property("g", 0.44)

    delta_uv = mel.create_material_expression(mat, unreal.MaterialExpressionSubtract, -720, -60)
    mel.connect_material_expressions(uv, "", delta_uv, "A")
    mel.connect_material_expressions(center_uv, "", delta_uv, "B")

    aspect = mel.create_material_expression(mat, unreal.MaterialExpressionConstant2Vector, -720, 80)
    aspect.set_editor_property("r", 1.0)
    aspect.set_editor_property("g", 1.28)

    scaled_uv = mel.create_material_expression(mat, unreal.MaterialExpressionMultiply, -540, -20)
    mel.connect_material_expressions(delta_uv, "", scaled_uv, "A")
    mel.connect_material_expressions(aspect, "", scaled_uv, "B")

    dist_sq = mel.create_material_expression(mat, unreal.MaterialExpressionDotProduct, -380, -20)
    mel.connect_material_expressions(scaled_uv, "", dist_sq, "A")
    mel.connect_material_expressions(scaled_uv, "", dist_sq, "B")

    vig_alpha = mel.create_material_expression(mat, unreal.MaterialExpressionSaturate, -240, -20)
    mel.connect_material_expressions(dist_sq, "", vig_alpha, "")

    center_col = mel.create_material_expression(mat, unreal.MaterialExpressionVectorParameter, -420, -260)
    center_col.set_editor_property("parameter_name", "CenterColor")
    center_col.set_editor_property("default_value", unreal.LinearColor(0.090, 0.104, 0.102, 1.0))

    edge_col = mel.create_material_expression(mat, unreal.MaterialExpressionVectorParameter, -420, -140)
    edge_col.set_editor_property("parameter_name", "EdgeColor")
    edge_col.set_editor_property("default_value", unreal.LinearColor(0.008, 0.010, 0.011, 1.0))

    vig_lerp = mel.create_material_expression(mat, unreal.MaterialExpressionLinearInterpolate, -80, -140)
    mel.connect_material_expressions(center_col, "RGB", vig_lerp, "A")
    mel.connect_material_expressions(edge_col, "RGB", vig_lerp, "B")
    mel.connect_material_expressions(vig_alpha, "", vig_lerp, "Alpha")

    # Subtle animated film grain using native Time + Sine + Frac
    time_node = mel.create_material_expression(mat, unreal.MaterialExpressionTime, -720, 240)
    grain_scale = mel.create_material_expression(mat, unreal.MaterialExpressionConstant2Vector, -720, 340)
    grain_scale.set_editor_property("r", 129.898)
    grain_scale.set_editor_property("g", 782.330)

    grain_dot = mel.create_material_expression(mat, unreal.MaterialExpressionDotProduct, -540, 280)
    mel.connect_material_expressions(uv, "", grain_dot, "A")
    mel.connect_material_expressions(grain_scale, "", grain_dot, "B")

    grain_anim = mel.create_material_expression(mat, unreal.MaterialExpressionAdd, -400, 260)
    mel.connect_material_expressions(grain_dot, "", grain_anim, "A")
    mel.connect_material_expressions(time_node, "", grain_anim, "B")

    grain_sin = mel.create_material_expression(mat, unreal.MaterialExpressionSine, -260, 260)
    mel.connect_material_expressions(grain_anim, "", grain_sin, "")

    grain_param = mel.create_material_expression(mat, unreal.MaterialExpressionScalarParameter, -260, 380)
    grain_param.set_editor_property("parameter_name", "GrainIntensity")
    grain_param.set_editor_property("default_value", 0.014)

    grain_mul = mel.create_material_expression(mat, unreal.MaterialExpressionMultiply, -100, 280)
    mel.connect_material_expressions(grain_sin, "", grain_mul, "A")
    mel.connect_material_expressions(grain_param, "", grain_mul, "B")

    final_col = mel.create_material_expression(mat, unreal.MaterialExpressionAdd, 80, -40)
    mel.connect_material_expressions(vig_lerp, "", final_col, "A")
    mel.connect_material_expressions(grain_mul, "", final_col, "B")

    final_sat = mel.create_material_expression(mat, unreal.MaterialExpressionSaturate, 220, -40)
    mel.connect_material_expressions(final_col, "", final_sat, "")
    mel.connect_material_property(final_sat, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)

    opacity = mel.create_material_expression(mat, unreal.MaterialExpressionScalarParameter, 80, 160)
    opacity.set_editor_property("parameter_name", "BackdropOpacity")
    opacity.set_editor_property("default_value", 0.985)
    mel.connect_material_property(opacity, "", unreal.MaterialProperty.MP_OPACITY)

    mel.recompile_material(mat)
    unreal.EditorAssetLibrary.save_loaded_asset(mat)
    unreal.log(f"[AlphaUI] Material creado: {full_path}")
    return mat


def build_mateo_render_target():
    ensure_dir(UI_PKG)
    rt_name = "RT_MateoPreview"
    full_path = f"{UI_PKG}/{rt_name}"

    if unreal.EditorAssetLibrary.does_asset_exist(full_path):
        rt = unreal.EditorAssetLibrary.load_asset(full_path)
    else:
        factory = unreal.TextureRenderTargetFactoryNew()
        rt = unreal.AssetToolsHelpers.get_asset_tools().create_asset(
            rt_name, UI_PKG, unreal.TextureRenderTarget2D, factory
        )

    if rt:
        rt.set_editor_property("size_x", 512)
        rt.set_editor_property("size_y", 768)
        rt.set_editor_property("render_target_format", unreal.TextureRenderTargetFormat.RTF_RGBA8)
        rt.set_editor_property("clear_color", unreal.LinearColor(0.015, 0.020, 0.020, 0.0))
        if hasattr(rt, "post_edit_change"):
            rt.post_edit_change()
        unreal.EditorAssetLibrary.save_loaded_asset(rt)
        unreal.log(f"[AlphaUI] RenderTarget creado: {full_path}")
    return rt


def create_widget_blueprint(wbp_name, cpp_class_path):
    ensure_dir(UI_PKG)
    full_path = f"{UI_PKG}/{wbp_name}"
    parent_cls = unreal.load_class(None, cpp_class_path)
    if not parent_cls:
        unreal.log_warning(f"[AlphaUI] No se pudo cargar clase padre C++: {cpp_class_path}")
        return None

    if unreal.EditorAssetLibrary.does_asset_exist(full_path):
        wbp = unreal.EditorAssetLibrary.load_asset(full_path)
    else:
        factory = unreal.WidgetBlueprintFactory()
        factory.set_editor_property("parent_class", parent_cls)
        wbp = unreal.AssetToolsHelpers.get_asset_tools().create_asset(
            wbp_name, UI_PKG, unreal.WidgetBlueprint, factory
        )

    if wbp:
        unreal.BlueprintEditorLibrary.compile_blueprint(wbp)
        unreal.EditorAssetLibrary.save_loaded_asset(wbp)
        unreal.log(f"[AlphaUI] WidgetBlueprint listo: {full_path} (padre: {cpp_class_path})")
    return wbp


def build_mateo_preview_stage_bp(rt_asset):
    ensure_dir(UI_PKG)
    bp_name = "BP_MateoPreviewStage"
    full_path = f"{UI_PKG}/{bp_name}"
    parent_cls = unreal.load_class(None, "/Script/AlphaUE5.AlphaPreviewStage")
    if not parent_cls:
        unreal.log_warning("[AlphaUI] No se pudo cargar /Script/AlphaUE5.AlphaPreviewStage")
        return None

    if unreal.EditorAssetLibrary.does_asset_exist(full_path):
        bp = unreal.EditorAssetLibrary.load_asset(full_path)
    else:
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class", parent_cls)
        bp = unreal.AssetToolsHelpers.get_asset_tools().create_asset(
            bp_name, UI_PKG, unreal.Blueprint, factory
        )

    if bp:
        gen_cls = bp.generated_class()
        if gen_cls:
            cdo = unreal.get_default_object(gen_cls)
            if cdo and rt_asset:
                cdo.set_editor_property("render_target", rt_asset)
                sc = cdo.get_editor_property("scene_capture")
                if sc:
                    sc.set_editor_property("texture_target", rt_asset)
                mateo_mesh = unreal.EditorAssetLibrary.load_asset("/Game/Characters/Mateo/SM_MateoReyes")
                pm = cdo.get_editor_property("preview_mesh")
                if mateo_mesh and pm:
                    pm.set_static_mesh(mateo_mesh)
        unreal.BlueprintEditorLibrary.compile_blueprint(bp)
        unreal.EditorAssetLibrary.save_loaded_asset(bp)
        unreal.log(f"[AlphaUI] Escena de captura 3D lista: {full_path} -> RT_MateoPreview")
    return bp


def main():
    build_film_grain_vignette_material()
    rt = build_mateo_render_target()

    create_widget_blueprint("WBP_TouchHUD", "/Script/AlphaUE5.AlphaTouchHUDWidget")
    create_widget_blueprint("WBP_InventoryMenu", "/Script/AlphaUE5.AlphaInventoryWidget")
    create_widget_blueprint("WBP_InspectModal", "/Script/AlphaUE5.AlphaInspectModalWidget")

    build_mateo_preview_stage_bp(rt)
    unreal.log("[AlphaUI] Todos los assets de UI/UMG y el estudio de Mateo Reyes están listos en /Game/UI/.")


if __name__ == "__main__":
    main()
