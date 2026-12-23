extends Node

signal settings_changed

const SAVE_PATH := "user://graphics_settings.cfg"

# Presets: 0 = Bajo, 1 = Medio, 2 = Alto, 3 = Ultra (PC)
var preset: int = 3
var resolution_scale: float = 1.0      # 0.70, 0.85, 1.0, 1.15
var ray_tracing_level: int = 2         # 0 = Off, 1 = Medio (POM), 2 = Alto (POM + Reflejos RT)
var shadow_quality: int = 2            # 0 = Off, 1 = Medio, 2 = Alto
var msaa_level: int = 2                # 0 = Off, 1 = 2x, 2 = 4x
var bloom_enabled: bool = true
var post_process_level: int = 2        # 0 = Bajo, 1 = Medio, 2 = Cinemático
var particles_level: int = 2           # 0 = Bajo, 1 = Medio, 2 = Alto
var show_fps: bool = false

func _ready() -> void:
	load_settings()
	apply_viewport_settings()

func apply_preset(p: int) -> void:
	preset = clampi(p, 0, 3)
	match preset:
		0: # Bajo
			resolution_scale = 0.70
			ray_tracing_level = 0
			shadow_quality = 0
			msaa_level = 0
			bloom_enabled = false
			post_process_level = 0
			particles_level = 0
		1: # Medio
			resolution_scale = 0.85
			ray_tracing_level = 1
			shadow_quality = 1
			msaa_level = 1
			bloom_enabled = true
			post_process_level = 1
			particles_level = 1
		2: # Alto
			resolution_scale = 1.0
			ray_tracing_level = 2
			shadow_quality = 2
			msaa_level = 1
			bloom_enabled = true
			post_process_level = 2
			particles_level = 2
		3: # Ultra (PC)
			resolution_scale = 1.0
			ray_tracing_level = 2
			shadow_quality = 2
			msaa_level = 2
			bloom_enabled = true
			post_process_level = 2
			particles_level = 2
	apply_viewport_settings()
	save_settings()
	settings_changed.emit()

func notify_changed() -> void:
	apply_viewport_settings()
	save_settings()
	settings_changed.emit()

func apply_viewport_settings() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	vp.scaling_3d_scale = resolution_scale
	match msaa_level:
		0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		1:
			vp.msaa_3d = Viewport.MSAA_2X
		_:
			vp.msaa_3d = Viewport.MSAA_4X

func apply_to_environment(env: Environment) -> void:
	if env == null:
		return
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = bloom_enabled
	if bloom_enabled:
		env.glow_intensity = 0.75 if preset >= 2 else 0.48
		env.glow_strength = 0.95
		env.glow_bloom = 0.22 if preset >= 3 else 0.14
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		env.glow_hdr_threshold = 0.88
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14 if post_process_level >= 2 else 1.06
	env.adjustment_saturation = 0.78 if post_process_level >= 2 else 0.85
	env.adjustment_brightness = 1.00

func apply_to_pbr_material(mat: StandardMaterial3D, height_tex: Texture2D, base_depth: float) -> void:
	if mat == null:
		return
	if ray_tracing_level >= 1 and height_tex != null:
		mat.heightmap_enabled = true
		mat.heightmap_texture = height_tex
		mat.heightmap_scale = base_depth * (1.25 if ray_tracing_level >= 2 else 0.8)
		mat.heightmap_deep_parallax = true
		mat.heightmap_min_layers = 8
		mat.heightmap_max_layers = 24 if ray_tracing_level >= 2 else 12
		mat.normal_scale = 1.55 if ray_tracing_level >= 2 else 1.25
	else:
		mat.heightmap_enabled = false
		mat.normal_scale = 1.10

func apply_to_overlay(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	match post_process_level:
		0:
			mat.set_shader_parameter("grain_amount", 0.02)
			mat.set_shader_parameter("vignette_strength", 0.55)
			mat.set_shader_parameter("chromatic_amount", 0.0)
		1:
			mat.set_shader_parameter("grain_amount", 0.042)
			mat.set_shader_parameter("vignette_strength", 0.70)
			mat.set_shader_parameter("chromatic_amount", 0.0012)
		_:
			mat.set_shader_parameter("grain_amount", 0.050)
			mat.set_shader_parameter("vignette_strength", 0.80)
			mat.set_shader_parameter("chromatic_amount", 0.0020)

func apply_to_flashlight(spot: SpotLight3D) -> void:
	if spot == null:
		return
	spot.shadow_enabled = shadow_quality > 0
	if shadow_quality == 1:
		spot.shadow_blur = 1.2
		spot.shadow_bias = 0.06
	elif shadow_quality >= 2:
		spot.shadow_blur = 2.0
		spot.shadow_bias = 0.04

func get_particle_amount(base_amount: int) -> int:
	match particles_level:
		0:
			return maxi(12, int(base_amount * 0.3))
		1:
			return maxi(24, int(base_amount * 0.65))
		_:
			return base_amount

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "preset", preset)
	cfg.set_value("graphics", "resolution_scale", resolution_scale)
	cfg.set_value("graphics", "ray_tracing_level", ray_tracing_level)
	cfg.set_value("graphics", "shadow_quality", shadow_quality)
	cfg.set_value("graphics", "msaa_level", msaa_level)
	cfg.set_value("graphics", "bloom_enabled", bloom_enabled)
	cfg.set_value("graphics", "post_process_level", post_process_level)
	cfg.set_value("graphics", "particles_level", particles_level)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.save(SAVE_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	preset = int(cfg.get_value("graphics", "preset", 3))
	resolution_scale = float(cfg.get_value("graphics", "resolution_scale", 1.0))
	ray_tracing_level = int(cfg.get_value("graphics", "ray_tracing_level", 2))
	shadow_quality = int(cfg.get_value("graphics", "shadow_quality", 2))
	msaa_level = int(cfg.get_value("graphics", "msaa_level", 2))
	bloom_enabled = bool(cfg.get_value("graphics", "bloom_enabled", true))
	post_process_level = int(cfg.get_value("graphics", "post_process_level", 2))
	particles_level = int(cfg.get_value("graphics", "particles_level", 2))
	show_fps = bool(cfg.get_value("graphics", "show_fps", false))
