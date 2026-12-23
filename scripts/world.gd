class_name World
extends Node3D
## Tog' maskani dunyosi: relyef, uzoq tog'lar va ko'l, inshootlar, irmoq, qoyalar, o'rmon, o't.

const P_START := Vector2(8, 150)
const P_GATE := Vector2(0, 44)
const P_YARD := Vector2(0, -5)
const P_MANOR := Vector2(-6, -60)
const P_GARDEN := Vector2(-46, -22)
const P_VIEW := Vector2(60, -18)
const GRASS_CELL: float = 16.0
const LAKE_Y: float = -62.0

var terrain := Terrain.new()
var dirt := Dirt.new()
var gate_name: String = "darvoza"
var gate_node: Node3D
var fountain_node: Node3D
var fountain_name: String = "favvora"
var rng := RandomNumberGenerator.new()
var light_mode: bool = false
var ground_mat: ShaderMaterial
var rock_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var far_mat: ShaderMaterial
var conifer_mat: ShaderMaterial
var noise_tex: NoiseTexture2D
var wave_tex: NoiseTexture2D
var blocked: Array = []          # [Vector2, radius] - band joylar
var places: Array = []           # {name, pos: Vector2, r}
var seats: Array = []            # {pos: Vector3, yaw: float}
var lamps: Array = []            # [OmniLight3D, MeshInstance3D]
var spawn: Vector3 = Vector3.ZERO
var spawn_yaw: float = 0.0
var crossings: Array = []        # ko'prik va kechuv nuqtalari (Vector3)
var stats: Dictionary = {}
var grass_radius: float = 38.0
var _grass: Dictionary = {}
var _grass_meshes: Array = []
var _grass_todo: Array = []
var _far := FastNoiseLite.new()
var _trunks: StaticBody3D


func build() -> void:
	rng.seed = 2026
	_far.seed = 3
	_far.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_far.frequency = 0.0016
	_far.fractal_octaves = 4
	_layout()
	terrain.build()
	dirt.setup(terrain)
	_materials()
	_ground()
	_backdrop()
	_water()
	_structures()
	_rocks()
	_trees()
	_conifers()
	for i in 3:
		_grass_meshes.append(MeshKit.grass_clump(100 + i, 9 if not light_mode else 6))
	stats["kesishma"] = crossings
	var sy := terrain.height(P_START.x, P_START.y)
	spawn = Vector3(P_START.x, sy + 0.1, P_START.y)
	spawn_yaw = atan2(-(14.0 - P_START.x), -(128.0 - P_START.y))


# ---------- reja ----------

func _layout() -> void:
	terrain.add_terrace(P_START, 7.0, 10.0)
	terrain.add_terrace(P_GATE, 8.0, 10.0, 1.5)
	terrain.add_terrace(P_YARD, 20.0, 14.0, -4.0, 17.0)
	terrain.add_terrace(P_MANOR, 15.0, 12.0, -5.0)
	terrain.add_terrace(P_GARDEN, 13.0, 11.0)
	terrain.add_terrace(P_VIEW, 7.5, 9.0, 1.0)
	terrain.add_trail([P_START, Vector2(14, 128), Vector2(2, 108), Vector2(-12, 90), Vector2(-4, 70), Vector2(2, 56), P_GATE, Vector2(4, 36), Vector2(-5, 27), Vector2(1, 19), Vector2(0, 13)], 2.6)
	terrain.add_trail([Vector2(8, -21), Vector2(20, -32), Vector2(16, -44), Vector2(4, -50), Vector2(-6, -47)], 2.4)
	terrain.add_trail([Vector2(-17, -9), Vector2(-30, -14), Vector2(-40, -19)], 2.2)
	terrain.add_trail([Vector2(18, -9), Vector2(30, -15), Vector2(44, -21), Vector2(54, -19)], 2.4)
	terrain.add_trail([Vector2(62, -11), Vector2(72, 8), Vector2(70, 36), Vector2(54, 66), Vector2(38, 96), Vector2(24, 120), Vector2(14, 128)], 1.8)
	terrain.set_stream([Vector2(30, -170), Vector2(34, -120), Vector2(36, -75), Vector2(38, -30), Vector2(44, 5), Vector2(58, 45), Vector2(80, 85), Vector2(108, 125), Vector2(140, 170), Vector2(170, 215)])
	places = [
		{"name": "So'qmoq boshi", "pos": P_START, "r": 12.0},
		{"name": "Kirish darvozasi", "pos": P_GATE, "r": 10.0},
		{"name": "Markaziy hovli", "pos": P_YARD, "r": 19.0},
		{"name": "Tog' saroyi", "pos": P_MANOR, "r": 15.0},
		{"name": "Yuqori bog'", "pos": P_GARDEN, "r": 13.0},
		{"name": "Kuzatuv maydoni", "pos": P_VIEW, "r": 9.0},
	]


