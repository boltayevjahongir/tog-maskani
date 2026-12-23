extends Node3D
## GLB ko'ruvchi: modelni 4 tomondan suratga oladi va o'lchamlarini chiqaradi.
## godot --path . res://tools/view.tscn -- --glb=/abs/a.glb --out=/abs/a.png

var opt: Dictionary = {}
var cam: Camera3D
var pivot: Node3D
var radius: float = 1.0
var centre: Vector3 = Vector3.ZERO
var has_meta: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.38, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_file(opt.get("glb", ""), st)
	if err != OK:
		print("VIEW XATO: o'qilmadi ", opt.get("glb", ""), " err=", err)
		get_tree().quit(1)
		return
	pivot = doc.generate_scene(st)
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(pivot)
	var nm: String = opt.get("glb", "").get_file().get_basename()
	var mp := "res://models/meta.json"
	if not opt.has("xom") and FileAccess.file_exists(mp):
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mp))
		if meta.has(nm):
			var r: Array = meta[nm]["r"]
			var o: Array = meta[nm]["o"]
			var bs := Basis(Vector3(r[0], r[3], r[6]), Vector3(r[1], r[4], r[7]), Vector3(r[2], r[5], r[8])) * float(meta[nm]["s"])
			pivot.transform = Transform3D(bs, Vector3(o[0], o[1], o[2]))
			has_meta = true
	var box := AABB()
	var first := true
	var tris: int = 0
	var verts: int = 0
	var mats: Array = []
	for mi in pivot.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var idx = arr[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			var mat := m.surface_get_material(s)
			if mat is BaseMaterial3D:
				var t: Texture2D = mat.albedo_texture
				mats.append("albedo %s, normal %s, rough %s, ao %s" % [str(t.get_size()) if t else "yo'q", "bor" if mat.normal_enabled else "yo'q",
					"bor" if mat.roughness_texture else "yo'q", "bor" if mat.ao_enabled else "yo'q"])
		var b: AABB = mi.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if has_meta:
		var sz: Array = (JSON.parse_string(FileAccess.get_file_as_string(mp)) as Dictionary)[nm]["size"]
		box = AABB(Vector3(-sz[0] * 0.5, 0, -sz[2] * 0.5), Vector3(sz[0], sz[1], sz[2]))
	centre = box.get_center()
	radius = box.size.length() * 0.5
	print("VIEW %s: uchburchak %d, uchlar %d, o'lcham %.2f x %.2f x %.2f, material: %s" % [opt.get("glb", "").get_file(), tris, verts, box.size.x, box.size.y, box.size.z, "; ".join(mats)])
	var floor_m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(radius * 12, radius * 12)
	floor_m.mesh = pl
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.44, 0.47)
	fm.roughness = 0.95
	floor_m.material_override = fm
	floor_m.position = Vector3(centre.x, box.position.y - 0.001, centre.z)
	add_child(floor_m)
	if has_meta:   # old tomon belgisi: +Z da qizil kubik
		var mk := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * radius * 0.08
		mk.mesh = bm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(1, 0.1, 0.1)
		mk.material_override = rm
		mk.position = Vector3(centre.x, box.position.y + radius * 0.04, box.end.z + radius * 0.15)
		add_child(mk)
	if opt.has("out"):
		_shots()


func _aim(yaw: float, pitch: float) -> void:
	var d := radius / tan(deg_to_rad(cam.fov * 0.5)) * 0.92
	var dir := Vector3(sin(deg_to_rad(yaw)) * cos(deg_to_rad(pitch)), sin(deg_to_rad(pitch)), cos(deg_to_rad(yaw)) * cos(deg_to_rad(pitch)))
	cam.position = centre + dir * d
	cam.look_at(centre)


func _shots() -> void:
	var views := [[35, 18], [0, 2], [90, 2], [215, 18], [0, 89], [180, 2]]
	if not has_meta:
		views = [[35, 18], [125, 18], [215, 18], [305, 18], [0, 60], [180, 5]]
	var vs: Vector2i = get_viewport().size
	var w: int = vs.x / 2
	var h: int = vs.y / 2
	var sheet := Image.create(w * 3, h * 2, false, Image.FORMAT_RGB8)
	for i in views.size():
		_aim(views[i][0], views[i][1])
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png(opt["out"])
	get_tree().quit(0)
