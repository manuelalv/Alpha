#!/usr/bin/env python3
"""
AlphaUE5 — Script Python Headless para UnrealEditor-Cmd:
Construcción procedural del mapa /Game/Maps/PabellonAlpha (Planta 1 — Sanatorio Santa Clara).

Reproduce fielmente las 5 salas reales de Alpha v0.6.0:
  1) Pasillo Central (X: -2.3..+2.3 m, Z_godot: -22.1..+12.1 m)
  2) Enfermería — Este Sur (Casillero #02 -> Key_407)
  3) Sala de Archivos — Oeste Centro (Casillero #02 -> Key_Master_Archives)
  4) Habitación 407 — Cuarto de Clara — Oeste Norte (cerrada con Key_407)
  5) Ala de Aislamiento / Otherworld — Este Norte (Camilla Ala Este -> Key_Master_Isolation)
  + Reja Norte (requiere Key_Master_Archives + Key_Master_Isolation)
  + Props, decals de humedad/charcos/sangre, luces fluorescentes, niebla exponencial y PlayerStart.

Ejecución en UE5 headless:
  UnrealEditor-Cmd AlphaUE5/AlphaUE5.uproject -run=pythonscript \
    -script=AlphaUE5/Tools/build_pabellon_alpha.py -nop4 -unattended -nosplash -NullRHI
"""
import unreal

MAP_PATH = "/Game/Maps/PabellonAlpha"
CUBE_MESH_PATH = "/Engine/BasicShapes/Cube"
H_M = 3.2  # Altura de techo en metros (320 cm)


def g2u(gx, gy, gz):
    """Convierte metros Godot (X, Y_up, Z) -> centímetros UE5 (X, -Z, Y_up)."""
    return unreal.Vector(gx * 100.0, -gz * 100.0, gy * 100.0)


def g2u_scale(sx, sy, sz):
    """Escala de cubo unitario UE5 (100x100x100 cm) a partir de dimensiones Godot en metros."""
    return unreal.Vector(sx, sz, sy)


def spawn_actor(actor_class, loc, rot=None, label=None):
    subsys = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    actor = subsys.spawn_actor_from_class(actor_class, loc, rot or unreal.Rotator(0.0, 0.0, 0.0))
    if actor and label:
        actor.set_actor_label(label)
    return actor


def load_class(class_path):
    cls = unreal.load_class(None, class_path)
    if not cls:
        unreal.log_warning(f"[AlphaMap] No se pudo cargar clase C++: {class_path}")
    return cls


def spawn_box(center_g, size_g, mat, label, cube_mesh):
    actor = spawn_actor(unreal.StaticMeshActor, g2u(*center_g), unreal.Rotator(0.0, 0.0, 0.0), label)
    if not actor:
        return None
    smc = actor.static_mesh_component
    smc.set_static_mesh(cube_mesh)
    if mat:
        smc.set_material(0, mat)
    actor.set_actor_scale3d(g2u_scale(*size_g))
    smc.set_mobility(unreal.ComponentMobility.STATIC)
    return actor


def build_wall_with_doorway(x_m, z_start, z_end, door_z, mat, prefix, cube_mesh):
    door_half_w = 0.66
    door_h = 2.32
    wall_t = 0.25

    seg1_len = (door_z - door_half_w) - z_start
    if seg1_len > 0.05:
        z_mid = z_start + seg1_len * 0.5
        spawn_box((x_m, H_M * 0.5, z_mid), (wall_t, H_M, seg1_len), mat, f"{prefix}_SegA", cube_mesh)

    seg2_start = door_z + door_half_w
    seg2_len = z_end - seg2_start
    if seg2_len > 0.05:
        z_mid = seg2_start + seg2_len * 0.5
        spawn_box((x_m, H_M * 0.5, z_mid), (wall_t, H_M, seg2_len), mat, f"{prefix}_SegB", cube_mesh)

    # Dintel sobre el hueco de la puerta
    lintel_h = H_M - door_h
    if lintel_h > 0.05:
        spawn_box(
            (x_m, door_h + lintel_h * 0.5, door_z),
            (wall_t, lintel_h, door_half_w * 2.0),
            mat,
            f"{prefix}_Lintel",
            cube_mesh,
        )


