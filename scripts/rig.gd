class_name Rig
extends Node3D
## Birinchi shaxs ko'rinishi: qo'lqopli qo'llar va qo'ldagi asbob (kamera ostida), ish effektlari (barg, suv, qipiq).

const FIST := Vector3(-0.14, 0.135, 0.08)          # mushtning o'rtasi (teshik o'qi Z bo'ylab)
const FIST_CUFF := Vector3(0.22, 0.15, 0.05)
const FIST_DIR := Vector3(1, 0, -0.08)
const SWING: float = 0.46

var tool: String = "qol"
var working: bool = false
var carrying: bool = false
var hidden: bool = false
var reach: bool = false         # qo'l bilan qilinadigan ish yaqinida: qo'llar ko'tariladi
var player: Walker              # tepadan kamerada asbob gavda qo'lida ko'rinadi
var _up: float = 0.0
var _tp: Dictionary = {}
var _tp_rest: Dictionary = {}
var _tp_log: Node3D
var nozzle: Vector3 = Vector3.ZERO      # suv chiqadigan nuqta (dunyo fazosida)
var _held: Dictionary = {}
var _rest: Dictionary = {}
var _phase: float = 0.0
var _swing: float = 0.0
var _raise: float = 0.0
var _t: float = 0.0
var _hand_nodes: Array = []
var _hand_rest: Array = []
var _log: Node3D
var _mac_pivot: Vector3
var _blow: GPUParticles3D
var _jet: GPUParticles3D
var _mist: GPUParticles3D
var _dust: GPUParticles3D
var _fx: Node3D


func _ready() -> void:
	# qo'l va asboblar quyoshga teskari qaraganda qorayib qolmasligi uchun yumshoq to'ldiruvchi yorug'lik
	var fill := OmniLight3D.new()
	fill.light_cull_mask = 2
	fill.light_color = Color(1.0, 0.93, 0.82)
	fill.light_energy = 0.9
	fill.omni_range = 3.5
	fill.omni_attenuation = 0.6
	fill.shadow_enabled = false
	fill.light_specular = 0.2
	fill.position = Vector3(0.0, 0.35, 0.25)
	add_child(fill)
	_build_hands()
	_build_blower()
	_build_machete()
	_build_saw()
	_build_washer()
	_build_log()
	_build_fx()
	select("qol")


# ---------- yordamchilar ----------

## Mushtlangan qo'l uchun yo'nalish: forearm - bilak (kaftdan tirsakka), axis - ushlangan dasta o'qi. mirror = chap qo'l.
func _grip(forearm: Vector3, axis: Vector3, mirror: bool = false) -> Basis:
	var bz := axis.normalized()
	var bx := (forearm - bz * forearm.dot(bz)).normalized()
	return Basis(bx, bz.cross(bx) * (-1.0 if mirror else 1.0), bz)


## Qo'lqopli qo'l modeli. grip - modeldagi ushlash nuqtasi, at - u tushadigan joy (ota tugun fazosida).
## cuff/cuff_dir - yeng uchi va yo'nalishi (model fazosida): bilak kesilgan joyi ko'rinmasligi uchun yeng davom ettiriladi.
func _arm(model: String, sc: float, grip: Vector3, at: Vector3, bs: Basis, cuff: Vector3, cuff_dir: Vector3, cuff_r: float, left: bool = false) -> Node3D:
	if left:
		model += "_chap"
		bs = Basis(-bs.x, bs.y, bs.z)
		grip.x = -grip.x
		cuff.x = -cuff.x
		cuff_dir.x = -cuff_dir.x
	var n := Assets.make(model)
	bs = bs * sc
	n.transform = Transform3D(bs, at - bs * grip)
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = cuff_r * 1.05
	cy.bottom_radius = cuff_r
	cy.height = 0.9
	cy.radial_segments = 18
	mi.mesh = cy
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.25, 0.14)
	m.roughness = 0.95
	mi.material_override = m
	var d := cuff_dir.normalized()
	var side := d.cross(Vector3(0, 0, 1)).normalized()
	mi.transform = Transform3D(Basis(side, d, side.cross(d)), cuff + d * 0.43)
	n.add_child(mi)
	return n