func _materials() -> void:
	noise_tex = NoiseTexture2D.new()
	noise_tex.width = 512
	noise_tex.height = 512
	noise_tex.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.014
	fn.fractal_octaves = 4
	noise_tex.noise = fn
	wave_tex = NoiseTexture2D.new()
	wave_tex.width = 512
	wave_tex.height = 512
	wave_tex.seamless = true
	wave_tex.as_normal_map = true
	wave_tex.bump_strength = 5.0
	var wn := FastNoiseLite.new()
	wn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	wn.frequency = 0.03
	wn.fractal_octaves = 3
	wave_tex.noise = wn
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/yer.gdshader")
	ground_mat.set_shader_parameter("grass_tex", load("res://tex/maysa.jpg"))
	ground_mat.set_shader_parameter("dirt_tex", load("res://tex/tuproq.jpg"))
	ground_mat.set_shader_parameter("path_tex", load("res://tex/yolak.jpg"))
	ground_mat.set_shader_parameter("pave_tex", load("res://tex/tosh.jpg"))
	ground_mat.set_shader_parameter("rock_tex", load("res://tex/qoya.jpg"))
	ground_mat.set_shader_parameter("leaf_tex", load("res://tex/barg_gilam.jpg"))
	ground_mat.set_shader_parameter("noise_tex", noise_tex)
	ground_mat.set_shader_parameter("dirt_map", dirt.tex)
	ground_mat.set_shader_parameter("dirt_rect", dirt.rect())
	rock_mat = ShaderMaterial.new()
	rock_mat.shader = load("res://shaders/qoya.gdshader")
	rock_mat.set_shader_parameter("rock_tex", load("res://tex/qoya.jpg"))
	rock_mat.set_shader_parameter("noise_tex", noise_tex)
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load("res://shaders/ot.gdshader")
	grass_mat.set_shader_parameter("noise_tex", noise_tex)
	far_mat = ShaderMaterial.new()
	far_mat.shader = load("res://shaders/tog.gdshader")
	far_mat.set_shader_parameter("noise_tex", noise_tex)
	far_mat.set_shader_parameter("snow_line", 640.0)
	far_mat.set_shader_parameter("tree_line", 330.0)


func set_season(snow: float, wet: float) -> void:
	for m: ShaderMaterial in [ground_mat, rock_mat, grass_mat, far_mat, conifer_mat]:
		m.set_shader_parameter("snow", snow)
	ground_mat.set_shader_parameter("wet", wet)
	rock_mat.set_shader_parameter("wet", wet)


func _ground() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Yer"
	mi.mesh = terrain.mesh()
	mi.material_override = ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = terrain.shape()
	body.add_child(cs)
	add_child(body)
	stats["yer_uchburchak"] = (Terrain.N - 1) * (Terrain.N - 1) * 2


# ---------- uzoq tog'lar va ko'l ----------

func far_h(x: float, z: float) -> float:
	var edge := terrain.height(clampf(x, -Terrain.HALF, Terrain.HALF), clampf(z, -Terrain.HALF, Terrain.HALF))
	var d := maxf(absf(x), absf(z)) - Terrain.HALF
	if d <= 0.0:
		return edge
	var r := Vector2(x, z).length()
	var ridge := 1.0 - absf(_far.get_noise_2d(x, z))
	var big := _far.get_noise_2d(x * 0.35 + 900.0, z * 0.35) * 0.5 + 0.5
	var dir := Vector2(x, z) / maxf(r, 1.0)
	var rise := 0.5 + 0.5 * clampf(-dir.y * 0.8 - dir.x * 0.6, -1.0, 1.0)       # shimol-g'arb baland
	var m := edge * 0.4 + d * lerpf(0.05, 0.42, rise)
	m += pow(ridge, 2.0) * lerpf(50.0, 330.0, smoothstep(100.0, 900.0, d)) * lerpf(0.45, 1.0, rise)
	m += big * 120.0 * smoothstep(300.0, 1500.0, d)
	m += smoothstep(1300.0, 2800.0, d) * 420.0 * (0.5 + 0.5 * big)
	var basin := exp(-pow((x - 560.0) / 260.0, 2.0) - pow((z - 120.0) / 520.0, 2.0))
	m = lerpf(m, -85.0, basin * 0.92)
	return lerpf(edge, m, smoothstep(0.0, 160.0, d))