def spawn_static_prop(mesh_path, pos_g, yaw_deg=0.0, scale=(1.0, 1.0, 1.0), label="Prop"):
    mesh = unreal.EditorAssetLibrary.load_asset(mesh_path)
    if not mesh:
        unreal.log_warning(f"[AlphaMap] Malla no encontrada: {mesh_path}")
        return None
    actor = spawn_actor(unreal.StaticMeshActor, g2u(*pos_g), unreal.Rotator(0.0, yaw_deg, 0.0), label)
    if actor:
        actor.static_mesh_component.set_static_mesh(mesh)
        actor.set_actor_scale3d(unreal.Vector(*scale))
        actor.static_mesh_component.set_mobility(unreal.ComponentMobility.STATIC)
    return actor


def set_bool_prop(obj, stripped_name, value):
    for prop in (stripped_name, f"b_{stripped_name}"):
        try:
            obj.set_editor_property(prop, bool(value))
            return
        except Exception:
            pass
    unreal.log_warning(f"[AlphaMap] Propiedad bool no encontrada en {obj.get_name()}: {stripped_name}")


def spawn_door(door_cls, pos_g, yaw_deg, door_id, label, locked=False, sealed=False,
               req_key="", lock_msg="", north_gate=False, triggers_otherworld=False):
    if not door_cls:
        return None
    actor = spawn_actor(door_cls, g2u(*pos_g), unreal.Rotator(0.0, yaw_deg, 0.0), f"Door_{door_id}")
    if not actor:
        return None
    actor.set_editor_property("door_id", door_id)
    actor.set_editor_property("door_label", label)
    set_bool_prop(actor, "is_locked", locked)
    set_bool_prop(actor, "permanently_sealed", sealed)
    if req_key:
        actor.set_editor_property("required_key_id", req_key)
    if lock_msg:
        actor.set_editor_property("locked_message", lock_msg)
    set_bool_prop(actor, "requires_north_gate_master_keys", north_gate)
    set_bool_prop(actor, "triggers_otherworld_on_open", triggers_otherworld)
    if north_gate:
        fence_mesh = unreal.EditorAssetLibrary.load_asset("/Game/Environment/PabellonAlpha/SM_ChainlinkFence")
        if fence_mesh:
            leaf = actor.get_editor_property("door_leaf_mesh")
            if leaf:
                leaf.set_static_mesh(fence_mesh)
                leaf.set_relative_scale3d(unreal.Vector(1.35, 1.0, 1.15))
    return actor


def spawn_locker(locker_cls, pos_g, yaw_deg, label, jammed=False,
                 key_id="", key_name="", key_desc="", key_secret="", empty_msg=""):
    if not locker_cls:
        return None
    actor = spawn_actor(locker_cls, g2u(*pos_g), unreal.Rotator(0.0, yaw_deg, 0.0), label)
    if not actor:
        return None
    actor.set_editor_property("locker_label", label)
    set_bool_prop(actor, "is_jammed", jammed)
    if key_id:
        actor.set_editor_property("hidden_key_id", key_id)
        actor.set_editor_property("hidden_key_display_name", key_name)
        actor.set_editor_property("hidden_key_description", key_desc)
        actor.set_editor_property("hidden_key_secret_note", key_secret)
    if empty_msg:
        actor.set_editor_property("empty_message", empty_msg)
    return actor


def spawn_hidden_pickup(pickup_cls, pos_g, prompt, label, key_id="", key_name="", key_desc="",
                        key_secret="", doc_id="", doc_title="", doc_body=""):
    if not pickup_cls:
        return None
    actor = spawn_actor(pickup_cls, g2u(*pos_g), unreal.Rotator(0.0, 0.0, 0.0), label)
    if not actor:
        return None
    actor.set_editor_property("interaction_prompt", prompt)
    if key_id:
        actor.set_editor_property("granted_key_id", key_id)
        actor.set_editor_property("key_display_name", key_name)
        actor.set_editor_property("key_description", key_desc)
        actor.set_editor_property("key_secret_note", key_secret)
    if doc_id:
        actor.set_editor_property("document_id", doc_id)
        actor.set_editor_property("document_title", doc_title)
        actor.set_editor_property("document_body", doc_body)
    return actor


