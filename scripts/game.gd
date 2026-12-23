class_name Game
extends Node3D
## Vazifalar: 1-zona (so'qmoq va darvoza) va 2-zona (hovli va favvora). Vaqt bosimi yo'q, yutqazish yo'q.
## Barcha mantiq tick(dt) ichida: sinov uni to'g'ridan-to'g'ri chaqiradi.

const TOOLS: Array = [
	{"id": "qol", "name": "Qo'l", "icon": "qol"},
	{"id": "machete", "name": "Machete", "icon": "machete"},
	{"id": "arra", "name": "Zanjirli arra", "icon": "arra"},
	{"id": "puflagich", "name": "Barg puflagich", "icon": "puflagich"},
	{"id": "purkagich", "name": "Bosimli suv", "icon": "purkagich"},
]
const N_CUT: int = 4
const N_LOG: int = 5
const N_THICKET: int = 3
const N_BRAMBLE: int = 10
const N_WEED: int = 30
const HP: int = 3
const LEAF_GOAL: float = 0.86
const MOSS_GOAL: float = 0.92

var world: World
var player: Walker
var hud: Hud
var sfx: Sfx
var rig: Rig
var sky: SkyCtl
var owned: Dictionary = {"qol": true}
var tool: String = "qol"
var auto_use: bool = false          # sinov va suratlar: tugma bosilgandek
var st: Dictionary = {}
var carrying: int = -1
var save_path: String = "user://saqlov"     # .json (holat) va .png (xazon/mox xaritasi)
var ws_pos: Vector3                 # ustaxona
var mark_pos: Array = []            # arralash belgilari (dunyo fazosida)
var log_pos: Array = []
var pile_pos: Vector3
var thicket_pos: Array = []
var gate_c: Vector3
var karcher_pos: Vector3
var bramble_pos: Array = []
var weed_pos: Array = []
var fountain_c: Vector3
var valve_pos: Vector3
var _pine: Node3D
var _pine_body: StaticBody3D
var _marks: Array = []
var _logs: Array = []
var _pile_xf: Array = []
var _thicket: Array = []
var _thicket_body: StaticBody3D
var _gate_mat: ShaderMaterial
var _brambles: Array = []
var _weeds: Array = []
var _f_mat: ShaderMaterial
var _f_leaf: MeshInstance3D
var _f_water: MeshInstance3D
var _f_jet: GPUParticles3D
var _hit_t: float = -1.0
var _hit_target: Array = []
var _weed_t: float = 0.0
var _scoop_t: float = 0.0
var _ui_t: float = 0.0
var _save_t: float = 0.0
var _hint_e: String = ""
var _e_target: Array = []
var _done: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _flies: Array = []


static func fresh() -> Dictionary:
	var d := {"cuts": [], "logs": [], "thicket": [], "gate": 0.0, "bramble": [], "weed": [], "scoop": 0.0, "fwash": 0.0,
		"valve": false, "leaf1": false, "leaf2": false, "moss": false, "z1": false, "z2": false}
	for i in N_CUT:
		(d["cuts"] as Array).append(0.0)
	for i in N_LOG:
		(d["logs"] as Array).append(0)
	for i in N_THICKET:
		(d["thicket"] as Array).append(HP)
	for i in N_BRAMBLE:
		(d["bramble"] as Array).append(HP)
	for i in N_WEED:
		(d["weed"] as Array).append(1)
	return d


func setup(w: World, p: Walker, h: Hud, s: Sfx, r: Rig, k: SkyCtl, load_save: bool) -> void:
	world = w
	player = p
	hud = h
	sfx = s
	rig = r
	sky = k
	st = fresh()
	_rng.seed = 4711
	if load_save:
		_load()
	_build_pine()
	_build_gate()
	_build_yard()
	_build_fountain()
	for id: String in _task_ids():
		_done[id] = _progress(id) >= 1.0
	if bool(st["z1"]):
		_react(1, true)
	if bool(st["z2"]):
		_react(2, true)
	_ui(true)


# ---------- dunyodagi narsalar ----------

func _noshadow_far(n: Node, far: float) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).visibility_range_end = far
		(c as GeometryInstance3D).visibility_range_end_margin = 10.0


## Model ichida lx atrofidagi kesimning o'rtasi (tana qayerdan o'tishini topish uchun).
func _slab_center(holder: Node3D, lx: float, hw: float) -> Vector3:
	var ys: Array = []
	var zs: Array = []
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var rel := (mi as Node3D).transform
		var par := mi.get_parent()
		while par != holder:
			rel = (par as Node3D).transform * rel
			par = par.get_parent()
		var mesh := (mi as MeshInstance3D).mesh
		for sf in mesh.get_surface_count():
			var va: PackedVector3Array = mesh.surface_get_arrays(sf)[Mesh.ARRAY_VERTEX]
			for v in va:
				var q := rel * v
				if absf(q.x - lx) < hw:
					ys.append(q.y)
					zs.append(q.z)
	if ys.is_empty():
		return Vector3(lx, 0.3, 0.0)
	ys.sort()
	zs.sort()
	@warning_ignore("integer_division")
	return Vector3(lx, ys[ys.size() / 2], zs[zs.size() / 2])