func _backdrop() -> void:
	var rings := 44
	var per := 72
	var growth := pow(3400.0 / 238.0, 1.0 / float(rings - 1))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cnt := per * 4
	for k in rings:
		var s := 238.0 * pow(growth, k)
		for i in cnt:
			var side := i / per
			var t := float(i % per) / per
			var p := Vector2.ZERO
			match side:
				0: p = Vector2(-s + 2.0 * s * t, -s)
				1: p = Vector2(s, -s + 2.0 * s * t)
				2: p = Vector2(s - 2.0 * s * t, s)
				_: p = Vector2(-s, s - 2.0 * s * t)
			var y := far_h(p.x, p.y) - (0.8 if k == 0 else 0.0)
			verts.append(Vector3(p.x, y, p.y))
			var e := maxf(s * 0.02, 4.0)
			norms.append(Vector3(far_h(p.x - e, p.y) - far_h(p.x + e, p.y), 2.0 * e, far_h(p.x, p.y - e) - far_h(p.x, p.y + e)).normalized())
	var inds := PackedInt32Array()
	for k in rings - 1:
		for i in cnt:
			var a := k * cnt + i
			var b := k * cnt + (i + 1) % cnt
			var c := a + cnt
			var d := b + cnt
			inds.append_array([a, c, b, b, c, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = inds
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "UzoqToglar"
	mi.mesh = m
	mi.material_override = far_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _water_mat(flow: float, alpha: float, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/suv.gdshader")
	m.set_shader_parameter("wave_tex", wave_tex)
	m.set_shader_parameter("noise_tex", noise_tex)
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("tint", tint)
	return m


func _water() -> void:
	var lake := MeshInstance3D.new()
	lake.name = "Kol"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2600, 3200)
	lake.mesh = pm
	lake.position = Vector3(760, LAKE_Y, 150)
	lake.material_override = _water_mat(0.0, 0.96, Color(0.04, 0.1, 0.13))
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	var st := MeshInstance3D.new()
	st.name = "Irmoq"
	st.mesh = MeshKit.ribbon(terrain.stream_pts, terrain.stream_hs, 2.3, 0.0)
	st.material_override = _water_mat(1.0, 0.62, Color(0.03, 0.075, 0.07))
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(st)


# ---------- inshootlar ----------

## Yangi model bo'lsa o'shani, bo'lmasa eskisini beradi.
func pick(a: String, b: String) -> String:
	return a if Assets.has(a) else b


func place(n: String, x: float, z: float, yaw_deg: float = 0.0, collide: bool = true, sc: float = 1.0, sink: float = 0.0) -> Node3D:
	var o := Assets.make(n)
	var y := terrain.height(x, z) - sink
	o.position = Vector3(x, y, z)
	o.rotation.y = deg_to_rad(yaw_deg)
	o.scale = Vector3.ONE * sc
	add_child(o, true)
	var s := Assets.size(n) * sc
	blocked.append([Vector2(x, z), maxf(s.x, s.z) * 0.5 + 0.4])
	if collide:
		_box(Vector3(x, y + s.y * 0.5 - 1.0, z), Vector3(s.x * 0.9, s.y + 2.0, s.z * 0.9), deg_to_rad(yaw_deg))
	return o


func _box(at: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	body.position = at
	body.rotation.y = yaw
	body.add_child(cs)
	add_child(body)


func _tune(o: Node, far: float) -> void:
	for c in o.find_children("*", "GeometryInstance3D", true, false):
		var g := c as GeometryInstance3D
		g.visibility_range_end = far
		g.visibility_range_end_margin = 18.0
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


## n modelini a dan b gacha qator qilib teradi (har bo'lak yer balandligida).
func row(n: String, a: Vector2, b: Vector2, skip_path: bool = true) -> void:
	var w := Assets.size(n).x
	var d := b - a
	var cnt := maxi(int(round(d.length() / w)), 1)
	var yaw := rad_to_deg(atan2(-d.y, d.x))
	for i in cnt:
		var p := a + d * ((i + 0.5) / cnt)
		if skip_path and terrain.path_at(p.x, p.y) > 0.15:
			continue
		place(n, p.x, p.y, yaw, true, d.length() / cnt / w)


func lamp(x: float, z: float, shadow: bool = false) -> void:
	var nm := pick("fonar", "chiroq")
	var o := place(nm, x, z, rng.randf() * 360.0, false)
	var h := Assets.size(nm).y
	_box(o.position + Vector3(0, 1.5, 0), Vector3(0.3, 3.0, 0.3))
	var l := OmniLight3D.new()
	l.position = o.position + Vector3(0, h * (0.74 if nm == "fonar" else 0.9), 0)
	l.light_color = Color(1.0, 0.78, 0.5)
	l.omni_range = 17.0
	l.omni_attenuation = 1.1
	l.light_energy = 0.0
	l.shadow_enabled = shadow
	add_child(l)
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	bulb.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.9, 0.7)
	bm.emission_enabled = true
	bm.emission = Color(1.0, 0.75, 0.42)
	bm.emission_energy_multiplier = 0.0
	bulb.material_override = bm
	bulb.position = l.position
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if nm != "fonar":
		add_child(bulb)
	else:
		bulb.free()          # yangi fonarda lampa modelning o'zida bor
	lamps.append([l, bm])


func set_night(k: float) -> void:
	for it: Array in lamps:
		(it[0] as OmniLight3D).light_energy = 7.0 * k
		(it[0] as OmniLight3D).visible = k > 0.02
		(it[1] as StandardMaterial3D).emission_energy_multiplier = 6.0 * k


## O'rindiq: face - o'tirgan odam qaraydigan tomon.
func bench(x: float, z: float, face: Vector2) -> void:
	var f := face.normalized()
	var o := place(pick("orindiq_yogoch", "skameyka"), x, z, rad_to_deg(atan2(f.x, f.y)), true)
	seats.append({"pos": o.position + Vector3(0, 0.5, 0), "yaw": atan2(-f.x, -f.y)})


func _structures() -> void:
	# darvoza va yon devorlar
	gate_name = pick("darvoza_tosh", "darvoza")
	var wall := pick("tosh_devor", "devor")
	gate_node = place(gate_name, P_GATE.x, P_GATE.y, 0, false)
	var gy := terrain.height(0, P_GATE.y)
	if gate_name == "darvoza_tosh":
		for sx: float in [-1.0, 1.0]:
			_box(Vector3(sx * 2.15, gy + 2.3, P_GATE.y), Vector3(1.3, 4.6, 1.5))
			_box(Vector3(sx * 3.45, gy + 0.8, P_GATE.y), Vector3(1.4, 1.6, 1.0))
			row(wall, Vector2(sx * 4.1, P_GATE.y), Vector2(sx * 16.1, P_GATE.y + 1.5))
	else:
		var gw := Assets.size("darvoza").x * 0.5
		for sx: float in [-1.0, 1.0]:
			_box(Vector3(sx * (gw - 0.45), gy + 2.0, P_GATE.y), Vector3(0.9, 4.0, 1.2))
			row(wall, Vector2(sx * gw, P_GATE.y), Vector2(sx * (gw + 12.0), P_GATE.y + 1.5))
	# hovli: favvora, past devor, chiroqlar, o'rindiqlar
	fountain_name = pick("favvora_tosh", "favvora")
	fountain_node = place(fountain_name, P_YARD.x, P_YARD.y)
	var segs := 30
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := P_YARD + Vector2(sin(a0), -cos(a0)) * 18.6
		var p1 := P_YARD + Vector2(sin(a1), -cos(a1)) * 18.6
		var mid := (p0 + p1) * 0.5
		var open := false
		for dd: float in [-2.5, 0.0, 2.5]:
			var q := P_YARD + (mid - P_YARD).normalized() * (18.6 + dd)
			if terrain.path_at(q.x, q.y) > 0.2:
				open = true
		if not open:
			row(wall, p0, p1, false)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		lamp(P_YARD.x + sin(a) * 14.5, P_YARD.y - cos(a) * 14.5, i == 0)
	for a: float in [-1.15, 1.15, 3.6]:
		var p := P_YARD + Vector2(sin(a), -cos(a)) * 11.0
		bench(p.x, p.y, P_YARD - p)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		place("gul_tuvak", P_YARD.x + sin(a) * 6.2, P_YARD.y - cos(a) * 6.2, rng.randf() * 360.0)
	place("haykal", -9.5, -17.5, 150)
	# saroy
	if Assets.has("saroy"):
		place("saroy", P_MANOR.x, P_MANOR.y - 2.5, 0, true)
	else:
		place("qoshni_uy", P_MANOR.x, P_MANOR.y - 3.0, 0, true, 1.35)
		place("ombor", P_MANOR.x + 12.5, P_MANOR.y + 2.0, -20)
	place("bochka", P_MANOR.x + 6.5, P_MANOR.y + 5.0)
	lamp(P_MANOR.x - 6.5, P_MANOR.y + 8.5)
	lamp(P_MANOR.x + 8.5, P_MANOR.y + 6.5)
	bench(P_MANOR.x - 9.5, P_MANOR.y + 8.0, Vector2(0.4, 1.0))
	# yuqori bog'
	for i in 5:
		var a := -1.2 + i * 0.6
		place("gulzor", P_GARDEN.x + sin(a) * 7.5, P_GARDEN.y - cos(a) * 7.5, rad_to_deg(-a), false)
	place("haykal", P_GARDEN.x - 7.5, P_GARDEN.y + 6.0, 60)
	bench(P_GARDEN.x + 5.5, P_GARDEN.y + 3.5, Vector2(-1.0, -0.6))
	bench(P_GARDEN.x - 1.0, P_GARDEN.y - 1.5, Vector2(1.0, 0.3))
	lamp(P_GARDEN.x + 9.0, P_GARDEN.y + 6.0)
	# kuzatuv maydoni
	place(pick("shiypon_yogoch", "shiypon"), P_VIEW.x + 1.0, P_VIEW.y, 90, false)
	bench(P_VIEW.x + 5.6, P_VIEW.y + 4.6, Vector2(1.0, 0.25))
	lamp(P_VIEW.x - 4.5, P_VIEW.y + 4.5)
	# so'qmoq boshi
	place("piknik_stol", P_START.x + 4.0, P_START.y + 2.0, 25)
	if Assets.has("ustaxona"):
		place("ustaxona", P_START.x - 6.0, P_START.y - 0.5, 90, true)
		lamp(P_START.x - 2.6, P_START.y - 5.6)
	else:
		lamp(P_START.x - 3.5, P_START.y - 2.0)
	if Assets.has("maydalagich"):
		place("maydalagich", P_START.x + 5.5, P_START.y - 4.0, 70, true)
	# so'qmoq bo'ylab chiroq va o'rindiqlar
	var main: PackedVector2Array = terrain.trails[0]["pts"]
	var acc := 0.0
	var side := 1.0
	var k := 0
	for i in range(1, main.size() - 1):
		acc += main[i].distance_to(main[i - 1])
		if acc < 23.0:
			continue
		acc = 0.0
		var d := (main[i + 1] - main[i - 1]).normalized()
		var nrm := Vector2(-d.y, d.x) * side
		var p := main[i] + nrm * 2.3
		if p.distance_to(P_GATE) > 9.0 and p.distance_to(P_YARD) > 22.0 and p.distance_to(P_START) > 9.0:
			if k % 3 == 1:
				bench(p.x, p.y, -nrm)
			else:
				lamp(p.x, p.y)
		side = -side
		k += 1
	# irmoq ustidagi ko'prik va kechuv
	for ti: int in [3, 4]:
		var cr := Terrain.crossing(terrain.trails[ti]["pts"], terrain.stream_pts)
		if cr.is_empty():
			continue
		var c: Vector2 = cr[0]
		var dir: Vector2 = cr[1]
		var j: int = cr[3]
		var water := terrain.stream_hs[j]
		if ti == 3:
			var a := c - dir * 4.2
			var b := c + dir * 4.2
			var deck := maxf(terrain.height(a.x, a.y), terrain.height(b.x, b.y)) + 0.05
			_bridge(c, dir, deck, 9.6, 2.2)
			blocked.append([c, 6.0])
			crossings.append(Vector3(c.x, deck, c.y))
			places.append({"name": "Irmoq ko'prigi", "pos": c, "r": 6.0})
		else:
			# kechuv: tekis toshlar
			for q in 6:
				var p := c + dir * (-3.0 + q * 1.2) + Vector2(-dir.y, dir.x) * rng.randf_range(-0.25, 0.25)
				var mi := MeshInstance3D.new()
				mi.mesh = MeshKit.rock(300 + q)
				mi.material_override = rock_mat
				mi.scale = Vector3(0.62, 0.34, 0.62)
				mi.rotation.y = rng.randf() * TAU
				mi.position = Vector3(p.x, water + 0.02, p.y)
				add_child(mi)
				_box(Vector3(p.x, water - 0.02, p.y), Vector3(1.0, 0.3, 1.0))
			blocked.append([c, 4.0])
			crossings.append(Vector3(c.x, water, c.y))
			places.append({"name": "Irmoq kechuvi", "pos": c, "r": 6.0})


## Yog'och ko'prik: taxtalar, ikki to'sin, ustun va tutqichlar; ustida yurish mumkin.
func _bridge(c: Vector2, dir: Vector2, deck: float, length: float, width: float) -> void:
	var f := Vector3(dir.x, 0, dir.y)
	var r := Vector3(-dir.y, 0, dir.x)
	var xf: Array = []
	var cols: Array = []
	var at := Vector3(c.x, deck, c.y)
	var camber := func(s: float) -> float: return 0.14 * (1.0 - pow(2.0 * s / length, 2.0))
	var n := int(length / 0.4)
	for i in n:
		var s := -length * 0.5 + (i + 0.5) * length / n
		var yaw := rng.randf_range(-0.03, 0.03)
		var bs := Basis(r.rotated(Vector3.UP, yaw) * (width + rng.randf_range(-0.06, 0.1)), Vector3.UP * 0.07, f.rotated(Vector3.UP, yaw) * (length / n - 0.025))
		xf.append(Transform3D(bs, at + f * s + Vector3.UP * (camber.call(s) + rng.randf_range(-0.008, 0.008))))
		var k := rng.randf_range(1.1, 1.6)
		cols.append(Color(k, k * rng.randf_range(0.94, 1.0), k * rng.randf_range(0.88, 1.0)))
	for sx: float in [-1.0, 1.0]:
		xf.append(Transform3D(Basis(r * 0.24, Vector3.UP * 0.26, f * (length + 0.6)), at + r * sx * (width * 0.5 - 0.3) + Vector3.UP * -0.12))
		cols.append(Color(0.9, 0.84, 0.78))
		for h: float in [0.55, 1.0]:
			xf.append(Transform3D(Basis(r * 0.07, Vector3.UP * (0.1 if h > 0.9 else 0.07), f * (length - 0.1)), at + r * sx * (width * 0.5 - 0.06) + Vector3.UP * (h + 0.07)))
			cols.append(Color(1.3, 1.22, 1.1))
		var posts := 5
		for i in posts:
			var s := -length * 0.5 + 0.15 + i * (length - 0.3) / (posts - 1)
			xf.append(Transform3D(Basis(r * 0.12, Vector3.UP * 1.2, f * 0.12), at + f * s + r * sx * (width * 0.5 - 0.06) + Vector3.UP * (0.5 + camber.call(s))))
			cols.append(Color(1.1, 1.02, 0.94))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://tex/yogoch.jpg")
	mat.vertex_color_use_as_albedo = true
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.9, 0.9, 0.9)
	mat.roughness = 0.9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Koprik"
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)


