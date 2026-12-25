#!/usr/bin/env python3
"""
AlphaUE5 — Puente de exportación Blender / Texturas / Audio hacia Unreal Engine 5.

Ejecuta:
  1) tools/generate_v06_textures.py (decals RGBA) y recopila texturas PBR, iconos UI y audio Mixkit
     en AlphaUE5/RawAssets/{Textures,Audio}/.
  2) En Blender headless: tools/generate_mateo.py, tools/generate_v05_interactive.py y
     tools/generate_assets.py exportando todos los modelos en FBX nativo para UE5:
       - Escala real en centímetros (1.0 m -> 100.0 cm, UnitScaleFactor = 1.0)
       - Suavizado por caras (mesh_smooth_type='FACE')
       - Pivotes de bisagra respetados en origen local (0, 0, 0) para puertas y casilleros
       - Sockets UE5 embebidos (SOCKET_DoorHinge en SM_LockerFrame con offset frontal 25.6 cm
         equivalente a z = +0.256 m en Godot, y en SM_DoorFrame a -54.0 cm)
  3) Genera AlphaUE5/RawAssets/ue5_import_manifest.json para la importación headless de Fase 2.

Uso:
  /usr/bin/python3 tools/export_ue5_assets.py
"""
import json
import os
import shutil
import subprocess
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
UE5_ROOT_DIR = os.path.join(REPO_ROOT, "AlphaUE5")
RAW_DIR = os.path.join(UE5_ROOT_DIR, "RawAssets")
MODELS_RAW = os.path.join(RAW_DIR, "Models")
TEX_RAW = os.path.join(RAW_DIR, "Textures")
AUDIO_RAW = os.path.join(RAW_DIR, "Audio", "Mixkit")

# Mapeo GLB de origen -> (subcarpeta en RawAssets/Models, nombre FBX UE5, ruta destino /Game/...)
MODEL_MAP = {
    "mateo_character.glb": ("Characters/Mateo", "SM_MateoReyes.fbx", "/Game/Characters/Mateo"),
    "locker_frame.glb": ("Props/Interactive", "SM_LockerFrame.fbx", "/Game/Props/Interactive"),
    "locker_door.glb": ("Props/Interactive", "SM_LockerDoor.fbx", "/Game/Props/Interactive"),
    "door_frame.glb": ("Props/Interactive", "SM_DoorFrame.fbx", "/Game/Props/Interactive"),
    "door_leaf.glb": ("Props/Interactive", "SM_DoorLeaf.fbx", "/Game/Props/Interactive"),
    "inspect_flashlight.glb": ("Props/Interactive", "SM_InspectFlashlight.fbx", "/Game/Props/Interactive"),
    "inspect_slip407.glb": ("Props/Interactive", "SM_InspectSlip407.fbx", "/Game/Props/Interactive"),
    "pocket_radio.glb": ("Props/Interactive", "SM_PocketRadio.fbx", "/Game/Props/Interactive"),
    "key_item.glb": ("Props/Interactive", "SM_KeyItem.fbx", "/Game/Props/Interactive"),
    "rusty_locker.glb": ("Environment", "SM_RustyLocker.fbx", "/Game/Environment/PabellonAlpha"),
    "chainlink_fence.glb": ("Environment", "SM_ChainlinkFence.fbx", "/Game/Environment/PabellonAlpha"),
    "old_barrel.glb": ("Environment", "SM_OldBarrel.fbx", "/Game/Environment/PabellonAlpha"),
    "hospital_door.glb": ("Environment", "SM_HospitalDoor.fbx", "/Game/Environment/PabellonAlpha"),
    "fluorescent_fixture.glb": ("Environment", "SM_FluorescentFixture.fbx", "/Game/Environment/PabellonAlpha"),
    "wheelchair.glb": ("Environment", "SM_Wheelchair.fbx", "/Game/Environment/PabellonAlpha"),
    "hospital_gurney.glb": ("Environment", "SM_HospitalGurney.fbx", "/Game/Environment/PabellonAlpha"),
    "wooden_desk.glb": ("Environment", "SM_WoodenDesk.fbx", "/Game/Environment/PabellonAlpha"),
    "wall_pipes.glb": ("Environment", "SM_WallPipes.fbx", "/Game/Environment/PabellonAlpha"),
    "stalker_entity.glb": ("Characters", "SM_StalkerEntity.fbx", "/Game/Characters"),
}

