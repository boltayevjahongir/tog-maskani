extends Node3D
## Tog' Maskani: bosh sahna. Buyruq qatori (-- dan keyin):
##   --soat=7.5      kun vaqti          --yengil       past sozlama
##   --suratlar --out=<papka>           tayyor nuqtalardan skrinshotlar (--faqat=nom1,nom2)
##   --kamera=x,y,z,tx,ty,tz            qo'shimcha "maxsus" surati
##   --olchov                           kadr tezligini o'lchash

const SHOTS: Dictionary = {
	"boshi": [Vector3(9, 1.7, 152), Vector3(13, 1.2, 128), 8.2],
	"ustaxona": [Vector3(13.5, 1.7, 153.5), Vector3(3, 1.2, 148), 9.5],
	"soqmoq": [Vector3(-11.5, 1.7, 88), Vector3(-4, 1.6, 68), 8.6],
	"darvoza": [Vector3(1.5, 1.7, 56), Vector3(0, 1.9, 44), 9.5],
	"hovli": [Vector3(-3, 1.8, 13), Vector3(0, 1.4, -5), 10.5],
	"hovli_shom": [Vector3(12, 1.7, 6), Vector3(0, 1.6, -5), 18.9],
	"saroy": [Vector3(4, 1.7, -42), Vector3(-6, 3.0, -62), 15.5],
	"bog": [Vector3(-31, 1.7, -13), Vector3(-46, 0.8, -22), 11.5],
	"koprik": [Vector3(34.5, 2.2, -17.0), Vector3(41.0, 0.4, -20.0), 13.0],
	"manzara": [Vector3(67.6, 1.75, -18), Vector3(400, -40, 40), 15.5],
	"manzara_tong": [Vector3(67.2, 1.75, -22), Vector3(400, -20, 120), 6.6],
	"irmoq": [Vector3(66.5, 1.9, 55), Vector3(56, 0.2, 42), 12.0],
	"orman": [Vector3(44, 1.7, 88), Vector3(30, 2.5, 110), 14.2],
	"tun": [Vector3(6, 1.7, 10), Vector3(-2, 1.4, -6), 22.5],
	"tepadan": [Vector3(60, 150, 190), Vector3(0, 0, -10), 10.0],
}