def spawn_decal(pos_g, rot_deg, size_cm, mat_path, label):
    mat = unreal.EditorAssetLibrary.load_asset(mat_path)
    if not mat:
        return None
    actor = spawn_actor(unreal.DecalActor, g2u(*pos_g), unreal.Rotator(*rot_deg), label)
    if actor:
        comp = actor.decal
        comp.set_decal_material(mat)
        comp.set_editor_property("decal_size", unreal.Vector(*size_cm))
    return actor


def spawn_fluorescent_light(pos_g, yaw_deg, color_rgb, intensity_lm, radius_cm, label):
    spawn_static_prop(
        "/Game/Environment/PabellonAlpha/SM_FluorescentFixture",
        (pos_g[0], H_M - 0.14, pos_g[2]),
        yaw_deg=yaw_deg,
        label=f"{label}_Fixture",
    )
    light = spawn_actor(unreal.PointLight, g2u(pos_g[0], H_M - 0.45, pos_g[2]), label=f"{label}_Light")
    if light:
        plc = light.point_light_component
        plc.set_intensity_units(unreal.LightUnits.LUMENS)
        plc.set_light_color(unreal.LinearColor(*color_rgb, 1.0))
        plc.set_intensity(intensity_lm)
        plc.set_attenuation_radius(radius_cm)
        # Sombras dinámicas reservadas exclusivamente para la linterna del jugador en móvil
        plc.set_cast_shadows(False)
        plc.set_mobility(unreal.ComponentMobility.STATIONARY)
    return light