func _build_pine() -> void:
	ws_pos = Vector3(World.P_START.x - 6.0, world.terrain.height(World.P_START.x - 6.0, World.P_START.y - 0.5), World.P_START.y - 0.5)
	var pts: PackedVector2Array = world.terrain.trails[0]["pts"]
	var bi := 1
	for i in range(1, pts.size() - 1):
		if absf(pts[i].y - 83.0) < absf(pts[bi].y - 83.0):
			bi = i
	var tan := (pts[bi + 1] - pts[bi - 1]).normalized()
	var axis := Vector2(-tan.y, tan.x)
	var sc := 1.5
	var c := pts[bi] + axis * 0.5
	var yaw := atan2(-axis.y, axis.x)
	var base := Vector3(c.x, world.terrain.height(c.x, c.y) - 0.06, c.y)
	var xf := Transform3D(Basis(Vector3.UP, yaw) * sc, base)
	# g'o'lalar va taxlam joyi (arra ishi tugagach paydo bo'ladi)
	for i in N_LOG:
		var lp := xf * Vector3(-2.5 + 1.05 * i, 0.0, 0.0)
		lp.y = world.terrain.height(lp.x, lp.z)
		log_pos.append(lp)
	var pj := bi
	while pj < pts.size() - 2 and pts[pj].distance_to(pts[bi]) < 9.0:
		pj += 1
	var t2 := (pts[pj + 1] - pts[pj - 1]).normalized()
	var side := Vector2(-t2.y, t2.x)
	var pc := pts[pj] + side * 3.6
	if not world._free(pc.x, pc.y, 1.8):
		side = -side
		pc = pts[pj] + side * 3.6
	var rack_yaw := atan2(-t2.y, t2.x)
	world.place("otin_taxlam", pc.x, pc.y, rad_to_deg(rack_yaw), true)
	pile_pos = Vector3(pc.x, world.terrain.height(pc.x, pc.y), pc.y)
	var slots := [Vector2(-1.1, 0.0), Vector2(0.0, 0.0), Vector2(1.1, 0.0), Vector2(-0.55, 0.31), Vector2(0.55, 0.31)]
	for sl: Vector2 in slots:
		var q := pc - side * 1.15 + t2 * sl.x
		_pile_xf.append(Transform3D(Basis(Vector3.UP, rack_yaw) * 1.1, Vector3(q.x, world.terrain.height(q.x, q.y) + sl.y, q.y)))
	for i in N_LOG:
		var g := Assets.make("gola")
		_noshadow_far(g, 90.0)
		add_child(g)
		_logs.append(g)
	# qulagan qarag'ay
	var cut_all := _cuts_done() >= N_CUT
	_pine = Assets.make("yiqilgan_qaragay")
	_pine.transform = xf
	add_child(_pine)
	_pine_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(5.6 * sc, 1.5, 0.9)
	cs.shape = bx
	_pine_body.add_child(cs)
	_pine_body.transform = Transform3D(Basis(Vector3.UP, yaw), base + Vector3(0, 0.6, 0))
	add_child(_pine_body)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.85, 0.25)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.8, 0.2)
	ring_mat.emission_energy_multiplier = 1.6
	for i in N_CUT:
		var lc := _slab_center(_pine, -2.1 + 0.95 * i, 0.12)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.15
		tm.outer_radius = 0.19
		tm.rings = 24
		tm.ring_segments = 8
		ring.mesh = tm
		ring.material_override = ring_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), lc)
		ring.visible = float(st["cuts"][i]) < 1.0
		_pine.add_child(ring)
		_marks.append(ring)
		mark_pos.append(xf * lc)
	if cut_all:
		_pine_gone(false)
	_place_logs()


func _pine_gone(fx: bool) -> void:
	if _pine != null:
		if fx and rig != null:
			for mp: Vector3 in mark_pos:
				rig.burst(mp, 14, 0.8)
		_pine.queue_free()
		_pine = null
		_pine_body.queue_free()
		_pine_body = null


func _place_logs() -> void:
	var show := _cuts_done() >= N_CUT
	var piled := 0
	for i in N_LOG:
		var g: Node3D = _logs[i]
		var s := int(st["logs"][i])
		g.visible = show and s != 1
		if s == 2:
			g.transform = _pile_xf[piled]
			piled += 1
		else:
			g.transform = Transform3D(Basis(Vector3.UP, 0.4 + i * 1.3) * 1.1, log_pos[i])


func _dirt_mat(amount: float, a: Color, b: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/kir.gdshader")
	m.set_shader_parameter("noise_tex", world.noise_tex)
	m.set_shader_parameter("amount", amount)
	m.set_shader_parameter("tint_a", a)
	m.set_shader_parameter("tint_b", b)
	return m


func _overlay(n: Node, m: Material) -> void:
	if n == null:
		return
	for c in n.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_overlay = m


func _bush(at: Vector2, sc: float) -> Node3D:
	var b := Assets.make("tikan_buta")
	b.position = Vector3(at.x, world.terrain.height(at.x, at.y) - 0.05, at.y)
	b.rotation.y = _rng.randf() * TAU
	b.scale = Vector3.ONE * sc
	b.set_meta("sc", sc)
	_noshadow_far(b, 110.0)
	add_child(b)
	return b


func _build_gate() -> void:
	var g := World.P_GATE
	var gy := world.terrain.height(g.x, g.y)
	gate_c = Vector3(g.x, gy + 2.2, g.y)
	_gate_mat = _dirt_mat(0.8 * (1.0 - float(st["gate"])), Color(0.15, 0.21, 0.08), Color(0.27, 0.2, 0.1))
	_overlay(world.gate_node, _gate_mat)
	var offs := [Vector2(-0.75, 1.0), Vector2(0.8, 0.3), Vector2(-0.1, -0.7)]
	for i in N_THICKET:
		var at := g + (offs[i] as Vector2)
		thicket_pos.append(Vector3(at.x, world.terrain.height(at.x, at.y), at.y))
		var b := _bush(at, 0.95)
		_thicket.append(b)
		_bush_state(b, int(st["thicket"][i]))
	_thicket_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.2, 2.6, 2.2)
	cs.shape = bx
	_thicket_body.add_child(cs)
	_thicket_body.position = Vector3(g.x, gy + 1.3, g.y + 0.2)
	add_child(_thicket_body)
	if _thicket_left() == 0:
		_thicket_body.queue_free()
		_thicket_body = null
	var kp := Vector2(-3.4, 38.6)
	world.place("karcher", kp.x, kp.y, 35.0, true)
	karcher_pos = Vector3(kp.x, world.terrain.height(kp.x, kp.y), kp.y)


func _bush_state(b: Node3D, hp: int) -> void:
	b.visible = hp > 0
	var sc: float = b.get_meta("sc")
	b.scale = Vector3.ONE * sc * (0.55 + 0.45 * hp / float(HP))