## Asbob ushlagichi: modelning -X o'qi fwd tomonga, +Y o'qi taxminan up tomonga qaraydi; modeldagi grip nuqtasi at ga tushadi.
## Ushlagich fazosida: +X - orqaga (o'yinchiga), +Y - tepaga, +Z - chapga.
func _mount(model: String, sc: float, fwd: Vector3, up: Vector3, grip: Vector3, at: Vector3) -> Node3D:
	var bx := -fwd.normalized()
	var by := (up - bx * up.dot(bx)).normalized()
	var bb := Basis(bx, by, bx.cross(by))
	var h := Node3D.new()
	h.transform = Transform3D(bb, at - bb * (grip * sc))
	var m := Assets.make(model)
	m.scale = Vector3.ONE * sc
	h.add_child(m)
	return h


func _hold(t: String, n: Node3D) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).layers = 1 | 2          # 2-qatlam: faqat qo'ldagi narsalarni yorituvchi chiroq uchun
	add_child(n)
	_held[t] = n
	_rest[t] = n.transform
	n.visible = false


# ---------- asboblar ----------

func _build_hands() -> void:
	# ikki ochiq qo'lqopli qo'l. Bilak pastdan-orqadan keladi, barmoqlar oldinga qaraydi.
	var hands := Node3D.new()
	var e1 := Vector3(0.12, -0.5, 0.86).normalized()            # bilakning haqiqiy yo'nalishi (kaftdan tirsakka)
	var e2 := (Vector3(0, 1, 0) - e1 * e1.y).normalized()
	var hx := e1 * 0.94 - e2 * 0.34                             # modelda bilak kaftga nisbatan 20 gradus ko'tarilgan
	var hy := e1 * 0.34 + e2 * 0.94
	var hb := Basis(hx, hy, hx.cross(hy))
	var at := Vector3(0.36, -0.27, -0.7)
	var flip := Vector3(-1, 1, 1)
	var r := _arm("qol_ochiq", 0.85, Vector3(-0.1, 0.05, 0.0), at, hb, Vector3(0.22, 0.19, 0.0), Vector3(0.94, 0.34, 0), 0.1)
	var l := _arm("qol_ochiq", 0.85, Vector3(-0.1, 0.05, 0.0), at * flip, Basis(hb.x * flip, hb.y * flip, hb.z * flip), Vector3(0.22, 0.19, 0.0), Vector3(0.94, 0.34, 0), 0.1, true)
	hands.add_child(r)
	hands.add_child(l)
	_hand_nodes = [r, l]
	_hand_rest = [r.transform, l.transform]
	_hold("qol", hands)


func _build_blower() -> void:
	# o'ng qo'l ustki dastasidan ushlaydi, quvuri o'ng pastdan kadr o'rtasiga qarab ketadi
	var h := _mount("puflagich_qol", 1.3, Vector3(-0.24, -0.03, -0.97), Vector3(0.25, 0.97, 0.0), Vector3(0.22, 0.195, 0.117) / 1.3, Vector3(0.44, -0.37, -0.78))
	h.add_child(_arm("qol_ushlab", 0.6, FIST, Vector3(0.234, 0.345, 0.117), _grip(Vector3(0, -0.45, -0.9), Vector3(1, 0, 0)), FIST_CUFF, FIST_DIR, 0.13))
	_hold("puflagich", h)


func _build_machete() -> void:
	# tig'i tepaga-oldinga qaragan, yassi tomoni o'yinchiga ko'rinadi; o'ng qo'l dastasidan ushlaydi
	var by := Vector3(-0.32, 0.8, -0.5).normalized()
	var z0 := Vector3(-0.45, 0.1, 0.88)
	var bz := (z0 - by * z0.dot(by)).normalized()
	var bb := Basis(by.cross(bz), by, bz)
	var sc := 1.15
	_mac_pivot = Vector3(0.36, -0.42, -0.62)
	var h := Node3D.new()
	h.transform = Transform3D(bb, _mac_pivot - bb * Vector3(0, 0.075 * sc, 0))
	var m := Assets.make("machete_qol")
	m.scale = Vector3.ONE * sc
	h.add_child(m)
	var fore := bb.transposed() * Vector3(0.28, -0.55, 0.78)
	h.add_child(_arm("qol_ushlab", 0.6, FIST, Vector3(0, 0.075 * sc, 0), _grip(fore, Vector3(0, 1, 0)), FIST_CUFF, FIST_DIR, 0.13))
	_hold("machete", h)