var opt: Dictionary = {}
var world: World
var sky: SkyCtl
var player: Walker
var hud: Hud
var sfx: Sfx
var rig: Rig
var game: Game
var _place: String = ""
var _fast: bool = false
var _quality: int = 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var s := a.trim_prefix("--")
		var kv := s.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	var auto := opt.has("suratlar") or opt.has("olchov") or opt.has("sinov")
	get_viewport().mesh_lod_threshold = 2.5
	var t0 := Time.get_ticks_msec()
	sky = SkyCtl.new()
	sky.light_mode = opt.has("yengil")
	sky.hour = float(opt.get("soat", "7.6"))
	add_child(sky)
	world = World.new()
	world.light_mode = opt.has("yengil")
	add_child(world)
	world.build()
	player = Walker.new()
	player.world = world
	player.frozen = auto
	add_child(player)
	player.global_position = world.spawn
	player.look(world.spawn_yaw, 0.0)
	hud = Hud.new()
	add_child(hud)
	hud.visible = not opt.has("suratlar")
	if not opt.has("ovozsiz") and DisplayServer.get_name() != "headless":
		sfx = Sfx.new()
		add_child(sfx)
		sfx.setup(world, sky, player)
		player.stepped.connect(sfx.step)
	player.seat_changed.connect(func(on: bool) -> void: hud.toast("Dam oling. Turish: E yoki W" if on else "", 4.0))
	rig = Rig.new()
	player.cam.add_child(rig)
	rig.setup_body(player)
	game = Game.new()
	add_child(game)
	if opt.has("saqlov"):
		game.save_path = opt["saqlov"]
	elif auto:
		game.save_path = "user://sinov"          # sinov va suratlar haqiqiy saqlovga tegmaydi
	game.setup(world, player, hud, sfx, rig, sky, (not auto or opt.has("saqlov")) and not opt.has("yangi"))
	hud.setup_map(world, player, MapView.render(world))
	if opt.has("asbob"):
		for d: Dictionary in Game.TOOLS:
			game.owned[d["id"]] = true
		game.select(opt["asbob"])
	if opt.has("tashish"):
		for i in Game.N_CUT:
			game.st["cuts"][i] = 1.0
		game._pine_gone(false)
		game.st["logs"][0] = 1
		game.carrying = 0
		rig.carrying = true
		game._place_logs()
	if not auto and not game.owned.has("arra") and player.global_position.distance_to(world.spawn) < 2.0:
		# yangi o'yin: birinchi ko'rinadigan narsa - ustaxona
		var dw := game.ws_pos - player.global_position
		player.look(atan2(-dw.x, -dw.z), -0.03)
	if opt.has("joy"):
		# tekshiruv: o'yinchini berilgan joyga qo'yish (--joy=x,z --yonalish=gradus), --yur / --yugur / --yon bilan o'zi yuradi
		var jc := (opt["joy"] as String).split_floats(",")
		player.global_position = Vector3(jc[0], world.terrain.height(jc[0], jc[1]) + 0.1, jc[1])
		player.look(deg_to_rad(float(opt.get("yonalish", "0"))), player.pitch)
	if opt.has("yur") or opt.has("yugur"):
		player.auto_move = Vector2(float(opt.get("yon", "0")), (float(opt["yur"]) if opt.get("yur", "") != "" else 1.0))
		player.auto_run = opt.has("yugur")
	game.auto_use = opt.has("avto")
	if opt.has("tepadan"):
		player.set_view(true)
	rig.hidden = opt.has("suratlar") and not opt.has("asbob") and not opt.has("tashish") and not opt.has("qollar")
	hud.visible = not opt.has("suratlar") or opt.has("hud")
	if opt.has("pauza"):
		hud.pause(true)
	if opt.has("gavda") and opt.has("kamera"):
		# harakatni tekshirish: --kamera nishoniga gavda qo'yiladi, --faza/--tezlik/--holat/--zarba bilan qotiriladi
		var c := (opt["kamera"] as String).split_floats(",")
		player.set_view(false)
		var demo := Body.new()
		add_child(demo)
		demo.position = Vector3(c[3], world.terrain.height(c[3], c[5]), c[5])
		demo.rotation.y = deg_to_rad(float(opt.get("buril", "0")))
		for i in 40:
			demo.animate(0.1, float(opt.get("faza", "0")), float(opt.get("tezlik", "0")), Walker.WALK, Walker.RUN, not opt.has("havoda"), opt.get("holat", ""), opt.has("ishlab"), float(opt.get("zarba", "-1")))
	if opt.has("yozuv"):
		hud.title("Tog' Maskani")
		hud.toast("Oldingizdagi ustaxonadan asboblarni oling (E) yoki shunchaki sayr qiling.", 60.0)
	world.stats["qurish_ms"] = Time.get_ticks_msec() - t0
	set_quality({"past": 0, "orta": 1, "yuqori": 2}.get(opt.get("sifat", "yuqori" if opt.has("suratlar") else "orta"), 1))
	# tezlikni tekshirish uchun kalitlar (--x_tuman, --x_ssao, --x_msaa, --x_soya, --x_archa, --x_glb, --x_ot)
	if opt.has("x_tuman"):
		sky.light_mode = true
	if opt.has("x_filtr"):
		RenderingServer.directional_soft_shadow_filter_set_quality(int(opt["x_filtr"]))
	if opt.has("x_glow"):
		sky.env.glow_enabled = false
	if opt.has("x_ssao"):
		sky.env.ssao_enabled = false
	if opt.has("x_lod"):
		get_viewport().mesh_lod_threshold = float(opt["x_lod"])
	if opt.has("x_olcham"):
		get_viewport().scaling_3d_scale = float(opt["x_olcham"])
	if opt.has("x_msaa"):
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if opt.has("x_soya"):
		sky.sun.shadow_enabled = false
	for c in world.get_children():
		if opt.has("x_archa") and String(c.name).begins_with("Archa"):
			c.visible = false
		if opt.has("x_glb") and (String(c.name).contains("daraxt_") or String(c.name).contains("buta")):
			c.visible = false
	print("DUNYO ", world.stats)
	if opt.has("batafsil"):
		var by: Dictionary = {}
		for c in world.get_children():
			var key := String(c.name).lstrip("@").split("@")[0].split("_")[0].rstrip("0123456789")
			var tris := 0
			var nodes: Array = [c]
			nodes.append_array(c.find_children("*", "GeometryInstance3D", true, false))
			for g in nodes:
				if g is MultiMeshInstance3D:
					var mm := (g as MultiMeshInstance3D).multimesh
					tris += mm.instance_count * _tris(mm.mesh)
				elif g is MeshInstance3D:
					tris += _tris((g as MeshInstance3D).mesh)
			if tris > 0:
				by[key] = int(by.get(key, 0)) + tris
		var keys := by.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(by[a]) > int(by[b]))
		for k: String in keys:
			print("UCHBURCHAK %-14s %8.2f mln" % [k, int(by[k]) / 1e6])
	if opt.has("suratlar"):
		_shots()
	elif opt.has("olchov"):
		_bench()
	elif opt.has("sinov"):
		_sinov()
	else:
		hud.intro(not game.owned.has("arra"))