func _build_yard() -> void:
	var c := World.P_YARD
	var tries := 0
	while bramble_pos.size() < N_BRAMBLE and tries < 4000:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(4.5, 15.0)
		var p := c + Vector2(cos(a), sin(a)) * r
		if world.terrain.pave_at(p.x, p.y) < 0.6 or not world._free(p.x, p.y, 1.4):
			continue
		var ok := true
		for q: Vector3 in bramble_pos:
			if Vector2(q.x, q.z).distance_to(p) < 3.2:
				ok = false
		if not ok:
			continue
		bramble_pos.append(Vector3(p.x, world.terrain.height(p.x, p.y), p.y))
		var b := _bush(p, _rng.randf_range(0.6, 0.9))
		_brambles.append(b)
		_bush_state(b, int(st["bramble"][bramble_pos.size() - 1]))
		world.blocked.append([p, 1.0])
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.5, 0.58, 0.2)
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wm.roughness = 1.0
	wm.backlight_enabled = true
	wm.backlight = Color(0.3, 0.36, 0.1)
	var meshes: Array = []
	for i in 4:
		meshes.append(MeshKit.grass_clump(900 + i, 18))
	tries = 0
	while weed_pos.size() < N_WEED and tries < 6000:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(2.8, 16.2)
		var p := c + Vector2(cos(a), sin(a)) * r
		if world.terrain.pave_at(p.x, p.y) < 0.7 or not world._free(p.x, p.y, 0.5):
			continue
		var ok := true
		for q: Vector3 in weed_pos:
			if Vector2(q.x, q.z).distance_to(p) < 1.6:
				ok = false
		if not ok:
			continue
		var pos := Vector3(p.x, world.terrain.height(p.x, p.y), p.y)
		weed_pos.append(pos)
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[weed_pos.size() % 4]
		mi.material_override = wm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
		var s := _rng.randf_range(1.5, 2.2)
		mi.transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * 1.25, s)), pos - Vector3(0, 0.02, 0))
		mi.visible = int(st["weed"][weed_pos.size() - 1]) > 0
		add_child(mi)
		_weeds.append(mi)


func _build_fountain() -> void:
	var c := World.P_YARD
	var gy := world.terrain.height(c.x, c.y)
	fountain_c = Vector3(c.x, gy + 1.0, c.y)
	_f_mat = _dirt_mat(0.85 * (1.0 - float(st["fwash"])), Color(0.17, 0.26, 0.09), Color(0.27, 0.3, 0.12))
	_overlay(world.fountain_node, _f_mat)
	_f_leaf = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.12
	cm.bottom_radius = 1.12
	cm.height = 0.05
	cm.radial_segments = 28
	_f_leaf.mesh = cm
	var lm := StandardMaterial3D.new()
	lm.albedo_texture = load("res://tex/barg_gilam.jpg")
	lm.albedo_color = Color(0.85, 0.7, 0.55)
	lm.uv1_scale = Vector3(2.0, 2.0, 1.0)
	lm.roughness = 0.95
	_f_leaf.material_override = lm
	_f_leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_f_leaf)
	_f_water = MeshInstance3D.new()
	_f_water.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.2, 0.38, 0.42, 0.72)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.04
	wm.metallic = 0.35
	_f_water.material_override = wm
	_f_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_f_water.position = Vector3(c.x, gy + 0.5, c.y)
	add_child(_f_water)
	_f_jet = GPUParticles3D.new()
	_f_jet.amount = 420
	_f_jet.lifetime = 1.0
	_f_jet.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = rig._soft_tex()
	pmat.albedo_color = Color(0.9, 0.96, 1.0, 0.65)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.billboard_keep_scale = true
	q.material = pmat
	_f_jet.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 24.0
	pm.initial_velocity_min = 1.7
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	_f_jet.process_material = pm
	_f_jet.position = Vector3(c.x, gy + Assets.size(world.fountain_name).y - 0.3, c.y)
	add_child(_f_jet)
	# buloq krani: hovlidan yuqorida
	var cands := [Vector2(13.0, -25.5), Vector2(-12.0, -25.0), Vector2(15.5, -22.0), Vector2(-15.0, -21.0)]
	var vp: Vector2 = cands[0]
	for cd: Vector2 in cands:
		if world._free(cd.x, cd.y, 1.0) and world.terrain.path_at(cd.x, cd.y) < 0.2 and world.terrain.pave_at(cd.x, cd.y) < 0.2:
			vp = cd
			break
	world.place("kran", vp.x, vp.y, rad_to_deg(atan2(c.x - vp.x, c.y - vp.y)), true)
	valve_pos = Vector3(vp.x, world.terrain.height(vp.x, vp.y), vp.y)
	_fountain_state()


func _fountain_state() -> void:
	var c := World.P_YARD
	var gy := world.terrain.height(c.x, c.y)
	var sc := float(st["scoop"])
	_f_leaf.visible = sc < 1.0
	_f_leaf.position = Vector3(c.x, gy + 0.56 - sc * 0.22, c.y)
	_f_mat.set_shader_parameter("amount", 0.85 * (1.0 - float(st["fwash"])))
	_f_water.visible = bool(st["valve"])
	_f_jet.emitting = bool(st["valve"])


# ---------- vazifalar ----------

func _cuts_done() -> int:
	var n := 0
	for v in st["cuts"]:
		if float(v) >= 1.0:
			n += 1
	return n


func _logs_piled() -> int:
	var n := 0
	for v in st["logs"]:
		if int(v) == 2:
			n += 1
	return n


func _thicket_left() -> int:
	var n := 0
	for v in st["thicket"]:
		if int(v) > 0:
			n += 1
	return n


func _count_left(key: String) -> int:
	var n := 0
	for v in st[key]:
		if int(v) > 0:
			n += 1
	return n


func _task_ids() -> Array:
	return ["asbob", "qaragay", "gola", "barg1", "chakalak", "darvoza", "tikan", "ot", "barg2", "mox", "favvora", "kran"]