func _build_saw() -> void:
	# o'ng qo'l orqa dastada, chap qo'l ustki dastada; shina oldinga-chapga qaraydi
	var sc := 1.15
	var h := _mount("arra_qol", sc, Vector3(-0.36, 0.03, -0.93), Vector3(0.1, 0.99, 0.0), Vector3(0.31, 0.13, 0.0), Vector3(0.34, -0.33, -0.46))
	h.add_child(_arm("qol_ushlab", 0.6, FIST, Vector3(0.31, 0.13, 0.0) * sc, _grip(Vector3(0.1, -0.45, -0.88), Vector3(1, 0, 0)), FIST_CUFF, FIST_DIR, 0.13))
	h.add_child(_arm("qol_ushlab", 0.6, FIST, Vector3(0.02, 0.29, 0.03) * sc, _grip(Vector3(0.62, -0.62, 0.0), Vector3(0, 0, 1), true), FIST_CUFF, FIST_DIR, 0.13, true))
	_hold("arra", h)


func _build_washer() -> void:
	# to'pponcha dastasidan o'ng qo'l ushlaydi, nayza oldinga qaraydi
	var grip := Vector3(0.27, 0.085, 0.0)
	var h := _mount("purkagich_qol", 1.0, Vector3(-0.2, 0.02, -0.98), Vector3(0.08, 1.0, 0.0), grip, Vector3(0.33, -0.33, -0.5))
	h.add_child(_arm("qol_ushlab", 0.6, FIST, grip, _grip(Vector3(0.55, -0.5, -0.62), Vector3(0.28, 1.0, 0.0)), FIST_CUFF, FIST_DIR, 0.13))
	_hold("purkagich", h)


func _build_log() -> void:
	_log = Assets.make("gola")
	_log.scale = Vector3.ONE * 1.1
	_log.transform = Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.FORWARD, 0.05) * 0.82, Vector3(0.0, -0.64, -0.95))
	for mi in _log.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).layers = 1 | 2
	add_child(_log)
	_log.visible = false


## Tepadan ko'rinish uchun: asboblar va g'o'la gavdaning qo'lida (o'ng tomon +X, old tomon -Z).
## Asbob har kadr o'ng kaftga ko'chiriladi (yo'nalishi gavdaga nisbatan o'zgarmaydi).
func setup_body(p: Walker) -> void:
	player = p
	_tp["puflagich"] = _mount("puflagich_qol", 1.0, Vector3(0.0, -0.32, -1.0), Vector3.UP, Vector3(0.22, 0.195, 0.117) / 1.3, Vector3.ZERO)
	_tp["arra"] = _mount("arra_qol", 1.0, Vector3(-0.25, -0.1, -1.0), Vector3.UP, Vector3(0.31, 0.13, 0.0), Vector3.ZERO)
	_tp["purkagich"] = _mount("purkagich_qol", 1.0, Vector3(0.0, -0.22, -1.0), Vector3.UP, Vector3(0.27, 0.085, 0.0), Vector3.ZERO)
	var mac := Node3D.new()
	mac.transform = Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0.0, -0.03, 0.0))
	mac.add_child(Assets.make("machete_qol"))
	_tp["machete"] = mac
	_tp_log = Assets.make("gola")
	_tp_log.transform = Transform3D(Basis(Vector3.UP, 0.08) * 0.9, Vector3.ZERO)
	for k: String in _tp:
		p.body.add_child(_tp[k])
		_tp_rest[k] = (_tp[k] as Node3D).transform
		(_tp[k] as Node3D).visible = false
	p.body.add_child(_tp_log)
	_tp_log.visible = false


# ---------- effektlar ----------

