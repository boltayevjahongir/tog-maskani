extends SceneTree
## Qotgan odam modeliga skelet o'rnatadi (16 suyak, vaznlar suyak kapsulasigacha masofa bo'yicha) va
## res://models/<nom>_rig.scn ga saqlaydi. Gavda fazosi: metr, tovon y=0, old tomon -Z, o'ng qo'l +X.
##   godot --headless --path . --script tools/rig_qil.gd -- ishchi_mv
## Suyak joylari shu modelga o'lchab qo'yilgan (A-holat, qo'llar yonga-pastga).

const S := [-1.0, 1.0]            # 0 - chap, 1 - o'ng
# [nom, ota, bo'g'im, kesma boshi, kesma oxiri, radius, guruh]   guruh: 0 tana, 1 bosh, 2 qo'l, 3 oyoq
var bones: Array = []


func _side(nm: String, parent: String, j: Vector3, a: Vector3, b: Vector3, r: float, grp: int) -> void:
	for i in 2:
		var m := Vector3(S[i], 1, 1)
		var sfx: String = ["_L", "_R"][i]
		bones.append([nm + sfx, parent + (sfx if parent in ["yelka", "bilak", "son", "boldir"] else ""), j * m, a * m, b * m, r, grp, S[i]])


func _init() -> void:
	bones.append(["tos", "", Vector3(0, 0.58, 0), Vector3(0, 0.56, 0), Vector3(0, 0.76, 0), 0.2, 0, 0.0])
	bones.append(["bel", "tos", Vector3(0, 0.8, 0), Vector3(0, 0.82, -0.03), Vector3(0, 1.03, -0.04), 0.21, 0, 0.0])
	bones.append(["kokrak", "bel", Vector3(0, 1.05, -0.03), Vector3(0, 1.08, -0.04), Vector3(0, 1.28, -0.02), 0.18, 0, 0.0])
	bones.append(["bosh", "kokrak", Vector3(0, 1.38, 0), Vector3(0, 1.45, 0), Vector3(0, 1.62, 0), 0.13, 1, 0.0])
	_side("yelka", "kokrak", Vector3(0.28, 1.27, 0.03), Vector3(0.29, 1.26, 0.04), Vector3(0.41, 1.0, 0.05), 0.07, 2)
	_side("bilak", "yelka", Vector3(0.41, 1.0, 0.05), Vector3(0.41, 1.0, 0.05), Vector3(0.455, 0.74, -0.03), 0.065, 2)
	_side("kaft", "bilak", Vector3(0.455, 0.74, -0.03), Vector3(0.455, 0.74, -0.03), Vector3(0.465, 0.6, -0.01), 0.055, 2)
	_side("son", "tos", Vector3(0.165, 0.56, 0), Vector3(0.165, 0.56, 0), Vector3(0.165, 0.31, -0.02), 0.11, 3)
	_side("boldir", "son", Vector3(0.165, 0.31, -0.02), Vector3(0.165, 0.31, -0.02), Vector3(0.18, 0.1, 0), 0.1, 3)
	_side("oyoq", "boldir", Vector3(0.18, 0.1, 0), Vector3(0.18, 0.06, 0.02), Vector3(0.2, 0.05, -0.15), 0.07, 3)
	var nm: String = OS.get_cmdline_user_args()[0]
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://models/meta.json"))[nm]
	var r: Array = meta["r"]
	var o: Array = meta["o"]
	var root_tf := Transform3D(Basis(Vector3(r[0], r[3], r[6]), Vector3(r[1], r[4], r[7]), Vector3(r[2], r[5], r[8])) * float(meta["s"]), Vector3(o[0], o[1], o[2]))
	var sc: Node3D = (load("res://models/%s.glb" % nm) as PackedScene).instantiate()
	var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	var tf := root_tf * sc.transform
	var chain: Array = []
	var n: Node = mi
	while n != sc:
		chain.push_front((n as Node3D).transform)
		n = n.get_parent()
	for t: Transform3D in chain:
		tf = tf * t
	tf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * tf          # modelning oldi +Z edi
	var nb := tf.basis.orthonormalized()
	var arr := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	bi.resize(vs.size() * 4)
	bw.resize(vs.size() * 4)
	var used: Array = []
	used.resize(bones.size())
	used.fill(0.0)
	for i in vs.size():
		var p := tf * vs[i]
		vs[i] = p
		ns[i] = (nb * ns[i]).normalized()
		var best: Array = []
		for b in bones.size():
			var w := _weight(p, bones[b])
			if w > 0.0005:
				best.append([w, b])
		best.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		if best.is_empty():
			best.append([1.0, 0])
		var sum := 0.0
		for k in mini(4, best.size()):
			sum += float(best[k][0])
		for k in 4:
			if k < best.size():
				bi[i * 4 + k] = int(best[k][1])
				bw[i * 4 + k] = float(best[k][0]) / sum
				used[int(best[k][1])] += float(best[k][0]) / sum
			else:
				bi[i * 4 + k] = 0
				bw[i * 4 + k] = 0.0
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	if arr[Mesh.ARRAY_TANGENT] != null:
		var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
		for i in vs.size():
			var t := (nb * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])).normalized()
			tg[i * 4] = t.x
			tg[i * 4 + 1] = t.y
			tg[i * 4 + 2] = t.z
		arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_BONES] = bi
	arr[Mesh.ARRAY_WEIGHTS] = bw
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := mi.get_active_material(0)
	am.surface_set_material(0, mat)
	# skelet
	var sk := Skeleton3D.new()
	sk.name = "Skelet"
	var idx: Dictionary = {}
	for b in bones.size():
		var d: Array = bones[b]
		sk.add_bone(d[0])
		idx[d[0]] = b
		var par: int = idx.get(d[1], -1)
		sk.set_bone_parent(b, par)
		var rest := (d[2] as Vector3) - ((bones[par][2] as Vector3) if par >= 0 else Vector3.ZERO)
		sk.set_bone_rest(b, Transform3D(Basis.IDENTITY, rest))
		sk.set_bone_pose_position(b, rest)
	var body := MeshInstance3D.new()
	body.name = "Gavda"
	body.mesh = am
	body.skin = sk.create_skin_from_rest_transforms()
	var root := Node3D.new()
	root.name = nm + "_rig"
	root.add_child(sk)
	sk.add_child(body)
	body.skeleton = NodePath("..")
	sk.owner = root
	body.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "res://models/%s_rig.scn" % nm
	print("saqlash: ", ResourceSaver.save(ps, path), "  ", path, "  uchlar: ", vs.size())
	for b in bones.size():
		print("  %-10s %6d uch (vazn yig'indisi)" % [bones[b][0], int(used[b])])
	quit()


func _weight(p: Vector3, d: Array) -> float:
	var grp: int = d[6]
	var s: float = d[7]
	var ax := absf(p.x)
	# qo'l chizig'ining shu balandlikdagi x o'rtasi
	var armx := 0.29
	if p.y < 1.26:
		armx = lerpf(0.29, 0.41, clampf((1.26 - p.y) / 0.26, 0.0, 1.0)) if p.y > 1.0 else lerpf(0.41, 0.465, clampf((1.0 - p.y) / 0.4, 0.0, 1.0))
	var arm_only := p.y < 0.93 and ax > 0.315
	match grp:
		0:
			if arm_only:
				return 0.0
		1:
			if p.y < 1.3:
				return 0.0
		2:
			if p.x * s < armx - 0.12 or p.y > 1.42:
				return 0.0
		3:
			if p.y > 0.68 or p.x * s < -0.012 or arm_only:
				return 0.0
	var a: Vector3 = d[3]
	var b: Vector3 = d[4]
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var dist := maxf(p.distance_to(a + ab * t) - float(d[5]), 0.0)
	return exp(-dist / 0.03)