func _progress(id: String) -> float:
	match id:
		"asbob":
			return 1.0 if owned.has("arra") else 0.0
		"qaragay":
			var s := 0.0
			for v in st["cuts"]:
				s += clampf(float(v), 0.0, 1.0)
			return s / N_CUT
		"gola":
			return _logs_piled() / float(N_LOG)
		"barg1":
			return 1.0 if bool(st["leaf1"]) else clampf(world.dirt.clean_leaf(1) / LEAF_GOAL, 0.0, 0.999)
		"chakalak":
			return 1.0 - _thicket_left() / float(N_THICKET)
		"darvoza":
			return clampf(float(st["gate"]), 0.0, 1.0)
		"tikan":
			return 1.0 - _count_left("bramble") / float(N_BRAMBLE)
		"ot":
			return 1.0 - _count_left("weed") / float(N_WEED)
		"barg2":
			return 1.0 if bool(st["leaf2"]) else clampf(world.dirt.clean_leaf(2) / LEAF_GOAL, 0.0, 0.999)
		"mox":
			return 1.0 if bool(st["moss"]) else clampf(world.dirt.clean_moss() / MOSS_GOAL, 0.0, 0.999)
		"favvora":
			return clampf(float(st["scoop"]), 0.0, 1.0) * 0.5 + clampf(float(st["fwash"]), 0.0, 1.0) * 0.5
		"kran":
			return 1.0 if bool(st["valve"]) else 0.0
	return 0.0


func _task_text(id: String) -> String:
	match id:
		"asbob":
			var dw := Vector2(player.global_position.x - ws_pos.x, player.global_position.z - ws_pos.z).length()
			return "Ustaxonadan asboblarni oling" + ("  ·  %d m" % int(dw) if dw > 12.0 else "")
		"qaragay":
			return "Qulagan qarag'ayni arralang  %d/%d" % [_cuts_done(), N_CUT]
		"gola":
			return "G'o'lalarni taxlamga tashing  %d/%d" % [_logs_piled(), N_LOG]
		"barg1":
			return "So'qmoqni xazondan oching  %d%%" % int(_progress(id) * 100.0)
		"chakalak":
			return "Darvozadagi chakalakni choping  %d/%d" % [N_THICKET - _thicket_left(), N_THICKET]
		"darvoza":
			return "Darvozani yuving  %d%%" % int(_progress(id) * 100.0)
		"tikan":
			return "Tikanli butalarni choping  %d/%d" % [N_BRAMBLE - _count_left("bramble"), N_BRAMBLE]
		"ot":
			return "Tosh orasidagi o'tlarni yuling  %d/%d" % [N_WEED - _count_left("weed"), N_WEED]
		"barg2":
			return "Hovlini xazondan tozalang  %d%%" % int(_progress(id) * 100.0)
		"mox":
			return "Toshlardagi moxni yuving  %d%%" % int(_progress(id) * 100.0)
		"favvora":
			return "Favvorani tozalang  %d%%" % int(_progress(id) * 100.0)
		"kran":
			return "Buloq kranini oching"
	return id


func _task_icon(id: String) -> String:
	return {"asbob": "qol", "qaragay": "qaragay", "gola": "gola", "barg1": "barg", "chakalak": "tikan", "darvoza": "darvoza",
		"tikan": "tikan", "ot": "begona_ot", "barg2": "barg", "mox": "mox", "favvora": "favvora", "kran": "kran"}[id]


func _zone_tasks(z: int) -> Array:
	if z == 1:
		return ["asbob", "qaragay", "gola", "barg1", "chakalak", "darvoza"] if not owned.has("arra") else ["qaragay", "gola", "barg1", "chakalak", "darvoza"]
	return ["tikan", "ot", "barg2", "mox", "favvora", "kran"]


## Umumiy tiklanish (0..1).
func total() -> float:
	var s := 0.0
	var ids := _task_ids()
	for id: String in ids:
		s += _progress(id)
	return s / ids.size()


func shown_zone() -> int:
	if bool(st["z1"]):
		return 2
	var z := player.global_position.z if player != null else 100.0
	return 2 if z < 34.0 and _thicket_left() == 0 else 1


func _markers() -> Array:
	var out: Array = []
	var add := func(id: String, p: Vector3) -> void:
		out.append({"pos": Vector2(p.x, p.z), "icon": hud.icon(_task_icon(id)) if hud != null else null, "col": Color(1.0, 0.8, 0.3), "main": out.is_empty()})
	if not owned.has("arra"):
		add.call("asbob", ws_pos)
	if _cuts_done() < N_CUT:
		add.call("qaragay", mark_pos[1])
	elif _logs_piled() < N_LOG:
		add.call("gola", pile_pos)
	if _thicket_left() > 0:
		add.call("chakalak", gate_c + Vector3(0, 0, 3.0))
	elif float(st["gate"]) < 1.0:
		add.call("darvoza", gate_c + Vector3(0, 0, 3.0))
	if not owned.has("purkagich"):
		add.call("mox", karcher_pos)
	var yard := Vector3(World.P_YARD.x, 0, World.P_YARD.y)
	if _count_left("bramble") > 0:
		add.call("tikan", yard + Vector3(-10, 0, 7))
	if _count_left("weed") > 0:
		add.call("ot", yard + Vector3(10, 0, 7))
	if owned.has("purkagich") and not bool(st["moss"]):
		add.call("mox", yard + Vector3(-10, 0, -8))
	if not bool(st["leaf2"]):
		add.call("barg2", yard + Vector3(10, 0, -8))
	if float(st["scoop"]) < 1.0 or float(st["fwash"]) < 1.0:
		add.call("favvora", fountain_c)
	elif not bool(st["valve"]):
		add.call("kran", valve_pos)
	return out


func _ui(_force: bool = false) -> void:
	if hud == null:
		return
	var list: Array = []
	var sel := 0
	for i in TOOLS.size():
		var d: Dictionary = TOOLS[i]
		list.append({"id": d["id"], "name": d["name"], "icon": d["icon"], "owned": owned.has(d["id"])})
		if d["id"] == tool:
			sel = i
	hud.set_tools(list, sel)
	var z := shown_zone()
	var rows: Array = []
	if not bool(st["z2"]):
		for id: String in _zone_tasks(z):
			var k := _progress(id)
			rows.append({"icon": _task_icon(id), "text": _task_text(id), "k": k, "done": k >= 1.0})
	var head := ("1-hudud: So'qmoq va darvoza" if z == 1 else "2-hudud: Hovli va favvora") + "     %d%%" % int(total() * 100.0)
	if bool(st["z2"]):
		head = "Ikki hudud tiklandi     100%"
		rows.append({"icon": "favvora", "text": "Saroy, bog' va kuzatuv maydoni - keyingi versiyada", "k": 1.0, "done": true})
	hud.set_tasks(head, rows)
	hud.set_markers(_markers())


# ---------- boshqaruv ----------