# Sockets UE5 en coordenadas de Blender (metros) antes de escalar x100 -> cm:
# En locker_frame.glb: el fondo está en Y=+0.24 m y el frente abierto en Y=-0.25 m
# (al exportar glTF a Godot se invertía a Z=+0.256 m; en UE5 equivale a 25.6 cm hacia el frente).
SOCKETS_METERS = {
    "locker_frame.glb": [
        ("SOCKET_DoorHinge", (-0.26, -0.256, 0.0)),
        ("SOCKET_HiddenItem", (0.02, -0.04, 1.01)),
    ],
    "door_frame.glb": [
        ("SOCKET_DoorHinge", (-0.54, 0.0, 0.0)),
    ],
}


def run_blender_phase():
    import bpy

    if SCRIPT_DIR not in sys.path:
        sys.path.insert(0, SCRIPT_DIR)

    exported_records = []

    def add_sockets(glb_name):
        for sock_name, loc in SOCKETS_METERS.get(glb_name, []):
            empty = bpy.data.objects.new(sock_name, None)
            empty.empty_display_type = "PLAIN_AXES"
            empty.empty_display_size = 0.10
            empty.location = loc
            bpy.context.scene.collection.objects.link(empty)

    def export_current_scene_fbx(glb_name):
        if glb_name not in MODEL_MAP:
            print(f"[UE5 Bridge] Aviso: {glb_name} no está en MODEL_MAP, se omite.")
            return
        sub_dir, fbx_name, ue_dest = MODEL_MAP[glb_name]
        out_dir = os.path.join(MODELS_RAW, sub_dir)
        os.makedirs(out_dir, exist_ok=True)
        out_path = os.path.join(out_dir, fbx_name)

        # Inyectar sockets UE5 en coordenadas locales en metros antes de escalar a cm
        add_sockets(glb_name)

        # Unidad métrica en centímetros (scale_length = 0.01) + conversión explícita 1.0m -> 100.0cm
        bpy.context.scene.unit_settings.system = "METRIC"
        bpy.context.scene.unit_settings.scale_length = 0.01

        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        empties = [o for o in bpy.data.objects if o.type == "EMPTY"]

        # Triangulamos solo caras n-gon (>4 vértices, ej. tapas de cilindros) para exportar
        # espacio tangente limpio a UE5 sin avisos, y aseguramos suavizado por caras
        import bmesh

        for o in meshes:
            ngons = [p for p in o.data.polygons if len(p.vertices) > 4]
            if ngons:
                bm = bmesh.new()
                bm.from_mesh(o.data)
                bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
                bm.to_mesh(o.data)
                bm.free()
                o.data.update()
            for poly in o.data.polygons:
                poly.use_smooth = True
            o.location = (o.location.x * 100.0, o.location.y * 100.0, o.location.z * 100.0)
            o.scale = (o.scale.x * 100.0, o.scale.y * 100.0, o.scale.z * 100.0)

        for e in empties:
            e.location = (e.location.x * 100.0, e.location.y * 100.0, e.location.z * 100.0)
            e.empty_display_size = e.empty_display_size * 100.0

        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        if meshes:
            bpy.context.view_layer.objects.active = meshes[0]
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

        # Seleccionar mallas y sockets para exportar a FBX
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes + empties:
            o.select_set(True)

        bpy.ops.export_scene.fbx(
            filepath=out_path,
            use_selection=True,
            axis_forward="-Y",
            axis_up="Z",
            global_scale=1.0,
            apply_unit_scale=True,
            apply_scale_options="FBX_SCALE_ALL",
            mesh_smooth_type="FACE",
            use_mesh_modifiers=True,
            use_tspace=True,
            add_leaf_bones=False,
            bake_space_transform=True,
            path_mode="AUTO",
            embed_textures=False,
        )

        # Calcular caja delimitadora en cm para el manifiesto de verificación
        from mathutils import Vector

        pts = []
        for o in meshes:
            for c in o.bound_box:
                pts.append(o.matrix_world @ Vector(c))
        if pts:
            dims_cm = [
                round(max(p.x for p in pts) - min(p.x for p in pts), 2),
                round(max(p.y for p in pts) - min(p.y for p in pts), 2),
                round(max(p.z for p in pts) - min(p.z for p in pts), 2),
            ]
        else:
            dims_cm = [0.0, 0.0, 0.0]

        rec = {
            "source_glb": glb_name,
            "fbx_relpath": os.path.relpath(out_path, UE5_ROOT_DIR),
            "ue_content_path": ue_dest,
            "dimensions_cm": dims_cm,
            "sockets_cm": [
                {"name": n, "location_cm": [round(v * 100.0, 2) for v in loc]}
                for n, loc in SOCKETS_METERS.get(glb_name, [])
            ],
            "pivot_note": (
                "Left hinge at local origin (0,0,0)"
                if glb_name in ("locker_door.glb", "door_leaf.glb")
                else "Base centered at (0,0,0)"
            ),
        }
        exported_records.append(rec)
        print(f"[UE5 FBX] {fbx_name:26s} -> {dims_cm} cm  ({ue_dest})")

    # 1. Mateo Reyes (generate_mateo.py)
    import generate_mateo

    tmp_glb_dir = "/tmp/alpha_ue5_bridge_tmp"
    os.makedirs(tmp_glb_dir, exist_ok=True)
    generate_mateo.OUT_DIR = tmp_glb_dir
    generate_mateo.build()
    export_current_scene_fbx("mateo_character.glb")

    # 2. Interactivos e inspección 3D (generate_v05_interactive.py)
    import generate_v05_interactive

    generate_v05_interactive.export_glb = export_current_scene_fbx
    generate_v05_interactive.build_locker_parts()
    generate_v05_interactive.build_door_parts()
    generate_v05_interactive.build_inspect_items()

    # 3. Props y entorno base (generate_assets.py)
    import generate_assets

    generate_assets.export_glb = export_current_scene_fbx
    generate_assets.build_rusty_locker()
    generate_assets.build_chainlink_fence()
    generate_assets.build_old_barrel()
    generate_assets.build_pocket_radio()
    generate_assets.build_hospital_door()
    generate_assets.build_key_item()
    generate_assets.build_fluorescent_fixture()
    generate_assets.build_stalker_entity()
    generate_assets.build_wheelchair()
    generate_assets.build_hospital_gurney()
    generate_assets.build_wooden_desk()
    generate_assets.build_wall_pipes()

    shutil.rmtree(tmp_glb_dir, ignore_errors=True)

    # Guardar resultados parciales de modelos para que la fase principal construya el manifiesto completo
    models_manifest_path = os.path.join(RAW_DIR, "_models_manifest.json")
    with open(models_manifest_path, "w", encoding="utf-8") as f:
        json.dump(exported_records, f, indent=2, ensure_ascii=False)
    print(f"[UE5 Bridge] Fase Blender completada: {len(exported_records)} modelos FBX exportados.")