## Sifat: 0 past, 1 o'rta, 2 yuqori. G tugmasi bilan almashtiriladi.
func set_quality(q: int) -> void:
	_quality = q
	var vp := get_viewport()
	var px := float(DisplayServer.window_get_size().x * DisplayServer.window_get_size().y)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_4X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q < 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = [0.6, (0.72 if px > 2.6e6 else 1.0), 1.0][q]
	sky.light_mode = q == 0 or opt.has("yengil")
	sky.env.ssao_enabled = q > 0
	sky.sun.directional_shadow_max_distance = [55.0, 80.0, 110.0][q]
	sky.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	world.grass_radius = [26.0, 38.0, 44.0][q]
	world.grass_mat.set_shader_parameter("fade_from", world.grass_radius - 12.0)
	world.grass_mat.set_shader_parameter("fade_to", world.grass_radius - 2.0)


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not (ev as InputEventKey).pressed or (ev as InputEventKey).echo:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not player.frozen:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			hud.pause(false)
		return
	match (ev as InputEventKey).physical_keycode:
		KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				hud.pause(true)
			else:
				game.save()
				get_tree().quit()
		KEY_T:
			_fast = not _fast
			hud.toast("Vaqt tezlashdi (T - odatdagi tezlik)" if _fast else "Vaqt odatdagi tezlikda", 3.0)
		KEY_G:
			set_quality((_quality + 1) % 3)
			hud.toast("Grafika sifati: " + ["past", "o'rta", "yuqori"][_quality], 3.0)
		KEY_H:
			hud.toggle_help()
		KEY_V:
			if player.sitting:
				hud.toast("Avval o'rindiqdan turing", 2.5)
			else:
				player.set_view(not player.third)
				hud.toast("Kamera: tepadan  (V - ko'zdan)" if player.third else "Kamera: ko'zdan  (V - tepadan)", 3.0)
		KEY_F11:
			var w := get_window()
			w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and game != null and not player.frozen:
		game.save()


func _process(dt: float) -> void:
	if player.frozen:
		return
	if _fast:
		sky.hour = fposmod(sky.hour + dt * 0.5, 24.0)
	world.set_night(sky.night)
	world.update_grass(player.global_position, world.grass_radius)
	world.grass_step(2)
	hud.set_clock(sky.clock())
	var pn := world.place_name(player.global_position.x, player.global_position.z)
	if pn != _place:
		_place = pn
		if pn != "":
			hud.title(pn)
	game.tick(dt)
	if opt.has("izla") and Engine.get_process_frames() % 20 == 0:
		print("IZ ", Engine.get_process_frames(), " ", player.global_position.snapped(Vector3(0.01, 0.01, 0.01)), " v=", player.velocity.snapped(Vector3(0.01, 0.01, 0.01)), " gait=", snappedf(player.gait, 0.01), " floor=", player.is_on_floor())


func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var n := 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		if arr[Mesh.ARRAY_INDEX] != null and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		else:
			n += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


func _settle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _aim(pos: Vector3, target: Vector3, ground_rel: bool = true) -> void:
	var gy := world.terrain.height(pos.x, pos.z) if ground_rel else 0.0
	var ty := world.terrain.height(clampf(target.x, -239.0, 239.0), clampf(target.z, -239.0, 239.0)) if ground_rel and absf(target.x) < 239.0 and absf(target.z) < 239.0 else 0.0
	var eye := Vector3(pos.x, gy + pos.y, pos.z)
	var tgt := Vector3(target.x, ty + target.y, target.z)
	var d := (tgt - eye).normalized()
	player.global_position = Vector3(pos.x, eye.y - 1.62, pos.z)
	if not player.third:
		player.cam.position = Vector3(0, 1.62, 0)
	player.look(atan2(-d.x, -d.z), asin(d.y) if not player.third else float(opt.get("egilish", "-0.52")))