func select(id: String) -> void:
	if carrying >= 0 or not owned.has(id) or id == tool:
		if not owned.has(id) and hud != null:
			hud.toast("Bu asbob hali yo'q" + (" - ustaxonadan oling" if id != "purkagich" else " - darvoza ortidagi nasosdan oling"), 3.0)
		return
	tool = id
	rig.select(id)
	_hit_t = -1.0
	if sfx != null:
		sfx.play("olindi", -16.0, 1.4)
	if hud != null:
		for d: Dictionary in TOOLS:
			if d["id"] == id:
				hud.tool_name(d["name"])
	_ui()


func cycle(step: int) -> void:
	var ids: Array = []
	for d: Dictionary in TOOLS:
		if owned.has(d["id"]):
			ids.append(d["id"])
	var i := ids.find(tool)
	select(ids[posmod(i + step, ids.size())])


func _unhandled_input(ev: InputEvent) -> void:
	if player == null or player.frozen:
		return
	if ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k := (ev as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_5:
			select(TOOLS[k - KEY_1]["id"])
		elif k == KEY_E:
			press_e()
		elif k == KEY_M:
			hud.toggle_map()
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var b := (ev as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
		elif b == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)


func _using() -> bool:
	if auto_use:
		return true
	if player.sitting or carrying >= 0 or (hud != null and hud.map_open()):
		return false
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _eye() -> Vector3:
	if player.third:
		return player.global_position + Vector3(0, 1.5, 0)
	return player.cam.global_position


## Qarash yo'nalishi. Tepadan kamerada: gavdaning ko'zidan ekran markazi yerga tushgan nuqtaga.
func _fwd() -> Vector3:
	var cf := -player.cam.global_transform.basis.z
	if not player.third:
		return cf
	var o := player.cam.global_position
	if o.is_equal_approx(_tp_o) and cf.is_equal_approx(_tp_f):
		return _tp_dir
	_tp_o = o
	_tp_f = cf
	var e := _eye()
	_tp_dir = Vector3(cf.x, minf(cf.y, -0.3), cf.z).normalized()
	var t := 1.0
	while t < 45.0:
		var p := o + cf * t
		if absf(p.x) > 239.0 or absf(p.z) > 239.0:
			break
		var gy := world.terrain.height(p.x, p.z)
		if p.y <= gy:
			var v := Vector3(p.x, gy, p.z) - e
			if v.length() > 0.6 and Vector2(v.x, v.z).dot(Vector2(cf.x, cf.z)) > 0.0:
				_tp_dir = v.normalized()
			break
		t += 0.25
	return _tp_dir


## Nishon tomon: ko'zdan c gacha, back metr yetmasdan.
func _toward(c: Vector3, back: float) -> Vector3:
	var e := _eye()
	var d := maxf(c.distance_to(e) - back, 1.0)
	return e + ((c - e).normalized() if player.third else _fwd()) * d


## Nishon ko'rinish markaziga yaqinmi va yetarlicha yaqindami.
func _aimed(p: Vector3, max_d: float, max_deg: float) -> bool:
	var v := p - _eye()
	var d := v.length()
	if player.third:
		# tepadan qaraganda balandlik emas, faqat yo'nalish va masofa hisobga olinadi
		var f := _fwd()
		var a := Vector2(v.x, v.z)
		return d < max_d + 0.6 and (a.length() < 0.6 or a.normalized().dot(Vector2(f.x, f.z).normalized()) > cos(deg_to_rad(minf(max_deg * 1.4, 70.0))))
	return d < max_d and (d < 0.4 or _fwd().dot(v / d) > cos(deg_to_rad(max_deg)))


## Qarash nuri yerga tegadigan nuqta (topilmasa Vector3.INF).
func ground_hit(max_d: float) -> Vector3:
	var o := _eye()
	var d := _fwd()
	var t := 0.3
	while t < max_d:
		var p := o + d * t
		if p.y <= world.terrain.height(p.x, p.z):
			return Vector3(p.x, world.terrain.height(p.x, p.z), p.z)
		t += 0.2
	return Vector3.INF


func _nearest(list: Array, alive: Array, off: Vector3, max_d: float, max_deg: float) -> int:
	var best := -1
	var bd := 1e9
	for i in list.size():
		if alive != null and i < alive.size() and float(alive[i]) <= 0.0:
			continue
		var p: Vector3 = (list[i] as Vector3) + off
		if not _aimed(p, max_d, max_deg):
			continue
		var d := p.distance_to(_eye())
		if d < bd:
			bd = d
			best = i
	return best


func _say(id: String, text: String) -> void:
	if sfx != null:
		sfx.play("bajarildi", -9.0)
	if hud != null:
		hud.toast("Bajarildi: " + text, 4.0)
	_done[id] = true


## E tugmasi: olish, qo'yish, ochish.
func press_e() -> void:
	if _e_target.is_empty():
		return
	match _e_target[0] as String:
		"asbob":
			for id: String in ["machete", "arra", "puflagich"]:
				owned[id] = true
			if sfx != null:
				sfx.play("olindi", -8.0)
			if hud != null:
				hud.toast("Olindi: machete, zanjirli arra, barg puflagich.  Tanlash: 1–5", 6.0)
			select("puflagich")
		"nasos":
			owned["purkagich"] = true
			if sfx != null:
				sfx.play("olindi", -8.0)
			if hud != null:
				hud.toast("Olindi: bosimli suv (5). Mox va zangni yuvadi.", 6.0)
			select("purkagich")
		"gola":
			carrying = int(_e_target[1])
			st["logs"][carrying] = 1
			rig.carrying = true
			if sfx != null:
				sfx.play("gola", -14.0, 1.3)
			_place_logs()
		"taxlam":
			st["logs"][carrying] = 2
			carrying = -1
			rig.carrying = false
			if sfx != null:
				sfx.play("gola", -7.0)
			_place_logs()
		"kran":
			st["valve"] = true
			if sfx != null:
				sfx.play("kran", -6.0)
				sfx.fountain(fountain_c)
			_fountain_state()
	_e_target = []
	_check()
	_ui()


func _find_e() -> void:
	_e_target = []
	_hint_e = ""
	var pp := player.global_position
	if carrying >= 0:
		if pp.distance_to(pile_pos) < 4.2:
			_e_target = ["taxlam"]
			_hint_e = "E - g'o'lani taxlamga qo'yish"
		else:
			_hint_e = "G'o'lani o'tin taxlamiga olib boring (xaritada belgilangan)"
		return
	if not owned.has("arra") and pp.distance_to(ws_pos) < 5.0:
		_e_target = ["asbob"]
		_hint_e = "E - asboblarni olish"
		return
	if not owned.has("purkagich") and pp.distance_to(karcher_pos) < 3.2:
		_e_target = ["nasos"]
		_hint_e = "E - bosimli suv nasosini olish"
		return
	if _cuts_done() >= N_CUT:
		for i in N_LOG:
			if int(st["logs"][i]) == 0 and pp.distance_to(log_pos[i]) < 2.4 and _aimed((log_pos[i] as Vector3) + Vector3(0, 0.2, 0), 3.6, 50.0):
				_e_target = ["gola", i]
				_hint_e = "E - g'o'lani ko'tarish"
				return
	if not bool(st["valve"]) and pp.distance_to(valve_pos) < 3.0:
		if float(st["fwash"]) >= 1.0:
			_e_target = ["kran"]
			_hint_e = "E - kranni ochish"
		else:
			_hint_e = "Avval favvorani tozalang, keyin suv bering"


## Qo'ldagi asbobga mos kelmaydigan nishonga qaralganda maslahat.
func _wrong_tool_hint() -> String:
	var need := ""
	if _cuts_done() < N_CUT and _nearest(mark_pos, st["cuts"].map(func(v: float) -> float: return 1.0 - v), Vector3.ZERO, 3.6, 24.0) >= 0:
		need = "arra"
	elif _nearest(thicket_pos, st["thicket"], Vector3(0, 0.7, 0), 3.0, 40.0) >= 0 or _nearest(bramble_pos, st["bramble"], Vector3(0, 0.5, 0), 3.0, 36.0) >= 0:
		need = "machete"
	elif _nearest(weed_pos, st["weed"], Vector3(0, 0.15, 0), 2.6, 22.0) >= 0:
		need = "qol"
	if need == "" or need == tool:
		return ""
	if not owned.has(need):
		return "Buning uchun asbob kerak - ustaxonada (so'qmoq boshida)"
	for i in TOOLS.size():
		if TOOLS[i]["id"] == need:
			return "Buning uchun: %s  [%d]" % [TOOLS[i]["name"], i + 1]
	return ""


# ---------- asosiy qadam ----------

var _tp_o: Vector3 = Vector3.INF
var _tp_f: Vector3
var _tp_dir: Vector3 = Vector3.FORWARD


func tick(dt: float) -> void:
	var use := _using()
	var work := -1.0
	var working := false
	var fx_b := false
	var fx_j := false
	var fx_d := false
	_find_e()
	match tool if carrying < 0 else "":
		"qol":
			if use:
				var wi := _nearest(weed_pos, st["weed"], Vector3(0, 0.15, 0), 2.7, 24.0)
				if wi >= 0:
					working = true
					_weed_t += dt
					work = _weed_t / 0.4
					if _weed_t >= 0.4:
						_weed_t = 0.0
						st["weed"][wi] = 0
						(_weeds[wi] as Node3D).visible = false
						rig.burst((weed_pos[wi] as Vector3) + Vector3(0, 0.2, 0), 7, 0.6)
						if sfx != null:
							sfx.play_any("yul", 3, -8.0)
						_check()
				elif float(st["scoop"]) < 1.0 and _aimed(fountain_c, 3.9, 55.0):
					working = true
					st["scoop"] = minf(float(st["scoop"]) + dt / 8.0, 1.0)
					work = float(st["scoop"])
					_scoop_t -= dt
					if _scoop_t <= 0.0:
						_scoop_t = 0.7
						rig.burst(fountain_c + Vector3(0, -0.3, 0), 10, 0.9)
						if sfx != null:
							sfx.play_any("barg", 3, -8.0)
					_fountain_state()
					_check()
				else:
					_weed_t = 0.0
			else:
				_weed_t = 0.0
		"machete":
			if use and _hit_t < 0.0 and rig.swing():
				_hit_t = 0.2
				var ti := _nearest(thicket_pos, st["thicket"], Vector3(0, 0.7, 0), 3.0, 42.0)
				var bi := _nearest(bramble_pos, st["bramble"], Vector3(0, 0.5, 0), 3.0, 38.0)
				_hit_target = ["thicket", ti] if ti >= 0 else (["bramble", bi] if bi >= 0 else [])
				if sfx != null:
					sfx.play_any("silkit", 3, -12.0)
			if _hit_t >= 0.0:
				_hit_t -= dt
				if _hit_t < 0.0:
					_hit_t = -1.0
					if auto_use:
						rig._swing = 0.0
					_machete_hit()
		"arra":
			if use:
				working = true
				var mi := _nearest(mark_pos, st["cuts"].map(func(v: float) -> float: return 1.0 - v), Vector3.ZERO, 3.4, 22.0)
				if mi >= 0:
					st["cuts"][mi] = float(st["cuts"][mi]) + dt / 2.6
					work = float(st["cuts"][mi])
					fx_d = true
					rig.fx_dust(true, mark_pos[mi])
					if float(st["cuts"][mi]) >= 1.0:
						st["cuts"][mi] = 1.0
						(_marks[mi] as Node3D).visible = false
						if sfx != null:
							sfx.play("gola", -8.0, 0.9)
						if _cuts_done() >= N_CUT:
							_pine_gone(true)
							_place_logs()
						_check()
		"puflagich":
			if use:
				working = true
				var f := _fwd()
				var flat := Vector2(f.x, f.z).normalized()
				var hit := ground_hit(6.0)
				var pp := Vector2(player.global_position.x, player.global_position.z)
				var at := pp + flat * 3.2
				if hit != Vector3.INF:
					var v := Vector2(hit.x, hit.z) - pp
					at = pp + v.normalized() * clampf(v.length(), 1.3, 4.6) if v.length() > 0.01 else at
				var moved := world.dirt.blow(at, flat, 1.7, dt * 7.0)
				if moved > 0.015:
					fx_b = true
					rig.fx_blow(true, Vector3(at.x, world.terrain.height(at.x, at.y), at.y), Vector3(flat.x, 0, flat.y))
				_check_dirt()
		"purkagich":
			if use:
				working = true
				var hit := ground_hit(7.5)
				var target := _eye() + _fwd() * 6.0
				if _aimed(gate_c, 9.5, 30.0) and float(st["gate"]) < 1.0:
					st["gate"] = minf(float(st["gate"]) + dt / 10.0, 1.0)
					_gate_mat.set_shader_parameter("amount", 0.8 * (1.0 - float(st["gate"])))
					work = float(st["gate"])
					target = _toward(gate_c, 0.4)
					_check()
				elif _aimed(fountain_c, 5.5, 22.0) and float(st["fwash"]) < 1.0:
					target = _toward(fountain_c, 1.2)
					if float(st["scoop"]) >= 1.0:
						st["fwash"] = minf(float(st["fwash"]) + dt / 9.0, 1.0)
						work = float(st["fwash"])
						_fountain_state()
						_check()
					elif hud != null:
						hud.toast("Avval favvora ichidagi xazonni qo'lda oling  [1]", 2.0)
				elif hit != Vector3.INF:
					target = hit
					world.dirt.wash(Vector2(hit.x, hit.z), 1.0, dt * 2.6)
					_check_dirt()
				fx_j = true
				rig.fx_jet(true, target)
	rig.working = working
	rig.reach = tool == "qol" and carrying < 0 and (not _e_target.is_empty() or _nearest(weed_pos, st["weed"], Vector3(0, 0.15, 0), 2.7, 24.0) >= 0 or (float(st["scoop"]) < 1.0 and _aimed(fountain_c, 3.9, 55.0)))
	if not fx_b:
		rig.fx_blow(false)
	if not fx_j:
		rig.fx_jet(false)
	if not fx_d:
		rig.fx_dust(false)
	world.dirt.flush()
	if sfx != null:
		sfx.loop("arra", tool == "arra" and carrying < 0, -7.0 if working else -24.0, 1.0 if fx_d else (0.86 if working else 0.6))
		sfx.loop("puflagich", working and tool == "puflagich", -9.0)
		sfx.loop("purkagich", working and tool == "purkagich", -9.0)
	if hud != null:
		hud.work(work)
		var hint := _hint_e
		if hint == "" and player.near_seat >= 0 and not player.sitting:
			hint = "E - o'tirish"
		if hint == "":
			hint = _wrong_tool_hint()
		hud.hint(hint)
	player.e_busy = not _e_target.is_empty() or carrying >= 0
	_ui_t -= dt
	if _ui_t <= 0.0:
		_ui_t = 0.25
		_ui()
	_save_t += dt
	if _save_t > 30.0:
		save()


func _machete_hit() -> void:
	if _hit_target.is_empty():
		return
	var key: String = "thicket" if _hit_target[0] == "thicket" else "bramble"
	var i := int(_hit_target[1])
	var nodes: Array = _thicket if key == "thicket" else _brambles
	var poss: Array = thicket_pos if key == "thicket" else bramble_pos
	var hp := int(st[key][i]) - 1
	st[key][i] = hp
	_bush_state(nodes[i], hp)
	rig.burst((poss[i] as Vector3) + Vector3(0, 0.6, 0), 16 if hp > 0 else 34, 1.0)
	if sfx != null:
		sfx.play_any("chop", 3, -6.0)
	if key == "thicket" and _thicket_left() == 0 and _thicket_body != null:
		_thicket_body.queue_free()
		_thicket_body = null
		if sfx != null:
			sfx.play("darvoza", -8.0)
	_check()


func _check_dirt() -> void:
	var d := world.dirt
	if not bool(st["leaf1"]) and d.clean_leaf(1) >= LEAF_GOAL:
		st["leaf1"] = true
		d.clear(1, "leaf")
		_check()
	if not bool(st["leaf2"]) and d.clean_leaf(2) >= LEAF_GOAL:
		st["leaf2"] = true
		d.clear(2, "leaf")
		_check()
	if not bool(st["moss"]) and d.clean_moss() >= MOSS_GOAL:
		st["moss"] = true
		d.clear(2, "moss")
		_check()


## Vazifa va hudud yakunlarini tekshiradi.
func _check() -> void:
	for id: String in _task_ids():
		if not bool(_done.get(id, false)) and _progress(id) >= 1.0:
			_say(id, _task_text(id).split("  ")[0])
	if not bool(st["z1"]):
		var ok := true
		for id: String in ["qaragay", "gola", "barg1", "chakalak", "darvoza"]:
			ok = ok and _progress(id) >= 1.0
		if ok:
			st["z1"] = true
			_react(1, false)
	if not bool(st["z2"]):
		var ok := true
		for id: String in ["tikan", "ot", "barg2", "mox", "favvora", "kran"]:
			ok = ok and _progress(id) >= 1.0
		if ok:
			st["z2"] = true
			_react(2, false)
	_ui()


## Tabiatning javobi: hudud tiklanganda qushlar ko'payadi, kapalaklar qaytadi.
func _react(z: int, quiet: bool) -> void:
	if sfx != null:
		sfx.birds_k = maxf(sfx.birds_k, 1.7 if z == 1 else 2.4)
		if bool(st["valve"]):
			sfx.fountain(fountain_c)
	if z == 1:
		var pts: PackedVector2Array = world.terrain.trails[0]["pts"]
		for i in range(6, pts.size() - 20, 22):
			_butterflies(Vector3(pts[i].x, world.terrain.height(pts[i].x, pts[i].y) + 1.0, pts[i].y), Vector3(5, 0.8, 5), 5)
	else:
		_butterflies(Vector3(World.P_YARD.x, world.terrain.height(World.P_YARD.x, World.P_YARD.y) + 1.1, World.P_YARD.y), Vector3(13, 0.9, 13), 14)
	if quiet:
		return
	if sfx != null:
		sfx.play("zona", -5.0)
	if hud != null:
		hud.title("So'qmoq va darvoza tiklandi" if z == 1 else "Hovli va favvora tiklandi")
		hud.toast("Qushlar ko'paydi, kapalaklar qaytdi." if z == 1 else "Favvora yana ishlayapti. Keyingi hududlar - keyingi versiyada.", 9.0)
	save()


func _butterflies(at: Vector3, ext: Vector3, n: int) -> void:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 9.0
	p.preprocess = 9.0
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.056)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _wing_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = ext
	pm.direction = Vector3(1, 0.1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.6
	pm.turbulence_noise_scale = 2.2
	pm.turbulence_influence_min = 0.25
	pm.turbulence_influence_max = 0.5
	pm.scale_min = 0.8
	pm.scale_max = 1.4
	pm.color = Color(1.0, 0.82, 0.4)
	pm.hue_variation_min = -0.08
	pm.hue_variation_max = 0.1
	p.process_material = pm
	p.position = at
	p.visibility_aabb = AABB(-ext - Vector3(6, 4, 6), (ext + Vector3(6, 4, 6)) * 2.0)
	add_child(p)
	_flies.append(p)


var _wing: ImageTexture

func _wing_tex() -> ImageTexture:
	if _wing != null:
		return _wing
	var im := Image.create(32, 24, false, Image.FORMAT_RGBA8)
	for y in 24:
		for x in 32:
			var dx := absf(x - 15.5)
			var dy := absf(y - 11.5)
			# ikki uchburchak qanot (uchi o'rtada) va ingichka tana
			if dx > 1.0 and dx < 14.0 and dy < dx * 0.85 and dy < 11.0:
				var edge := dx > 13.0
				im.set_pixel(x, y, Color(0.3, 0.2, 0.12, 1) if edge else Color(1, 1, 1, 1))
			elif dx <= 1.0 and dy < 7.0:
				im.set_pixel(x, y, Color(0.15, 0.1, 0.06, 1))
	_wing = ImageTexture.create_from_image(im)
	return _wing


## Suratlar uchun ko'rinishlar: nom -> [ko'z (y - yerdan balandlik), nishon (y - yerdan), soat]
func views() -> Dictionary:
	var out: Dictionary = {}
	var m: Vector3 = mark_pos[1]
	var pts: PackedVector2Array = world.terrain.trails[0]["pts"]
	var bi := 1
	for i in range(1, pts.size() - 1):
		if absf(pts[i].y - 87.5) < absf(pts[bi].y - 87.5):
			bi = i
	out["v_qaragay"] = [Vector3(pts[bi].x, 1.62, pts[bi].y), Vector3(m.x, 0.45, m.z), 9.3]
	out["v_qaragay2"] = [Vector3(m.x - 1.4, 1.62, m.z + 2.3), Vector3(m.x, 0.35, m.z), 9.3]
	out["v_soqmoq"] = [Vector3(13.2, 1.62, 136.0), Vector3(13.0, 0.0, 131.5), 9.0]
	out["v_darvoza"] = [Vector3(0.6, 1.62, 49.6), Vector3(0.0, 1.3, 44.5), 9.8]
	out["v_darvoza2"] = [Vector3(1.0, 1.62, 51.5), Vector3(0.0, 2.6, 44.0), 9.8]
	out["v_hovli"] = [Vector3(-2.0, 1.62, 9.0), Vector3(-1.0, 0.0, 4.5), 10.6]
	out["v_hovli2"] = [Vector3(6.0, 1.62, 6.0), Vector3(0.0, 0.8, -5.0), 10.6]
	out["v_favvora"] = [Vector3(2.4, 1.62, -1.6), Vector3(0.0, 0.9, -5.0), 10.9]
	out["v_kran"] = [Vector3(valve_pos.x - 1.6, 1.62, valve_pos.z + 2.2), Vector3(valve_pos.x, 0.5, valve_pos.z), 11.0]
	out["v_ustaxona"] = [Vector3(ws_pos.x + 5.5, 1.62, ws_pos.z + 2.0), Vector3(ws_pos.x, 1.2, ws_pos.z), 8.6]
	return out


# ---------- saqlash ----------

func save(base: String = "") -> void:
	var path := (base if base != "" else save_path) + ".json"
	var dirt_path := (base if base != "" else save_path) + ".png"
	_save_t = 0.0
	var logs: Array = (st["logs"] as Array).duplicate()
	for i in logs.size():
		if int(logs[i]) == 1:
			logs[i] = 0
	var d := st.duplicate(true)
	d["logs"] = logs
	var pp := player.global_position
	var out := {"v": 1, "st": d, "owned": owned.keys(), "tool": tool, "pos": [pp.x, pp.y, pp.z], "yaw": player.yaw, "third": player.third, "hour": sky.hour if sky != null else 8.0}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(out))
	f.close()
	world.dirt.save_png(dirt_path)