def run_host_phase():
    os.makedirs(os.path.join(TEX_RAW, "PBR"), exist_ok=True)
    os.makedirs(os.path.join(TEX_RAW, "Decals"), exist_ok=True)
    os.makedirs(os.path.join(TEX_RAW, "UI"), exist_ok=True)
    os.makedirs(AUDIO_RAW, exist_ok=True)

    # 1. Ejecutar generate_v06_textures.py con Python del sistema (PIL + numpy)
    py_bin = "/usr/bin/python3" if os.path.exists("/usr/bin/python3") else sys.executable
    v06_tex_script = os.path.join(SCRIPT_DIR, "generate_v06_textures.py")
    print(f"[UE5 Bridge] Ejecutando {v06_tex_script}...")
    subprocess.run([py_bin, v06_tex_script], check=True)

    # 2. Copiar decals RGBA y texturas PBR a AlphaUE5/RawAssets/Textures/
    src_tex_dir = os.path.join(REPO_ROOT, "assets", "textures")
    copied_decals = []
    copied_pbr = []
    for fname in sorted(os.listdir(src_tex_dir)):
        if not fname.endswith(".png"):
            continue
        src = os.path.join(src_tex_dir, fname)
        if fname.startswith("decal_"):
            dst = os.path.join(TEX_RAW, "Decals", "T_" + fname)
            shutil.copy2(src, dst)
            copied_decals.append({
                "file": os.path.relpath(dst, UE5_ROOT_DIR),
                "ue_content_path": "/Game/Materials/Decals",
                "compression": "TC_Default",
                "srgb": True,
            })
        else:
            dst = os.path.join(TEX_RAW, "PBR", "T_" + fname)
            shutil.copy2(src, dst)
            is_normal = "_normal" in fname
            is_linear = any(k in fname for k in ("_roughness", "_ao", "_height"))
            copied_pbr.append({
                "file": os.path.relpath(dst, UE5_ROOT_DIR),
                "ue_content_path": "/Game/Materials/Textures",
                "compression": "TC_Normalmap" if is_normal else ("TC_Masks" if is_linear else "TC_Default"),
                "srgb": not (is_normal or is_linear),
            })

    # 3. Copiar iconos de inventario 3D renderizados a AlphaUE5/RawAssets/Textures/UI/
    src_icons_dir = os.path.join(REPO_ROOT, "assets", "icons", "items")
    copied_ui = []
    if os.path.isdir(src_icons_dir):
        for fname in sorted(os.listdir(src_icons_dir)):
            if not fname.endswith(".png"):
                continue
            if fname.startswith("r_") or fname == "item_map.png":
                src = os.path.join(src_icons_dir, fname)
                dst = os.path.join(TEX_RAW, "UI", "T_UI_" + fname)
                shutil.copy2(src, dst)
                copied_ui.append({
                    "file": os.path.relpath(dst, UE5_ROOT_DIR),
                    "ue_content_path": "/Game/UI/Inventory",
                    "compression": "TC_UserInterface2D",
                    "srgb": True,
                })

    # 4. Copiar audio WAV (Mixkit + auxiliares) a AlphaUE5/RawAssets/Audio/Mixkit/
    src_audio_dir = os.path.join(REPO_ROOT, "assets", "audio")
    copied_audio = []
    if os.path.isdir(src_audio_dir):
        for fname in sorted(os.listdir(src_audio_dir)):
            if not fname.endswith(".wav"):
                continue
            src = os.path.join(src_audio_dir, fname)
            dst = os.path.join(AUDIO_RAW, "SFX_" + fname)
            shutil.copy2(src, dst)
            copied_audio.append({
                "file": os.path.relpath(dst, UE5_ROOT_DIR),
                "ue_content_path": "/Game/Audio/Mixkit",
            })

    # 5. Lanzar Blender en modo headless para exportar todos los FBX
    print("[UE5 Bridge] Lanzando Blender headless para exportación FBX (escala 100.0 cm, FACE smoothing)...")
    cmd = [
        "blender",
        "--background",
        "--python",
        os.path.abspath(__file__),
        "--",
        "--blender-phase",
    ]
    subprocess.run(cmd, check=True)

    # 6. Consolidar el manifiesto final para la importación headless de Fase 2
    models_manifest_path = os.path.join(RAW_DIR, "_models_manifest.json")
    with open(models_manifest_path, "r", encoding="utf-8") as f:
        models_records = json.load(f)
    os.remove(models_manifest_path)

    manifest = {
        "schema": "alpha_ue5_import_manifest_v1",
        "ue5_target_version": "5.4",
        "units": "centimeters (1.0m = 100.0cm, FBX UnitScaleFactor = 1.0)",
        "smoothing": "FACE",
        "hinge_pivots_cm": {
            "locker_door_socket_on_frame": {
                "socket": "SOCKET_DoorHinge",
                "front_offset_cm": 25.6,
                "left_offset_cm": -26.0,
                "open_yaw_deg": -104.0,
                "godot_reference": "z = +0.256m -> +25.6cm",
            },
            "door_leaf_socket_on_frame": {
                "socket": "SOCKET_DoorHinge",
                "left_offset_cm": -54.0,
                "open_yaw_deg": 92.0,
            },
        },
        "models": models_records,
        "textures_pbr": copied_pbr,
        "textures_decals": copied_decals,
        "textures_ui": copied_ui,
        "audio_wav": copied_audio,
    }

    manifest_path = os.path.join(RAW_DIR, "ue5_import_manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)

    print(
        f"[UE5 Bridge] COMPLETADO: {len(models_records)} FBX, "
        f"{len(copied_pbr)} PBR, {len(copied_decals)} decals RGBA, "
        f"{len(copied_ui)} iconos UI, {len(copied_audio)} WAV -> {manifest_path}"
    )


if __name__ == "__main__":
    if "--blender-phase" in sys.argv:
        run_blender_phase()
    else:
        run_host_phase()