# ---------- qoyalar ----------

func _free(x: float, z: float, r: float) -> bool:
	for b: Array in blocked:
		if (b[0] as Vector2).distance_to(Vector2(x, z)) < float(b[1]) + r:
			return false
	return true


func _rocks() -> void:
	var meshes: Array = []
	for i in 5:
		meshes.append(MeshKit.rock(40 + i))
	# katta qoyalar: alohida, to'qnashuv bilan
	var placed := 0
	var tries := 0
	while placed < 60 and tries < 6000:
		tries += 1
		var x := rng.randf_range(-170.0, 170.0)
		var z := rng.randf_range(-150.0, 200.0)
		if terrain.path_at(x, z) > 0.02 or terrain.pave_at(x, z) > 0.02 or not _free(x, z, 3.0):
			continue
		var steep := terrain.slope_at(x, z)
		var near_stream := terrain.wet_at(x, z)
		if steep < 0.32 and near_stream < 0.05 and rng.randf() > 0.12:
			continue
		if near_stream > 0.6:
			continue
		var sc := rng.randf_range(1.3, 3.6) * (1.3 if steep > 0.5 else 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[rng.randi() % meshes.size()]
		mi.material_override = rock_mat
		mi.scale = Vector3(sc, sc * rng.randf_range(0.7, 1.15), sc)
		mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		mi.position = Vector3(x, terrain.height(x, z) - 0.12 * sc, z)
		add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = (mi.mesh as ArrayMesh).create_convex_shape(true, true)
		body.transform = mi.transform
		body.add_child(cs)
		add_child(body)
		blocked.append([Vector2(x, z), sc * 1.1])
		placed += 1
	stats["katta_qoya"] = placed
	# mayda toshlar: to'da bo'lib
	var per: Array = []
	for i in meshes.size():
		per.append([])
	var cnt := 0
	tries = 0
	while cnt < (700 if not light_mode else 350) and tries < 20000:
		tries += 1
		var x := rng.randf_range(-200.0, 200.0)
		var z := rng.randf_range(-180.0, 220.0)
		if terrain.pave_at(x, z) > 0.02 or terrain.path_at(x, z) > 0.5:
			continue
		var w := terrain.wet_at(x, z)
		var steep := terrain.slope_at(x, z)
		var keep := 0.06 + steep * 0.6
		if w > 0.05 and w < 0.75:
			keep = 0.9
		if rng.randf() > keep:
			continue
		var sc := rng.randf_range(0.18, 0.75) if w < 0.05 else rng.randf_range(0.25, 0.9)
		var bs := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))).scaled(Vector3(sc, sc * rng.randf_range(0.6, 1.0), sc))
		(per[rng.randi() % per.size()] as Array).append(Transform3D(bs, Vector3(x, terrain.height(x, z) - 0.1 * sc, z)))
		cnt += 1
	for i in meshes.size():
		var lowp := MeshKit.rock(40 + i, 12, 6)
		var groups: Dictionary = {}
		for tf: Transform3D in per[i]:
			var key := Vector2i(int(floor(tf.origin.x / 80.0)), int(floor(tf.origin.z / 80.0)))
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(tf)
		for key: Vector2i in groups:
			_multi(lowp, groups[key], rock_mat, true, "Toshlar%d_%d_%d" % [i, key.x, key.y])
	stats["mayda_tosh"] = cnt