func _leaf_particles(amount: int, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://tex/barg_atlas.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 4
	m.particles_anim_v_frames = 4
	m.particles_anim_loop = false
	m.billboard_keep_scale = true          # busiz zarracha o'lchami hisobga olinmaydi (barg 1 m bo'lib qoladi)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -400.0
	pm.angular_velocity_max = 400.0
	pm.scale_min = 0.16
	pm.scale_max = 0.3
	pm.anim_offset_min = 0.0
	pm.anim_offset_max = 1.0
	p.process_material = pm
	return p


func _soft_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t


func _puff_particles(amount: int, life: float, col: Color, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_tex()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	return p


func _build_fx() -> void:
	_fx = Node3D.new()
	_fx.top_level = true
	add_child(_fx)
	# puflagich: barglar yerdan ko'tarilib oldinga uchadi
	_blow = _leaf_particles(170, 0.8)
	var bm := _blow.process_material as ParticleProcessMaterial
	bm.scale_min = 0.2
	bm.scale_max = 0.36
	bm.direction = Vector3(0, 0.22, -1)
	bm.spread = 19.0
	bm.initial_velocity_min = 5.0
	bm.initial_velocity_max = 10.0
	bm.gravity = Vector3(0, -3.2, 0)
	bm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	bm.emission_box_extents = Vector3(1.0, 0.1, 0.8)
	_fx.add_child(_blow)
	# bosimli suv: ingichka oqim va zarba joyidagi tuman
	_jet = _puff_particles(260, 0.28, Color(0.86, 0.94, 1.0, 0.55), 0.09)
	var jm := _jet.process_material as ParticleProcessMaterial
	jm.direction = Vector3(0, 0, -1)
	jm.spread = 1.6
	jm.initial_velocity_min = 18.0
	jm.initial_velocity_max = 20.0
	jm.gravity = Vector3(0, -1.5, 0)
	jm.scale_min = 0.7
	jm.scale_max = 1.5
	_fx.add_child(_jet)
	_mist = _puff_particles(70, 0.7, Color(0.9, 0.95, 1.0, 0.3), 0.5)
	var mm := _mist.process_material as ParticleProcessMaterial
	mm.direction = Vector3(0, 1, 0)
	mm.spread = 70.0
	mm.initial_velocity_min = 0.8
	mm.initial_velocity_max = 2.6
	mm.gravity = Vector3(0, -1.0, 0)
	mm.scale_min = 0.5
	mm.scale_max = 1.6
	_fx.add_child(_mist)
	# arra: qipiq
	_dust = _puff_particles(120, 0.55, Color(0.93, 0.8, 0.55, 0.9), 0.06)
	var dm := _dust.process_material as ParticleProcessMaterial
	dm.direction = Vector3(0, 0.5, 1)
	dm.spread = 38.0
	dm.initial_velocity_min = 1.5
	dm.initial_velocity_max = 4.5
	dm.gravity = Vector3(0, -8.0, 0)
	dm.scale_min = 0.5
	dm.scale_max = 1.4
	_fx.add_child(_dust)


## Puflagich barglari: at - yerdagi nuqta, dir - gorizontal yo'nalish.
func fx_blow(on: bool, at: Vector3 = Vector3.ZERO, dir: Vector3 = Vector3.FORWARD) -> void:
	_blow.emitting = on
	if on:
		_blow.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at + Vector3(0, 0.12, 0))


## Suv oqimi: nozzle dan hit gacha.
func fx_jet(on: bool, hit: Vector3 = Vector3.ZERO) -> void:
	_jet.emitting = on
	_mist.emitting = on
	if on:
		var d := hit - nozzle
		var dist := maxf(d.length(), 0.3)
		var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
		_jet.global_transform = Transform3D(Basis.looking_at(d / dist, up), nozzle)
		var jm := _jet.process_material as ParticleProcessMaterial
		jm.initial_velocity_min = dist / 0.27
		jm.initial_velocity_max = dist / 0.25
		_mist.global_position = hit - d / dist * 0.15


## Arra qipig'i: at nuqtada.
func fx_dust(on: bool, at: Vector3 = Vector3.ZERO) -> void:
	_dust.emitting = on
	if on:
		_dust.global_transform = Transform3D(global_transform.basis.orthonormalized(), at)


## Bir martalik barg sachrashi (buta chopilganda, o't yulinganda).
func burst(at: Vector3, count: int, size: float = 1.0) -> void:
	var p := _leaf_particles(count, 0.9)
	p.one_shot = true
	p.explosiveness = 0.92
	var pm := p.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 75.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -7.0, 0)
	pm.scale_min = 0.1 * size
	pm.scale_max = 0.24 * size
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35 * size
	_fx.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


# ---------- holat ----------

func select(t: String) -> void:
	if t != tool:
		_raise = 1.0
	tool = t
	_swing = 0.0


## Machete zarbasi boshlanadi. Qaytaradi: boshlandimi (oldingisi tugamagan bo'lsa - yo'q).
func swing() -> bool:
	if _swing > 0.0:
		return false
	_swing = SWING
	return true


func swinging() -> bool:
	return _swing > 0.0


