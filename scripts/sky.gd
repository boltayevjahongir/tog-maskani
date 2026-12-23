class_name SkyCtl
extends Node3D
## Osmon, quyosh, oy, tuman va kun-tun aylanishi.

const DAY_MINUTES: float = 24.0      # bir sutka necha real daqiqa

var hour: float = 7.2
var running: bool = true
var mist: float = 0.0                # qo'shimcha tuman (ob-havo)
var light_mode: bool = false         # yengil rejim: hajmiy tuman o'chiq
var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var night: float = 0.0               # 0 kunduz .. 1 tun (chiroqlar va tovush uchun)
var sun_dir: Vector3 = Vector3.UP
var sun_col: Color = Color.WHITE
var fog_col: Color = Color.WHITE


func _ready() -> void:
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/osmon.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	nt.noise = fn
	sky_mat.set_shader_parameter("noise_tex", nt)
	sky_mat.set_shader_parameter("star_tex", _stars())
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.5
	env.volumetric_fog_enabled = not light_mode
	env.volumetric_fog_anisotropy = 0.7
	env.volumetric_fog_length = 140.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = _light(true)
	moon = _light(false)
	apply()


func _light(is_sun: bool) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	l.directional_shadow_max_distance = 110.0 if is_sun else 70.0
	l.directional_shadow_fade_start = 0.85
	l.shadow_blur = 1.2
	l.light_angular_distance = 0.6
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(l)
	return l


func _stars() -> ImageTexture:
	var img := Image.create(1024, 512, false, Image.FORMAT_L8)
	img.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 1500:
		var x := rng.randi_range(1, 1022)
		var y := rng.randi_range(1, 510)
		var b := pow(rng.randf(), 3.0) * 0.9 + 0.1
		img.set_pixel(x, y, Color(b, b, b))
		if b > 0.6:
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixel(x + o.x, y + o.y, Color(b * 0.35, b * 0.35, b * 0.35))
	return ImageTexture.create_from_image(img)


## keys: [[e, qiymat], ...] e bo'yicha o'sish tartibida; qiymat Color yoki float.
static func ramp(keys: Array, e: float) -> Variant:
	if e <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if e <= float(keys[i][0]):
			var t := (e - float(keys[i - 1][0])) / (float(keys[i][0]) - float(keys[i - 1][0]))
			var a: Variant = keys[i - 1][1]
			var b: Variant = keys[i][1]
			if a is Color:
				return (a as Color).lerp(b, t)
			return lerpf(a, b, t)
	return keys[keys.size() - 1][1]


func _process(dt: float) -> void:
	if running:
		hour = fposmod(hour + dt * 24.0 / (DAY_MINUTES * 60.0), 24.0)
	apply()


func clock() -> String:
	return "%02d:%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)]


func apply() -> void:
	var a := (hour - 6.0) / 12.0 * PI
	sun_dir = Vector3(cos(a), sin(a) * 0.86, sin(a) * 0.42 + 0.1).normalized()
	var e := sun_dir.y
	night = clampf(1.0 - smoothstep(-0.14, 0.06, e), 0.0, 1.0)
	var top: Color = ramp([[-0.2, Color(0.012, 0.022, 0.06)], [-0.05, Color(0.05, 0.08, 0.2)], [0.03, Color(0.17, 0.26, 0.5)], [0.2, Color(0.2, 0.4, 0.74)], [0.6, Color(0.17, 0.38, 0.78)]], e)
	var hor: Color = ramp([[-0.2, Color(0.045, 0.07, 0.14)], [-0.06, Color(0.32, 0.22, 0.3)], [0.02, Color(0.98, 0.56, 0.3)], [0.16, Color(0.98, 0.78, 0.56)], [0.4, Color(0.78, 0.86, 0.94)], [0.7, Color(0.7, 0.82, 0.95)]], e)
	sun_col = ramp([[-0.05, Color(1.0, 0.4, 0.2)], [0.04, Color(1.0, 0.56, 0.3)], [0.18, Color(1.0, 0.8, 0.58)], [0.45, Color(1.0, 0.93, 0.82)], [0.8, Color(1.0, 0.96, 0.9)]], e)
	var sun_e: float = ramp([[-0.06, 0.0], [0.0, 0.5], [0.12, 1.7], [0.4, 2.1], [0.8, 2.3]], e)
	var amb: float = ramp([[-0.2, 1.3], [0.0, 0.8], [0.2, 0.95], [0.6, 1.0]], e)
	fog_col = hor.lerp(top, 0.25)
	if night > 0.5:
		fog_col = fog_col.lerp(Color(0.05, 0.07, 0.12), (night - 0.5) * 2.0)
	# tonggi tuman: 5:30-9:00 oralig'ida kuchli
	var dawn := clampf(1.0 - absf(hour - 7.0) / 2.2, 0.0, 1.0)
	var fogk := clampf(dawn * 0.8 + mist, 0.0, 1.5)
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("horizon_color", hor)
	sky_mat.set_shader_parameter("ground_color", hor.darkened(0.45))
	sky_mat.set_shader_parameter("sun_dir", sun_dir)
	sky_mat.set_shader_parameter("sun_color", sun_col)
	sky_mat.set_shader_parameter("sun_power", clampf(sun_e / 2.0 + 0.15, 0.0, 1.2) * smoothstep(-0.12, 0.0, e))
	var moon_dir := Vector3(-sun_dir.x, absf(sun_dir.y) * 0.7 + 0.25, -sun_dir.z).normalized()
	sky_mat.set_shader_parameter("moon_dir", moon_dir)
	sky_mat.set_shader_parameter("moon_power", night)
	sky_mat.set_shader_parameter("stars", night)
	sky_mat.set_shader_parameter("cover", 0.42 + mist * 0.3)
	sky_mat.set_shader_parameter("cloud_lit", Color(1, 1, 1).lerp(sun_col, 0.55).lerp(Color(0.12, 0.14, 0.2), night))
	sky_mat.set_shader_parameter("cloud_dark", top.lerp(hor, 0.5).lerp(Color(0.5, 0.52, 0.58), 0.45 * (1.0 - night)))
	sun.visible = sun_e > 0.01
	sun.light_energy = sun_e
	sun.light_color = sun_col
	sun.look_at_from_position(sun_dir * 100.0, Vector3.ZERO)
	sun.light_volumetric_fog_energy = 1.2
	moon.visible = night > 0.05
	moon.light_energy = 0.55 * night
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.look_at_from_position(moon_dir * 100.0, Vector3.ZERO)
	moon.shadow_enabled = not sun.visible
	env.ambient_light_energy = amb
	env.fog_light_color = fog_col
	env.fog_density = 0.00042 + fogk * 0.0022
	env.volumetric_fog_enabled = not light_mode
	env.volumetric_fog_density = 0.0016 + fogk * 0.011
	env.volumetric_fog_albedo = Color(1, 1, 1).lerp(fog_col, 0.6)
	env.glow_intensity = lerpf(0.4, 0.7, night)