func _multi(mesh: Mesh, xf: Array, mat: Material, shadows: bool, nm: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


## Instansiyalarni katakchalarga bo'lib qo'yadi: kadrdan tashqaridagi va soya masofasidan uzoq bo'laklar chizilmaydi.
func _multi_cells(mesh: Mesh, xf: Array, shadows: bool, nm: String, cell: float, far: float = 0.0) -> void:
	var groups: Dictionary = {}
	for t: Transform3D in xf:
		var key := Vector2i(int(floor(t.origin.x / cell)), int(floor(t.origin.z / cell)))
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(t)
	for key: Vector2i in groups:
		var mmi := _multi(mesh, groups[key], null, shadows, "%s_%d_%d" % [nm, key.x, key.y])
		if far > 0.0:
			mmi.visibility_range_end = far
			mmi.visibility_range_end_margin = 30.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


# ---------- daraxtlar ----------

func tree(n: String, x: float, z: float, sc: float) -> void:
	var o := Assets.make(n)
	o.position = Vector3(x, terrain.height(x, z) - 0.15, z)
	o.rotation.y = rng.randf() * TAU
	o.scale = Vector3.ONE * sc
	add_child(o, true)
	_tune(o, 105.0)
	_trunk(o.position, 0.34 * sc, 5.0)
	blocked.append([Vector2(x, z), 1.2])


func _trunk(at: Vector3, r: float, h: float) -> void:
	if _trunks == null:
		_trunks = StaticBody3D.new()
		_trunks.name = "Tanalar"
		add_child(_trunks)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	cs.shape = cy
	cs.position = at + Vector3(0, h * 0.5 - 0.5, 0)
	_trunks.add_child(cs)


func _trees() -> void:
	var kinds: Array = ["daraxt_qayin", "daraxt_qayin", "daraxt_qayin", "daraxt_zarang", "daraxt_zarang", "daraxt_zarang", "daraxt_chinor", "daraxt_chinor", "daraxt_qayin", "daraxt_yalang"]
	var spots: Array = []
	# qo'lda qo'yilganlar: darvoza, hovli va bog' atrofi
	for it: Array in [["daraxt_chinor", -25.0, 9.0, 1.25], ["daraxt_zarang", 24.0, 12.0, 1.2], ["daraxt_qayin", -9.5, 50.0, 1.1], ["daraxt_qayin", 10.5, 52.0, 1.2],
			["daraxt_zarang", -58.0, -34.0, 1.2], ["daraxt_zarang", -33.0, -36.0, 1.1], ["daraxt_chinor", 22.0, -68.0, 1.3], ["daraxt_qayin", 68.0, -30.0, 1.0],
			["daraxt_zarang", -2.0, 160.0, 1.2], ["daraxt_qayin", 18.0, 144.0, 1.1]]:
		tree(it[0], it[1], it[2], it[3])
		spots.append(Vector2(it[1], it[2]))
	var target := 72 if not light_mode else 45
	var tries := 0
	while spots.size() < target and tries < 30000:
		tries += 1
		var x := rng.randf_range(-115.0, 125.0)
		var z := rng.randf_range(-100.0, 178.0)
		if terrain.forest_at(x, z) < 0.5 or terrain.path_at(x, z) > 0.03 or terrain.wet_at(x, z) > 0.03 or terrain.slope_at(x, z) > 0.6:
			continue
		# so'qmoqqa yaqin joylar afzal: bargli daraxtlar yo'l bo'yida ko'rinsin
		var near_path := false
		for d: Vector2 in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9), Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			if terrain.path_at(x + d.x, z + d.y) > 0.3 or terrain.pave_at(x + d.x, z + d.y) > 0.3:
				near_path = true
				break
		if not near_path and rng.randf() > 0.2:
			continue
		var ok := _free(x, z, 1.5)
		if ok:
			for s: Vector2 in spots:
				if s.distance_to(Vector2(x, z)) < 7.5:
					ok = false
					break
		if not ok:
			continue
		tree(kinds[rng.randi() % kinds.size()], x, z, rng.randf_range(0.95, 1.5))
		spots.append(Vector2(x, z))
	stats["bargli_daraxt"] = spots.size()
	# butalar: so'qmoq va maydon chetlarida
	var bushes := 0
	tries = 0
	while bushes < 46 and tries < 8000:
		tries += 1
		var x := rng.randf_range(-70.0, 80.0)
		var z := rng.randf_range(-80.0, 165.0)
		var p := terrain.path_at(x, z)
		var pv := terrain.pave_at(x, z)
		if p > 0.12 or pv > 0.05 or terrain.wet_at(x, z) > 0.05 or not _free(x, z, 0.8):
			continue
		var edge := false
		for d: Vector2 in [Vector2(2.6, 0), Vector2(-2.6, 0), Vector2(0, 2.6), Vector2(0, -2.6)]:
			if terrain.path_at(x + d.x, z + d.y) > 0.5 or terrain.pave_at(x + d.x, z + d.y) > 0.5:
				edge = true
		if not edge:
			continue
		var o := place("buta", x, z, rng.randf() * 360.0, false, rng.randf_range(0.8, 1.5), 0.1)
		_tune(o, 130.0)
		bushes += 1
	stats["buta"] = bushes