func _process(dt: float) -> void:
	_t += dt
	_raise = maxf(_raise - dt * 3.5, 0.0)
	_phase = _phase + dt * 7.0 if working else 0.0
	var show_tool := "qol" if carrying else tool
	_up = move_toward(_up, 1.0 if (working or reach or carrying) else 0.0, dt * (4.5 if working or reach or carrying else 2.2))
	var third := player != null and player.third
	for k: String in _held:
		(_held[k] as Node3D).visible = k == show_tool and not hidden and not third
	_log.visible = carrying and not hidden and not third
	if player != null:
		# gavdaning ish holati
		player.pose_work = working
		player.pose_swing = 1.0 - _swing / SWING if tool == "machete" and _swing > 0.0 and not carrying else -1.0
		player.pose = "gola" if carrying else ("arra" if tool == "arra" else ("qol" if tool == "qol" else "asbob"))
	if third:
		var hr := player.body.hand(1)
		for k: String in _tp:
			var tn: Node3D = _tp[k]
			tn.visible = k == tool and not carrying
			if tn.visible:
				var tt: Transform3D = _tp_rest[k]
				if k == "machete" and _swing > 0.0:
					tt.basis = Basis(Vector3.RIGHT, -sin(pow(1.0 - _swing / SWING, 0.7) * PI) * 1.1) * tt.basis
				tt.origin += hr
				tn.transform = tt
		_tp_log.visible = carrying
		if carrying:
			_tp_log.position = (hr + player.body.hand(-1)) * 0.5 + Vector3(0.0, 0.1, -0.05)
	else:
		for k: String in _tp:
			(_tp[k] as Node3D).visible = false
		if _tp_log != null:
			_tp_log.visible = false
	var n: Node3D = _held.get(show_tool)
	if n == null:
		return
	var tr: Transform3D = _rest[show_tool]
	var sway := Vector3(sin(_t * 1.3) * 0.004, sin(_t * 1.9) * 0.005 - _raise * _raise * 0.55, 0.0)
	match show_tool:
		"qol":
			for i in 2:
				var hr: Transform3D = _hand_rest[i]
				if carrying:
					hr.origin += Vector3(0.1 if i == 0 else -0.1, -0.13, -0.16)
				else:
					# bo'sh qo'llar pastda, ko'rinmaydi; ish yaqinida ko'tariladi, ishlaganda oldinga-pastga cho'ziladi
					var k := maxf(sin(_phase * 1.1 + PI * i), 0.0) if working else 0.0
					var u := smoothstep(0.0, 1.0, _up)
					var tilt := Basis(Vector3.RIGHT, -0.4 - 0.22 * k)
					hr.basis = tilt * hr.basis
					hr.origin += Vector3(0.0, -0.75, 0.1).lerp(Vector3(0.0, -0.04 - 0.05 * k, -0.02 - 0.16 * k), u)
				var hn: Node3D = _hand_nodes[i]
				hn.transform = hn.transform.interpolate_with(hr, minf(dt * 14.0, 1.0))
		"machete":
			if _swing > 0.0:
				_swing = maxf(_swing - dt, 0.0)
				var k := 1.0 - _swing / SWING
				var a := sin(pow(k, 0.7) * PI)
				var rot := Transform3D(Basis(Vector3.RIGHT, -a * 1.25) * Basis(Vector3.FORWARD, a * 0.35), Vector3.ZERO)
				tr = Transform3D(Basis.IDENTITY, _mac_pivot + Vector3(-0.1, 0.06, -0.18) * a) * rot * Transform3D(Basis.IDENTITY, -_mac_pivot) * tr
		"arra":
			if working:
				tr.origin += Vector3(sin(_phase * 6.0) * 0.005 - 0.05, cos(_phase * 5.1) * 0.005 - 0.03, -0.12)
			else:
				tr.origin += Vector3(0, sin(_t * 23.0) * 0.0012, 0)
		"puflagich", "purkagich":
			if working:
				tr.origin += Vector3(sin(_phase * 5.0) * 0.004, cos(_phase * 4.3) * 0.004, 0.02)
	tr.origin += sway
	n.transform = n.transform.interpolate_with(tr, minf(dt * 18.0, 1.0)) if show_tool != "machete" or _swing <= 0.0 else tr
	if third:
		nozzle = player.body.global_transform * (player.body.hand(1) + Vector3(0.0, 0.05, -0.5))
	elif show_tool == "purkagich":
		nozzle = n.global_transform * Vector3(-0.44, 0.19, 0.0)