func _load(base: String = "") -> bool:
	var path := (base if base != "" else save_path) + ".json"
	var dirt_path := (base if base != "" else save_path) + ".png"
	if not FileAccess.file_exists(path):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or not (d as Dictionary).has("st"):
		return false
	var def := fresh()
	var got: Dictionary = d["st"]
	for k: String in def:
		if not got.has(k):
			continue
		if def[k] is Array:
			var a: Array = def[k]
			var b: Array = got[k]
			for i in mini(a.size(), b.size()):
				a[i] = float(b[i]) if k == "cuts" else int(b[i])
		elif def[k] is bool:
			def[k] = bool(got[k])
		else:
			def[k] = float(got[k])
	st = def
	owned = {"qol": true}
	for id in d.get("owned", []):
		owned[String(id)] = true
	tool = String(d.get("tool", "qol"))
	player.set_view(bool(d.get("third", false)))
	if not owned.has(tool):
		tool = "qol"
	world.dirt.load_png(dirt_path)
	if bool(st["leaf1"]):
		world.dirt.clear(1, "leaf")
	if bool(st["leaf2"]):
		world.dirt.clear(2, "leaf")
	if bool(st["moss"]):
		world.dirt.clear(2, "moss")
	if d.has("pos") and player != null:
		var p: Array = d["pos"]
		player.global_position = Vector3(float(p[0]), float(p[1]) + 0.2, float(p[2]))
		player.look(float(d.get("yaw", 0.0)), -0.5 if player.third else 0.0)
	if d.has("hour") and sky != null:
		sky.hour = float(d["hour"])
	if rig != null:
		rig.select(tool)
	return true