func _conifers() -> void:
	var near_a: Array = []
	var near_b: Array = []
	var far_a: Array = []
	var cell := 7.0
	var half := int(Terrain.HALF / cell)
	for j in range(-half, half + 1):
		for i in range(-half, half + 1):
			var x := i * cell + rng.randf_range(-3.0, 3.0)
			var z := j * cell + rng.randf_range(-3.0, 3.0)
			if absf(x) > 236.0 or absf(z) > 236.0:
				continue
			var f := terrain.forest_at(x, z)
			if rng.randf() > f * 0.9 or terrain.path_at(x, z) > 0.02 or terrain.wet_at(x, z) > 0.02 or terrain.slope_at(x, z) > 0.85:
				continue
			if not _free(x, z, 1.6):
				continue
			var h := rng.randf_range(12.0, 24.0)
			var bs := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * 0.95, h, h * 0.95))
			var at := Vector3(x, terrain.height(x, z) - 0.2, z)
			(near_a if rng.randf() < 0.5 else near_b).append(Transform3D(bs, at))
			if absf(x) < 190.0 and absf(z) < 215.0:
				_trunk(at, h * 0.024, 5.0)
	# relyefdan tashqarida: uzoq yonbag'irlar
	var cell2 := 11.0 if not light_mode else 15.0
	var lim := int(560.0 / cell2)
	for j in range(-lim, lim + 1):
		for i in range(-lim, lim + 1):
			var x := i * cell2 + rng.randf_range(-5.0, 5.0)
			var z := j * cell2 + rng.randf_range(-5.0, 5.0)
			if maxf(absf(x), absf(z)) < 238.0:
				continue
			if rng.randf() > 0.72:
				continue
			var y := far_h(x, z)
			if y < LAKE_Y + 3.0 or y > 320.0:
				continue
			if absf(far_h(x + 6.0, z) - far_h(x - 6.0, z)) + absf(far_h(x, z + 6.0) - far_h(x, z - 6.0)) > 16.0:
				continue
			var h := rng.randf_range(13.0, 25.0)
			far_a.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h, h, h)), Vector3(x, y - 0.3, z)))
	conifer_mat = ShaderMaterial.new()
	conifer_mat.shader = load("res://shaders/archa.gdshader")
	conifer_mat.set_shader_parameter("albedo_tex", load("res://tex/archa_shox.png"))
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.17, 0.12, 0.09)
	bark.roughness = 0.95
	var core := StandardMaterial3D.new()
	core.albedo_color = Color(0.035, 0.06, 0.035)
	core.roughness = 1.0
	core.metallic_specular = 0.0
	var specs: Array = [[1, 15, 9, near_a, true, "ArchaA"], [2, 13, 8, near_b, true, "ArchaB"], [3, 7, 5, far_a, false, "ArchaUzoq"]]
	if light_mode:
		specs = [[1, 10, 6, near_a, true, "ArchaA"], [2, 9, 6, near_b, true, "ArchaB"], [3, 6, 4, far_a, false, "ArchaUzoq"]]
	for sp: Array in specs:
		var mesh := MeshKit.conifer_cards(sp[0], sp[1], sp[2], 1.0 if sp[4] else 1.4, 0.07 if sp[4] else 0.06)
		mesh.surface_set_material(0, conifer_mat)
		mesh.surface_set_material(1, bark)
		mesh.surface_set_material(2, core)
		_multi_cells(mesh, sp[3], sp[4], sp[5], 60.0 if sp[4] else 160.0)
	stats["archa_yaqin"] = near_a.size() + near_b.size()
	stats["archa_uzoq"] = far_a.size()