def build_level():
    if not unreal.EditorAssetLibrary.does_directory_exist("/Game/Maps"):
        unreal.EditorAssetLibrary.make_directory("/Game/Maps")

    level_subsys = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    if unreal.EditorAssetLibrary.does_asset_exist(MAP_PATH):
        unreal.EditorAssetLibrary.delete_asset(MAP_PATH)
    level_subsys.new_level(MAP_PATH)

    cube_mesh = unreal.EditorAssetLibrary.load_asset(CUBE_MESH_PATH)
    mat_floor = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Instances/MI_FloorTile")
    mat_wall = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Instances/MI_WallHospital")
    mat_rust = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Instances/MI_WallRust")
    mat_ceil = unreal.EditorAssetLibrary.load_asset("/Game/Materials/Instances/MI_CeilingConcrete")

    door_cls = load_class("/Script/AlphaUE5.AlphaInteractiveDoor")
    locker_cls = load_class("/Script/AlphaUE5.AlphaInteractiveLocker")
    pickup_cls = load_class("/Script/AlphaUE5.AlphaHiddenPickup")

    # =========================================================================
    # 1. PASILLO CENTRAL (X: -2.3..+2.3, Z: -22.1..+12.1)
    # =========================================================================
    spawn_box((0.0, -0.1, -5.0), (4.6, 0.2, 34.4), mat_floor, "Corridor_Floor", cube_mesh)
    spawn_box((0.0, H_M + 0.1, -5.0), (4.6, 0.2, 34.4), mat_ceil, "Corridor_Ceiling", cube_mesh)
    spawn_box((0.0, H_M * 0.5, 12.1), (4.6, H_M, 0.25), mat_wall, "Corridor_SouthWall", cube_mesh)
    spawn_box((0.0, H_M * 0.5, -22.1), (4.6, H_M, 0.25), mat_rust, "Corridor_NorthWall", cube_mesh)

    build_wall_with_doorway(-2.3, -22.1, -5.0, -10.4, mat_wall, "WallW_Room407", cube_mesh)
    build_wall_with_doorway(-2.3, -5.0, 12.1, 0.0, mat_wall, "WallW_Archives", cube_mesh)
    build_wall_with_doorway(2.3, -22.1, -2.0, -10.0, mat_wall, "WallE_Isolation", cube_mesh)
    build_wall_with_doorway(2.3, -2.0, 12.1, 7.1, mat_wall, "WallE_Infirmary", cube_mesh)

    # =========================================================================
    # 2. ENFERMERÍA — ESTE SUR (X: +2.3..+9.2, Z: +4.0..+10.2)
    # =========================================================================
    spawn_box((5.75, -0.1, 7.1), (7.1, 0.2, 6.4), mat_floor, "Infirmary_Floor", cube_mesh)
    spawn_box((5.75, H_M + 0.1, 7.1), (7.1, 0.2, 6.4), mat_ceil, "Infirmary_Ceiling", cube_mesh)
    spawn_box((9.2, H_M * 0.5, 7.1), (0.25, H_M, 6.4), mat_wall, "Infirmary_WallE", cube_mesh)
    spawn_box((5.75, H_M * 0.5, 10.2), (7.1, H_M, 0.25), mat_wall, "Infirmary_WallS", cube_mesh)
    spawn_box((5.75, H_M * 0.5, 4.0), (7.1, H_M, 0.25), mat_wall, "Infirmary_WallN", cube_mesh)

    # =========================================================================
    # 3. SALA DE ARCHIVOS — OESTE CENTRO (X: -9.3..-2.3, Z: -3.1..+3.1)
    # =========================================================================
    spawn_box((-5.8, -0.1, 0.0), (7.2, 0.2, 6.4), mat_floor, "Archives_Floor", cube_mesh)
    spawn_box((-5.8, H_M + 0.1, 0.0), (7.2, 0.2, 6.4), mat_ceil, "Archives_Ceiling", cube_mesh)
    spawn_box((-9.3, H_M * 0.5, 0.0), (0.25, H_M, 6.4), mat_wall, "Archives_WallW", cube_mesh)
    spawn_box((-5.8, H_M * 0.5, 3.1), (7.2, H_M, 0.25), mat_wall, "Archives_WallS", cube_mesh)
    spawn_box((-5.8, H_M * 0.5, -3.1), (7.2, H_M, 0.25), mat_wall, "Archives_WallN", cube_mesh)

    # =========================================================================
    # 4. HABITACIÓN 407 — CUARTO DE CLARA — OESTE NORTE (X: -9.3..-2.3, Z: -13.5..-7.3)
    # =========================================================================
    spawn_box((-5.8, -0.1, -10.4), (7.2, 0.2, 6.4), mat_floor, "Room407_Floor", cube_mesh)
    spawn_box((-5.8, H_M + 0.1, -10.4), (7.2, 0.2, 6.4), mat_ceil, "Room407_Ceiling", cube_mesh)
    spawn_box((-9.3, H_M * 0.5, -10.4), (0.25, H_M, 6.4), mat_wall, "Room407_WallW", cube_mesh)
    spawn_box((-5.8, H_M * 0.5, -7.3), (7.2, H_M, 0.25), mat_wall, "Room407_WallS", cube_mesh)
    spawn_box((-5.8, H_M * 0.5, -13.5), (7.2, H_M, 0.25), mat_wall, "Room407_WallN", cube_mesh)

    # =========================================================================
    # 5. ALA DE AISLAMIENTO / OTHERWORLD — ESTE NORTE (X: +2.3..+9.8, Z: -13.1..-6.9)
    # =========================================================================
    spawn_box((6.05, -0.1, -10.0), (7.6, 0.2, 6.4), mat_rust, "Isolation_Floor", cube_mesh)
    spawn_box((6.05, H_M + 0.1, -10.0), (7.6, 0.2, 6.4), mat_ceil, "Isolation_Ceiling", cube_mesh)
    spawn_box((9.8, H_M * 0.5, -10.0), (0.25, H_M, 6.4), mat_rust, "Isolation_WallE", cube_mesh)
    spawn_box((6.05, H_M * 0.5, -6.9), (7.6, H_M, 0.25), mat_rust, "Isolation_WallS", cube_mesh)
    spawn_box((6.05, H_M * 0.5, -13.1), (7.6, H_M, 0.25), mat_rust, "Isolation_WallN", cube_mesh)

    # =========================================================================
    # PUERTAS INTERACTIVAS + REJA NORTE
    # =========================================================================
    spawn_door(door_cls, (2.3, 0.0, 7.1), -90.0, "infirmary", "Puerta de Enfermeria")
    spawn_door(door_cls, (-2.3, 0.0, 0.0), 90.0, "archives", "Puerta de Archivos")
    spawn_door(door_cls, (2.3, 0.0, -10.0), -90.0, "isolation", "Puerta de Aislamiento", triggers_otherworld=True)
    spawn_door(
        door_cls, (-2.3, 0.0, -10.4), 90.0, "room407", "Habitacion 407 (Clara)",
        locked=True, req_key="Key_407",
        lock_msg="Cerrada con llave. Requiere la Llave de la Habitacion 407 (busca en Enfermeria)."
    )
    spawn_door(
        door_cls, (0.0, 0.0, 11.95), 0.0, "south_exit", "Acceso Sur",
        locked=True, sealed=True,
        lock_msg="El cerrojo de acero se sello desde afuera. No puedes volver atras."
    )
    spawn_door(
        door_cls, (0.0, 0.0, -18.5), 0.0, "north_gate", "Reja Norte",
        locked=True, north_gate=True,
        lock_msg="Cerrada con dos candados maestros (Archivos y Aislamiento)."
    )

    # =========================================================================
    # 9 CASILLEROS INTERACTIVOS (con llaves exactas en Enfermería #02 y Archivos #02)
    # =========================================================================
    spawn_locker(locker_cls, (-1.92, 0.0, 4.4), 90.0, "Casillero_Pasillo_01", jammed=True)
    spawn_locker(locker_cls, (-1.92, 0.0, 3.6), 90.0, "Casillero_Pasillo_02", jammed=True)

    spawn_locker(locker_cls, (8.75, 0.0, 5.5), -90.0, "Casillero_Enfermeria_01", jammed=True)
    spawn_locker(
        locker_cls, (8.75, 0.0, 6.3), -90.0, "Casillero_Enfermeria_02", jammed=False,
        key_id="Key_407",
        key_name="Llave Habitacion 407",
        key_desc="Encontrada en el Casillero #02 de Enfermeria. Abre el Cuarto 407 de Clara.",
        key_secret="Etiqueta metalica: 'CUARTO 407 — CLARA REYES (ALA OESTE NORTE)'."
    )
    spawn_locker(locker_cls, (8.75, 0.0, 7.1), -90.0, "Casillero_Enfermeria_03", jammed=True)

    spawn_locker(locker_cls, (-8.8, 0.0, -1.6), 90.0, "Casillero_Archivos_01", jammed=True)
    spawn_locker(
        locker_cls, (-8.8, 0.0, -0.8), 90.0, "Casillero_Archivos_02", jammed=False,
        key_id="Key_Master_Archives",
        key_name="Llave Maestra — Archivos",
        key_desc="Oculta en el Casillero #02 de Archivos. Abre el primer candado de la Reja Norte.",
        key_secret="Muesca grabada en el metal: 'REJA NORTE — CANDADO I'."
    )
    spawn_locker(
        locker_cls, (-8.8, 0.0, 0.0), 90.0, "Casillero_Archivos_03", jammed=False,
        empty_msg="Casillero #03 vacio. En el interior alguien rayo: 'El central no esta trabado'."
    )

    spawn_locker(locker_cls, (9.35, 0.0, -12.0), -90.0, "Casillero_Aislamiento_01", jammed=True)

    # =========================================================================
    # PROPS DE ENTORNO + CAMILLA ALA ESTE (Key_Master_Isolation) + NOTAS
    # =========================================================================
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_HospitalGurney", (5.6, 0.0, 9.2), 90.0, label="Gurney_Infirmary")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_WoodenDesk", (5.2, 0.0, 4.9), 0.0, label="Desk_Infirmary")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_WoodenDesk", (-1.35, 0.0, 7.2), 90.0, label="Desk_Reception")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_WoodenDesk", (-6.0, 0.0, 2.3), 180.0, label="Desk_Archives")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_Wheelchair", (0.95, 0.0, -5.4), -135.0, label="Wheelchair_Corridor")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_Wheelchair", (-4.8, 0.0, -12.2), 35.0, label="Wheelchair_Room407")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_HospitalGurney", (-1.62, 0.0, -14.8), 6.0, label="Gurney_CorridorNorth")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_HospitalGurney", (5.6, 0.0, -7.8), 88.0, label="Gurney_East_Isolation")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_OldBarrel", (7.6, 0.0, -10.8), 0.0, label="Barrel_Isolation_01")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_OldBarrel", (8.5, 0.0, -8.3), 25.0, label="Barrel_Isolation_02")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_OldBarrel", (-4.2, 0.0, -2.3), 10.0, label="Barrel_Archives")
    spawn_static_prop("/Game/Props/Interactive/SM_PocketRadio", (7.6, 0.93, -10.8), -120.0, (1.1, 1.1, 1.1), label="Radio_Isolation")
    spawn_static_prop("/Game/Environment/PabellonAlpha/SM_ChainlinkFence", (9.45, 0.0, -10.0), 90.0, (1.8, 1.0, 1.2), label="Fence_IsolationWall")

    for idx, (px, pz, yaw) in enumerate([(-2.14, 7.6, 90.0), (-2.14, -5.8, 90.0), (2.14, 1.5, -90.0), (2.14, -15.5, -90.0)]):
        spawn_static_prop("/Game/Environment/PabellonAlpha/SM_WallPipes", (px, 0.0, pz), yaw, label=f"WallPipes_{idx + 1}")

    # Llave Maestra II oculta bajo el colchón de la Camilla Ala Este
    spawn_hidden_pickup(
        pickup_cls, (5.6, 0.9, -8.1),
        prompt="Revisar colchon rasgado de la camilla",
        label="Pickup_Key_Master_Isolation",
        key_id="Key_Master_Isolation",
        key_name="Llave Maestra — Aislamiento",
        key_desc="Escondida bajo el colchon rasgado de la camilla del Ala Este. Abre el segundo candado.",
        key_secret="Manchada de oxido carmesi: 'REJA NORTE — CANDADO II'."
    )

    # Documentos narrativos clave
    spawn_hidden_pickup(
        pickup_cls, (5.2, 0.9, 5.2),
        prompt="Leer Bitacora de Enfermeria",
        label="Note_Infirmary",
        doc_id="note_infirmary",
        doc_title="BITACORA DE ENFERMERIA — TURNO NOCTURNO",
        doc_body="Solo el casillero central de esta sala sigue abriendo. Dejamos ahi la Llave de la Habitacion 407."
    )
    spawn_hidden_pickup(
        pickup_cls, (-6.0, 0.9, 2.0),
        prompt="Leer Informe del Dr. Valdes",
        label="Note_DoctorValdes",
        doc_id="note_doctor",
        doc_title="INFORME CONFIDENCIAL — DR. VALDES",
        doc_body="Oculte la primera Llave Maestra dentro del Casillero #02 al fondo de Archivos."
    )
    spawn_hidden_pickup(
        pickup_cls, (-7.8, 0.9, -9.2),
        prompt="Leer Diario de Clara (Cuarto 407)",
        label="Note_ClaraDiary",
        doc_id="note_clara_diary",
        doc_title="DIARIO DE CLARA REYES — 19 DE OCTUBRE",
        doc_body="La niebla entro a las 03:17. Escondi la segunda Llave Maestra bajo el colchon rasgado de la camilla en el Ala Este."
    )

    # =========================================================================
    # DECALS DE ENTORNO (Charcos, sangre seca, humedad, vetas y papeles)
    # =========================================================================
    for idx, (px, pz, sz) in enumerate([(0.6, -4.0, 75), (-0.8, 3.0, 60), (0.9, -14.0, 85), (6.0, 8.2, 80), (6.5, -10.5, 95)]):
        spawn_decal((px, 0.02, pz), (-90.0, 0.0, 0.0), (16.0, sz, sz * 0.8), "/Game/Materials/Instances/MI_DecalPuddle", f"Decal_Puddle_{idx}")

    for idx, (px, pz, sx, sy) in enumerate([(0.3, -17.2, 80, 110), (-6.2, -10.8, 65, 80)]):
        spawn_decal((px, 0.02, pz), (-90.0, 20.0 * idx, 0.0), (16.0, sx, sy), "/Game/Materials/Instances/MI_DecalBlood", f"Decal_Blood_{idx}")

    for idx, (px, pz) in enumerate([(-0.9, 6.0), (1.0, -1.0), (-0.5, -8.0), (5.0, 6.0), (-7.0, -1.5)]):
        spawn_decal((px, 0.02, pz), (-90.0, 35.0 * idx, 0.0), (16.0, 85.0, 75.0), "/Game/Materials/Instances/MI_DecalStain", f"Decal_Stain_{idx}")

    for idx, wz in enumerate([8.5, 1.8, -5.0, -12.0, -18.0]):
        spawn_decal((-2.16, 1.8, wz), (0.0, 0.0, 0.0), (16.0, 90.0, 120.0), "/Game/Materials/Instances/MI_DecalStreaks", f"Decal_StreaksW_{idx}")
        spawn_decal((2.16, 1.8, wz - 1.2), (0.0, 180.0, 0.0), (16.0, 80.0, 120.0), "/Game/Materials/Instances/MI_DecalStreaks", f"Decal_StreaksE_{idx}")

    # =========================================================================
    # ILUMINACIÓN FLUORESCENTE CALIBRADA (LÚMENES), NIEBLA OSCURA Y EXPOSICIÓN
    # =========================================================================
    spawn_fluorescent_light((0.0, 0.0, 6.0), 90.0, (0.76, 0.86, 0.72), 210.0, 820.0, "Fluor_Corridor_S")
    spawn_fluorescent_light((0.0, 0.0, -2.0), 90.0, (0.72, 0.82, 0.68), 165.0, 800.0, "Fluor_Corridor_M")
    spawn_fluorescent_light((0.0, 0.0, -17.5), 90.0, (0.92, 0.48, 0.24), 250.0, 860.0, "Fluor_Corridor_N")
    spawn_fluorescent_light((5.8, 0.0, 7.1), 0.0, (0.74, 0.86, 0.80), 195.0, 780.0, "Fluor_Infirmary")
    spawn_fluorescent_light((-6.2, 0.0, 0.0), 0.0, (0.70, 0.78, 0.72), 185.0, 780.0, "Fluor_Archives")
    spawn_fluorescent_light((-5.8, 0.0, -10.4), 0.0, (0.84, 0.74, 0.60), 190.0, 760.0, "Fluor_Room407")
    spawn_fluorescent_light((7.4, 0.0, -10.0), 0.0, (0.94, 0.30, 0.14), 280.0, 880.0, "Fluor_Isolation")

    # Niebla exponencial oscura estilo Silent Hill (evita velo blanco brillante)
    fog = spawn_actor(unreal.ExponentialHeightFog, g2u(0.0, 1.5, -5.0), label="Fog_SilentHill")
    if fog:
        fc = fog.component
        fc.set_fog_density(0.020)
        fc.set_fog_inscattering_color(unreal.LinearColor(0.040, 0.055, 0.052, 1.0))
        fc.set_fog_max_opacity(0.86)
        fc.set_start_distance(160.0)

    # PostProcessVolume ilimitado con exposición bloqueada y bloom controlado
    ppv = spawn_actor(unreal.PostProcessVolume, g2u(0.0, 1.5, -5.0), label="PPV_HorrorExposureLock")
    if ppv:
        ppv.set_editor_property("unbound", True)
        settings = ppv.get_editor_property("settings")
        settings.set_editor_property("override_auto_exposure_min_brightness", True)
        settings.set_editor_property("override_auto_exposure_max_brightness", True)
        settings.set_editor_property("auto_exposure_min_brightness", 1.0)
        settings.set_editor_property("auto_exposure_max_brightness", 1.0)
        settings.set_editor_property("override_auto_exposure_bias", True)
        settings.set_editor_property("auto_exposure_bias", -0.35)
        settings.set_editor_property("override_bloom_intensity", True)
        settings.set_editor_property("bloom_intensity", 0.35)
        settings.set_editor_property("override_vignette_intensity", True)
        settings.set_editor_property("vignette_intensity", 0.58)
        ppv.set_editor_property("settings", settings)

    # PlayerStart en el extremo sur del Pasillo Central mirando hacia el Norte (-Z Godot -> +Y UE5)
    spawn_actor(unreal.PlayerStart, g2u(0.0, 0.95, 9.6), unreal.Rotator(0.0, 90.0, 0.0), "PlayerStart_PabellonAlpha")

    level_subsys.save_current_level()
    unreal.log(f"[AlphaMap] Mapa {MAP_PATH} construido y guardado con iluminación calibrada, 5 salas, puertas, 9 casilleros y llaves.")


if __name__ == "__main__":
    build_level()