func _shots() -> void:
	var out: String = opt.get("out", "user://")
	var shots := SHOTS.duplicate()
	shots.merge(game.views())
	if opt.has("kamera"):
		var c := (opt["kamera"] as String).split_floats(",")
		shots = {"maxsus": [Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]), float(opt.get("soat", "10"))]}
	var only: PackedStringArray = (opt.get("faqat", "") as String).split(",", false)
	await _settle(4)
	for nm: String in shots:
		if not only.is_empty() and not only.has(nm):
			continue
		var s: Array = shots[nm]
		sky.running = false
		sky.hour = float(opt["soat"]) if opt.has("soat") and opt.has("faqat") else float(s[2])
		sky.apply()
		_aim(s[0], s[1], nm != "tepadan")
		world.set_night(sky.night)
		world.update_grass(player.global_position, world.grass_radius)
		while world.grass_pending() > 0:
			world.grass_step(8)
		if opt.has("ish"):
			game.auto_use = true
			for k in int(opt["ish"]) if opt["ish"] != "" else 50:
				game.tick(1.0 / 60.0)
				await get_tree().process_frame
		else:
			game.tick(0.0)
		if opt.has("xarita") and not hud.map_open():
			hud.toggle_map()
		await _settle(14)
		var img := get_viewport().get_texture().get_image()
		img.save_png(out.path_join(nm + ".png"))
		print("SURAT ", nm)
	get_tree().quit()