# ---------- o't ----------

func update_grass(center: Vector3, radius: float = 38.0) -> void:
	var ci := int(floor(center.x / GRASS_CELL))
	var cj := int(floor(center.z / GRASS_CELL))
	var rr := int(ceil(radius / GRASS_CELL))
	for j in range(cj - rr, cj + rr + 1):
		for i in range(ci - rr, ci + rr + 1):
			var key := Vector2i(i, j)
			if _grass.has(key) or _grass_todo.has(key):
				continue
			var cc := Vector2((i + 0.5) * GRASS_CELL, (j + 0.5) * GRASS_CELL)
			if cc.distance_to(Vector2(center.x, center.z)) < radius + GRASS_CELL * 0.7 and absf(cc.x) < 236.0 and absf(cc.y) < 236.0:
				_grass_todo.append(key)
	for key: Vector2i in _grass.keys():
		var cc := Vector2((key.x + 0.5) * GRASS_CELL, (key.y + 0.5) * GRASS_CELL)
		if cc.distance_to(Vector2(center.x, center.z)) > radius + GRASS_CELL * 2.5:
			(_grass[key] as Node).queue_free()
			_grass.erase(key)


## Navbatdagi o't bo'laklarini quradi (kadrga n ta).
func grass_step(n: int = 2) -> void:
	for _i in n:
		if _grass_todo.is_empty():
			return
		var key: Vector2i = _grass_todo.pop_front()
		_grass[key] = _grass_chunk(key)


func grass_pending() -> int:
	return _grass_todo.size()


func _grass_chunk(key: Vector2i) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var step := 0.35 if not light_mode else 0.6
	var cnt := int(GRASS_CELL / step)
	var per: Array = [[], [], []]
	var x0 := key.x * GRASS_CELL
	var z0 := key.y * GRASS_CELL
	for j in cnt:
		for i in cnt:
			var x := x0 + (i + r.randf()) * step
			var z := z0 + (j + r.randf()) * step
			if terrain.path_at(x, z) > 0.22 or terrain.pave_at(x, z) > 0.3 or terrain.wet_at(x, z) > 0.25:
				continue
			var keep := 1.0 - terrain.forest_at(x, z) * 0.62
			if terrain.leaf_at(x, z) > 0.75:
				keep *= 0.55
			if r.randf() > keep:
				continue
			var nrm := terrain.normal_at(x, z)
			if nrm.y < 0.82:
				continue
			var sc := r.randf_range(0.8, 1.2) * (0.8 + 0.55 * (terrain.n3.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5))
			var bs := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * r.randf_range(0.8, 1.25), sc))
			(per[r.randi() % 3] as Array).append(Transform3D(bs, Vector3(x, terrain.height(x, z) - 0.02, z)))
	var y0 := terrain.height(x0 + 8.0, z0 + 8.0)
	for k in 3:
		var xf: Array = per[k]
		if xf.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _grass_meshes[k]
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = grass_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(x0 - 1.0, y0 - 14.0, z0 - 1.0), Vector3(GRASS_CELL + 2.0, 28.0, GRASS_CELL + 2.0))
		holder.add_child(mmi)
	return holder


## O'yinchi oyog'i ostidagi sirt turi (qadam tovushi uchun).
func surface(x: float, z: float) -> String:
	if terrain.wet_at(x, z) > 0.55:
		return "suv"
	if dirt.leaf_at(x, z) > 0.45:
		return "barg"
	if terrain.pave_at(x, z) > 0.4:
		return "tosh"
	if terrain.path_at(x, z) > 0.4:
		return "shagal"
	if terrain.leaf_at(x, z) > 0.62 or terrain.forest_at(x, z) > 0.6:
		return "barg"
	return "maysa"


func place_name(x: float, z: float) -> String:
	for p: Dictionary in places:
		if (p["pos"] as Vector2).distance_to(Vector2(x, z)) < float(p["r"]):
			return p["name"]
	return ""


## Irmoqning berilgan nuqtaga eng yaqin joyi (suv tovushi uchun).
func nearest_stream(at: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var bd := 1e9
	for i in terrain.stream_pts.size():
		var p := terrain.stream_pts[i]
		var d := Vector2(at.x, at.z).distance_squared_to(p)
		if d < bd:
			bd = d
			best = Vector3(p.x, terrain.stream_hs[i], p.y)
	return best