func _bench() -> void:
	await _settle(4)
	var res: Array = []
	var only: PackedStringArray = (opt.get("faqat", "") as String).split(",", false)
	for nm: String in ["boshi", "hovli", "manzara", "orman", "tun"]:
		if not only.is_empty() and not only.has(nm):
			continue
		var s: Array = SHOTS[nm]
		sky.running = false
		sky.hour = float(s[2])
		sky.apply()
		_aim(s[0], s[1])
		world.set_night(sky.night)
		if not opt.has("x_ot"):
			world.update_grass(player.global_position, world.grass_radius)
		while world.grass_pending() > 0:
			world.grass_step(8)
		await _settle(30)
		var rid := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		var n := 0
		var cpu := 0.0
		var gpu := 0.0
		for i in 400:
			await get_tree().process_frame
			var g := RenderingServer.viewport_get_measured_render_time_gpu(rid)
			if g <= 0.0:
				continue          # oyna chizilmagan kadr
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
			gpu += g
			n += 1
			if n >= 60:
				break
		n = maxi(n, 1)
		var ms := maxf(cpu, gpu) / n
		var sz := get_viewport().get_visible_rect().size
		res.append("%s: GPU %.1f ms, CPU %.1f ms (~%.0f kadr/s), %.1f mln uchburchak, %d namuna, oyna %dx%d" % [nm, gpu / n, cpu / n, 1000.0 / maxf(ms, 0.01), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, n, int(sz.x), int(sz.y)])
	print("OLCHOV ", " | ".join(res))
	print("OLCHOV chizilgan uchburchak: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), ", chizish chaqiruvi: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _goto(p: Vector3, target: Vector3) -> void:
	player.global_position = Vector3(p.x, world.terrain.height(p.x, p.z), p.z)
	var d := (target - (player.global_position + Vector3(0, 1.62, 0))).normalized()
	player.look(atan2(-d.x, -d.z), asin(d.y))


func _run(n: int, cond: Callable) -> bool:
	for i in n:
		game.tick(1.0 / 60.0)
		if cond.call():
			return true
	return false


## Hovlini qatorma-qator yurib chiqadi (asbob yoqilgan holda). along_x: qatorlar x bo'ylab.
func _sweep(along_x: bool, rows: float, step: float, back: float, done: Callable) -> void:
	var t := world.terrain
	var row := 0
	var a := -23.0
	while a <= 19.0:
		var dir := 1.0 if row % 2 == 0 else -1.0
		var b := -19.0 * dir
		while b * dir <= 19.0:
			var x := b if along_x else a
			var z := a if along_x else b
			if z >= -23.5 and z <= 13.0 and t.pave_at(x, z) > 0.2:
				var from := Vector3(x - dir * back, 0, z) if along_x else Vector3(x, 0, z - dir * back)
				_goto(from, Vector3(x, t.height(x, z), z))
				game.tick(1.0 / 60.0)
			b += dir * step
		a += rows
		row += 1
		if done.call():
			return


## Barcha vazifalarni o'yin mexanikasi orqali bajarib chiqadi. Qaytaradi: xatolar ro'yxati.
func _sinov_tasks() -> Array:
	var f: Array = []
	var g := game
	var t := world.terrain
	if g.total() > 0.02:
		f.append("boshida tiklanish %.2f" % g.total())
	if g.bramble_pos.size() != Game.N_BRAMBLE or g.weed_pos.size() != Game.N_WEED:
		f.append("buta/o't soni: %d/%d" % [g.bramble_pos.size(), g.weed_pos.size()])
	# asboblar
	_goto(g.ws_pos + Vector3(3.5, 0, 0.5), g.ws_pos + Vector3(0, 1, 0))
	g.tick(0.016)
	g.press_e()
	if not (g.owned.has("arra") and g.owned.has("machete") and g.owned.has("puflagich")):
		f.append("asboblar olinmadi")
	# qarag'ay
	g.select("arra")
	g.auto_use = true
	for i in Game.N_CUT:
		var m: Vector3 = g.mark_pos[i]
		_goto(m + Vector3(-0.5, 0, 1.9), m)
		if not _run(500, func() -> bool: return float(g.st["cuts"][i]) >= 1.0):
			f.append("arralanmadi: %d" % i)
	g.auto_use = false
	if g._pine != null:
		f.append("qarag'ay olib tashlanmadi")
	# g'o'lalar
	for i in Game.N_LOG:
		var lp: Vector3 = g.log_pos[i]
		_goto(lp + Vector3(0.9, 0, 0.9), lp + Vector3(0, 0.2, 0))
		g.tick(0.016)
		g.press_e()
		if g.carrying != i:
			f.append("g'o'la ko'tarilmadi: %d" % i)
			continue
		_goto(g.pile_pos + Vector3(1.6, 0, 1.0), g.pile_pos)
		g.tick(0.016)
		g.press_e()
	if g._logs_piled() != Game.N_LOG:
		f.append("taxlangan g'o'la: %d" % g._logs_piled())
	# so'qmoq xazoni: har nuqtada ikki yonga puflash
	g.select("puflagich")
	g.auto_use = true
	var pts: PackedVector2Array = t.trails[0]["pts"]
	for pass_i in 2:
		for i in range(1, pts.size() - 1):
			if pts[i].y < 12.0 or bool(g.st["leaf1"]):
				break
			var tan := (pts[i + 1] - pts[i - 1]).normalized()
			var seg := pts[i + 1] - pts[i]
			var steps := maxi(int(seg.length() / 0.6), 1)
			for k in steps:
				var c := pts[i] + seg * (float(k) / steps)
				for sgn: float in [1.0, -1.0]:
					var q := c + Vector2(-tan.y, tan.x) * sgn * 1.4 + tan * 0.6
					_goto(Vector3(c.x, 0, c.y), Vector3(q.x, t.height(q.x, q.y), q.y))
					_run(7, func() -> bool: return bool(g.st["leaf1"]))
	if not bool(g.st["leaf1"]):
		f.append("so'qmoq xazoni %.0f%%" % (world.dirt.clean_leaf(1) * 100.0))
	# chakalak
	g.select("machete")
	for i in Game.N_THICKET:
		var bp: Vector3 = g.thicket_pos[i]
		_goto(bp + Vector3(0.3, 0, 2.1), bp + Vector3(0, 0.7, 0))
		if not _run(300, func() -> bool: return int(g.st["thicket"][i]) == 0):
			f.append("chakalak chopilmadi: %d" % i)
	if g._thicket_body != null:
		f.append("darvoza to'sig'i olinmadi")
	# nasos va darvoza
	g.auto_use = false
	_goto(g.karcher_pos + Vector3(1.6, 0, 1.2), g.karcher_pos + Vector3(0, 0.5, 0))
	g.tick(0.016)
	g.press_e()
	if not g.owned.has("purkagich"):
		f.append("nasos olinmadi")
	g.select("purkagich")
	g.auto_use = true
	_goto(Vector3(0.6, 0, 50.5), g.gate_c)
	if not _run(1200, func() -> bool: return float(g.st["gate"]) >= 1.0):
		f.append("darvoza yuvilmadi")
	if not bool(g.st["z1"]):
		f.append("1-hudud yakunlanmadi")
	# hovli: butalar, o'tlar
	g.select("machete")
	for i in g.bramble_pos.size():
		var bp: Vector3 = g.bramble_pos[i]
		_goto(bp + Vector3(1.4, 0, 1.4), bp + Vector3(0, 0.5, 0))
		if not _run(300, func() -> bool: return int(g.st["bramble"][i]) == 0):
			f.append("buta chopilmadi: %d" % i)
	g.select("qol")
	for i in g.weed_pos.size():
		var wp: Vector3 = g.weed_pos[i]
		_goto(wp + Vector3(0.9, 0, 0.9), wp + Vector3(0, 0.15, 0))
		if not _run(80, func() -> bool: return int(g.st["weed"][i]) == 0):
			f.append("o't yulinmadi: %d" % i)
	# favvora: xazon, yuvish
	_goto(g.fountain_c + Vector3(2.7, 0, 0.4), g.fountain_c)
	if not _run(900, func() -> bool: return float(g.st["scoop"]) >= 1.0):
		f.append("favvora xazoni olinmadi")
	g.select("purkagich")
	if not _run(900, func() -> bool: return float(g.st["fwash"]) >= 1.0):
		f.append("favvora yuvilmadi")
	# hovli xazoni: qatorma-qator puflash
	g.select("puflagich")
	for along: bool in [true, false, true]:
		if not bool(g.st["leaf2"]):
			_sweep(along, 1.3, 0.07, 2.6, func() -> bool: return bool(g.st["leaf2"]))
	if not bool(g.st["leaf2"]):
		f.append("hovli xazoni %.0f%%" % (world.dirt.clean_leaf(2) * 100.0))
	# mox: qatorma-qator yuvish
	g.select("purkagich")
	for along: bool in [true, false]:
		if not bool(g.st["moss"]):
			_sweep(along, 1.0, 0.05, 2.2, func() -> bool: return bool(g.st["moss"]))
	if not bool(g.st["moss"]):
		f.append("mox %.0f%%" % (world.dirt.clean_moss() * 100.0))
	# kran
	g.auto_use = false
	_goto(g.valve_pos + Vector3(1.2, 0, 1.4), g.valve_pos + Vector3(0, 0.5, 0))
	g.tick(0.016)
	g.press_e()
	if not bool(g.st["valve"]):
		f.append("kran ochilmadi")
	if not bool(g.st["z2"]) or g.total() < 0.999:
		f.append("2-hudud yakunlanmadi (tiklanish %.3f)" % g.total())
	# saqlash va qayta yuklash
	var before := JSON.stringify(g.st)
	player.set_view(true)
	g.save("user://sinov")
	player.set_view(false)
	g.st = Game.fresh()
	g.owned = {"qol": true}
	if not g._load("user://sinov"):
		f.append("saqlov o'qilmadi")
	if JSON.stringify(g.st) != before:
		f.append("saqlov mos emas")
	if g.owned.size() != Game.TOOLS.size():
		f.append("saqlovda asboblar: %d" % g.owned.size())
	# tepadan kamera: saqlovdan tiklanadi, gavda ko'rinadi, nishon gavda oldida
	if not player.third or not player.body.visible:
		f.append("tepadan kamera saqlovdan tiklanmadi")
	player.look(player.yaw, -0.55)
	var fw := -player.global_transform.basis.z
	var front := player.global_position + fw * 2.0
	var behind := player.global_position - fw * 2.0
	if player.cam.global_position.distance_to(player.global_position) < 1.5:
		f.append("tepadan kamera gavdadan uzoqlashmadi")
	if not g._aimed(front, 3.5, 30.0) or g._aimed(behind, 3.5, 30.0):
		f.append("tepadan kamerada nishon noto'g'ri")
	var gh := g.ground_hit(8.0)
	if gh == Vector3.INF or (gh - player.global_position).dot(fw) < 0.5:
		f.append("tepadan kamerada yer nuqtasi topilmadi")
	player.set_view(false)
	if player.body.visible or player.cam.position.distance_to(Vector3(0, 1.62, 0)) > 0.1:
		f.append("ko'zdan kameraga qaytmadi")
	print("SINOV vazifalar: tiklanish %.0f%%, xazon %.0f/%.0f%%, mox %.0f%%" % [g.total() * 100.0, world.dirt.clean_leaf(1) * 100.0, world.dirt.clean_leaf(2) * 100.0, world.dirt.clean_moss() * 100.0])
	return f


func _sinov() -> void:
	var fails: Array = []
	var t := world.terrain
	# 1. so'qmoqlar yurishga yaroqli (qiyalik < 30 daraja)
	var worst := 0.0
	var worst_at := Vector2.ZERO
	for tr: Dictionary in t.trails:
		var pts: PackedVector2Array = tr["pts"]
		for i in pts.size() - 1:
			var near_water := false
			for c: Vector3 in world.crossings:
				if Vector2(c.x, c.z).distance_to(pts[i]) < 6.0:
					near_water = true
			if near_water:
				continue
			var dh := absf(t.height(pts[i + 1].x, pts[i + 1].y) - t.height(pts[i].x, pts[i].y))
			var ang := rad_to_deg(atan(dh / maxf(pts[i].distance_to(pts[i + 1]), 0.01)))
			if ang > worst:
				worst = ang
				worst_at = pts[i]
	if worst > 24.0:
		fails.append("so'qmoq qiyaligi %.0f daraja" % worst)
	print("SINOV so'qmoqning eng tik joyi: %.1f daraja (%.0f, %.0f)" % [worst, worst_at.x, worst_at.y])
	if opt.has("batafsil"):
		for ti in t.trails.size():
			var pts: PackedVector2Array = t.trails[ti]["pts"]
			var hs: PackedFloat32Array = t.trails[ti]["hs"]
			var s := ""
			for i in range(maxi(pts.size() - 8, 0), pts.size()):
				s += "(%.1f,%.1f) hs=%.2f h=%.2f | " % [pts[i].x, pts[i].y, hs[i], t.height(pts[i].x, pts[i].y)]
			print("SINOV iz", ti, " ", s)
	# 2. irmoq doim pastga oqadi
	for i in t.stream_hs.size() - 1:
		if t.stream_hs[i + 1] > t.stream_hs[i]:
			fails.append("irmoq tepaga oqyapti (%d)" % i)
			break
	# 3. o'rindiqlar va joy nomlari
	if world.seats.size() < 8:
		fails.append("o'rindiq kam: %d" % world.seats.size())
	for p: Vector2 in [World.P_START, World.P_GATE, World.P_YARD, World.P_MANOR, World.P_GARDEN, World.P_VIEW]:
		if world.place_name(p.x, p.y) == "":
			fails.append("joy nomi yo'q: %s" % p)
	if world.crossings.size() != 2:
		fails.append("ko'prik/kechuv soni: %d" % world.crossings.size())
	# 4. vazifalar: har bir ish haqiqiy mexanika orqali bajariladi
	fails.append_array(_sinov_tasks())
	# 5. o'yinchi so'qmoq bo'ylab yura oladi (fizika bilan); qarag'ay va chakalak olib tashlangan
	player.frozen = true
	await _settle(2)
	var stuck := 0
	for ti in t.trails.size():
		var pts: PackedVector2Array = t.trails[ti]["pts"]
		player.global_position = Vector3(pts[0].x, t.height(pts[0].x, pts[0].y) + 0.3, pts[0].y)
		for i in range(1, pts.size()):
			for _k in 120:
				var to := Vector2(pts[i].x - player.global_position.x, pts[i].y - player.global_position.z)
				if to.length() < 0.6:
					break
				var v := to.normalized() * 4.0
				player.velocity = Vector3(v.x, player.velocity.y - 16.0 / 60.0 if not player.is_on_floor() else -1.0, v.y)
				player.move_and_slide()
				await get_tree().physics_frame
			var left := Vector2(pts[i].x - player.global_position.x, pts[i].y - player.global_position.z).length()
			if left > 1.5:
				stuck += 1
				print("SINOV tiqildi: so'qmoq %d, nuqta %d (%.1f, %.1f), qoldi %.1f m" % [ti, i, pts[i].x, pts[i].y, left])
				player.global_position = Vector3(pts[i].x, t.height(pts[i].x, pts[i].y) + 0.3, pts[i].y)
	if stuck > 0:
		fails.append("so'qmoqda tiqilish: %d joy" % stuck)
	# 5. o'tirish va turish
	player.sit(0)
	if not player.sitting:
		fails.append("o'tirmadi")
	player.stand()
	if player.sitting:
		fails.append("turmadi")
	print("SINOV ", "O'TDI" if fails.is_empty() else "XATO: " + "; ".join(fails))
	get_tree().quit()
