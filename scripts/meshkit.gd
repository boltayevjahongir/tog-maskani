class_name MeshKit
extends RefCounted
## Protsedura to'rlari: archa, qoya, o't tupi, suv lentasi.


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_normals()
	return st.commit()


## Archa: balandligi 1 birlik (o'lcham instansiyada beriladi). Ranglar uchlarda ochroq.
static func conifer(seed_: int, tiers: int = 10, sides: int = 12) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.2, 0.14, 0.1)
	# tana
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		var b0 := Vector3(cos(a0), 0, sin(a0)) * 0.022
		var b1 := Vector3(cos(a1), 0, sin(a1)) * 0.022
		var t0 := Vector3(cos(a0) * 0.008, 0.62, sin(a0) * 0.008)
		var t1 := Vector3(cos(a1) * 0.008, 0.62, sin(a1) * 0.008)
		for v: Vector3 in [b0, t0, b1, b1, t0, t1]:
			st.set_color(bark)
			st.add_vertex(v + Vector3(0, -0.02, 0))
	# shox qavatlari
	for k in tiers:
		var t := float(k) / float(tiers - 1)
		var y0 := 0.17 + t * 0.7
		var r := lerpf(0.2, 0.035, pow(t, 0.85)) * rng.randf_range(0.88, 1.12)
		var hh := lerpf(0.2, 0.13, t)
		var rot := rng.randf() * TAU
		var apex := Vector3(rng.randf_range(-0.006, 0.006), y0 + hh, rng.randf_range(-0.006, 0.006))
		var ring: Array = []
		for i in sides:
			var a := rot + TAU * i / float(sides)
			var rr := r * (1.0 if i % 2 == 0 else 0.62) * rng.randf_range(0.85, 1.15)
			var droop := (-0.035 if i % 2 == 0 else 0.0) * rng.randf_range(0.6, 1.4)
			ring.append(Vector3(cos(a) * rr, y0 + droop, sin(a) * rr))
		var dark := Color(0.05, 0.1, 0.055)
		for i in sides:
			var p0: Vector3 = ring[i]
			var p1: Vector3 = ring[(i + 1) % sides]
			var c0 := Color(0.16, 0.27, 0.13) if i % 2 == 0 else Color(0.09, 0.16, 0.08)
			var c1 := Color(0.16, 0.27, 0.13) if (i + 1) % 2 == 0 else Color(0.09, 0.16, 0.08)
			st.set_color(c0)
			st.add_vertex(p0)
			st.set_color(dark)
			st.add_vertex(apex)
			st.set_color(c1)
			st.add_vertex(p1)
			# ostki yuz (pastdan qaraganda bo'sh ko'rinmasin)
			st.set_color(c1.darkened(0.5))
			st.add_vertex(p1)
			st.set_color(dark.darkened(0.3))
			st.add_vertex(Vector3(apex.x, y0 + 0.02, apex.z))
			st.set_color(c0.darkened(0.5))
			st.add_vertex(p0)
	return _finish(st)


## Qoya: radiusi ~1, tagi yassi.
static func rock(seed_: int, radial: int = 28, rings: int = 14) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.55
	n.fractal_octaves = 3
	var sm := SphereMesh.new()
	sm.radial_segments = radial
	sm.rings = rings
	sm.radius = 1.0
	sm.height = 2.0
	var arr := sm.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var sq := Vector3(rng.randf_range(0.8, 1.25), rng.randf_range(0.55, 0.85), rng.randf_range(0.8, 1.25))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ids:
		var d := vs[i].normalized()
		var k := 1.0 + n.get_noise_3dv(d * 2.0) * 0.42 + n.get_noise_3dv(d * 5.5 + Vector3(9, 3, 1)) * 0.1
		# yassi yuzlar: ba'zi yo'nalishlarda kesilgan
		var cut := Vector3(0.6, 0.5, -0.4).normalized()
		k = minf(k, 0.86 / maxf(d.dot(cut), 0.3))
		var v := d * k * sq
		if v.y < -0.3:
			v.y = -0.3 - (-0.3 - v.y) * 0.15
		st.add_vertex(Vector3(snappedf(v.x, 0.0005), snappedf(v.y, 0.0005), snappedf(v.z, 0.0005)))
	return _finish(st)


## O't tupi: bir necha tig'. UV.y - balandlik ulushi (shamol va rang uchun).
static func grass_clump(seed_: int, blades: int = 9) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var base := Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
		var yaw := rng.randf() * TAU
		var side := Vector3(cos(yaw), 0, sin(yaw))
		var lean := Vector3(-sin(yaw), 0, cos(yaw)) * rng.randf_range(0.03, 0.2)
		var hgt := rng.randf_range(0.14, 0.4)
		var w := rng.randf_range(0.011, 0.02)
		var segs := 2
		var pts: Array = []
		for s in segs + 1:
			var t := float(s) / segs
			var c := base + Vector3(0, hgt * t, 0) + lean * t * t
			var ww := w * (1.0 - t * 0.85)
			pts.append([c - side * ww, c + side * ww, t])
		for s in segs:
			var a: Array = pts[s]
			var c2: Array = pts[s + 1]
			var quad := [[a[0], a[2], 0.0], [c2[0], c2[2], 0.0], [a[1], a[2], 1.0], [a[1], a[2], 1.0], [c2[0], c2[2], 0.0], [c2[1], c2[2], 1.0]]
			for q: Array in quad:
				st.set_uv(Vector2(q[2], q[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[0])
	return st.commit()


## Chiziq bo'ylab lenta (irmoq suvi). COLOR.r - qiyalik.
static func ribbon(pts: PackedVector2Array, hs: PackedFloat32Array, half_w: float, lift: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var dist := 0.0
	for i in pts.size():
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, pts.size() - 1)]
		var d := (b - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		if i > 0:
			dist += pts[i].distance_to(pts[i - 1])
		var sl := absf(hs[mini(i + 1, hs.size() - 1)] - hs[maxi(i - 1, 0)]) / maxf(a.distance_to(b), 0.01)
		var y := hs[i] + lift
		rows.append([Vector3(pts[i].x - nrm.x * half_w, y, pts[i].y - nrm.y * half_w), Vector3(pts[i].x + nrm.x * half_w, y, pts[i].y + nrm.y * half_w), dist, sl])
	for i in rows.size() - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		var quad := [[r0[0], 0.0, r0], [r1[0], 0.0, r1], [r0[1], 1.0, r0], [r0[1], 1.0, r0], [r1[0], 0.0, r1], [r1[1], 1.0, r1]]
		for q: Array in quad:
			var rr: Array = q[2]
			st.set_uv(Vector2(q[1], float(rr[2]) * 0.3))
			st.set_color(Color(clampf(float(rr[3]) * 1.3, 0.0, 1.0), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
	return st.commit()


## Archa (shox kartalari bilan): 0-sirt - ignabarg (tekstura, shaffof), 1-sirt - tana. Balandligi 1 birlik.
static func conifer_cards(seed_: int, tiers: int, per_tier: int, len_k: float = 1.0, core_r: float = 0.07) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in tiers:
		var t := float(k) / float(tiers - 1)
		var y := 0.13 + 0.8 * t
		var cnt := maxi(int(round(per_tier * (1.0 - t * 0.45))), 3)
		var off := rng.randf() * TAU
		for b in cnt:
			var yaw := off + TAU * b / cnt + rng.randf_range(-0.22, 0.22)
			var dirh := Vector3(cos(yaw), 0, sin(yaw))
			var side := Vector3(-sin(yaw), 0, cos(yaw))
			var ln := lerpf(0.3, 0.06, pow(t, 0.9)) * rng.randf_range(0.85, 1.18) * len_k
			var w := ln * 0.78
			var droop := lerpf(0.9, 0.42, t) * rng.randf_range(0.8, 1.2)
			var s := Vector3(0, y + rng.randf_range(-0.012, 0.012), 0)
			var m := s + (dirh * cos(droop) + Vector3.DOWN * sin(droop)) * ln * 0.5
			var e := m + (dirh * cos(droop * 0.35) + Vector3.DOWN * sin(droop * 0.35)) * ln * 0.5
			var roll := Vector3.UP * rng.randf_range(0.55, 1.0) * w * (1.0 if (b + k) % 2 == 0 else -1.0)
			var shade := lerpf(0.72, 1.0, t) * rng.randf_range(0.82, 1.1)
			var nrm := (dirh * 0.5 + Vector3.UP * 0.86).normalized()
			var rows := [[s, 1.0, 0.0, 0.42], [m, 0.5, 0.5, 0.86], [e, 0.0, 1.0, 1.0]]
			for q in 2:
				var r0: Array = rows[q]
				var r1: Array = rows[q + 1]
				var half := side * w * 0.5 + roll * 0.5
				var pts := [[(r0[0] as Vector3) - half, 0.0, r0], [(r1[0] as Vector3) - half, 0.0, r1], [(r0[0] as Vector3) + half, 1.0, r0],
						[(r0[0] as Vector3) + half, 1.0, r0], [(r1[0] as Vector3) - half, 0.0, r1], [(r1[0] as Vector3) + half, 1.0, r1]]
				for p: Array in pts:
					var rr: Array = p[2]
					var sh := shade * float(rr[3])
					st.set_uv(Vector2(p[1], rr[1]))
					st.set_color(Color(sh, sh, sh, rr[2]))
					st.set_normal(nrm)
					st.add_vertex(p[0])
	# uch: kesishgan tik kartalar
	for b in 3:
		var yaw := PI * b / 3.0
		var side := Vector3(cos(yaw), 0, sin(yaw)) * 0.05
		var lo := Vector3(0, 0.88, 0)
		var hi := Vector3(0, 1.02, 0)
		for p: Array in [[lo - side, 0.0, 1.0], [hi - side, 0.0, 0.0], [lo + side, 1.0, 1.0], [lo + side, 1.0, 1.0], [hi - side, 0.0, 0.0], [hi + side, 1.0, 0.0]]:
			st.set_uv(Vector2(p[1], p[2]))
			st.set_color(Color(1, 1, 1, 1.0 - float(p[2])))
			st.set_normal(Vector3.UP)
			st.add_vertex(p[0])
	var mesh := st.commit()
	# tana
	var tr := SurfaceTool.new()
	tr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var b0 := d0 * 0.02 + Vector3(0, -0.02, 0)
		var b1 := d1 * 0.02 + Vector3(0, -0.02, 0)
		var t0 := d0 * 0.004 + Vector3(0, 0.93, 0)
		var t1 := d1 * 0.004 + Vector3(0, 0.93, 0)
		for p: Array in [[b0, d0], [t0, d0], [b1, d1], [b1, d1], [t0, d0], [t1, d1]]:
			tr.set_normal(p[1])
			tr.set_uv(Vector2(0, 0))
			tr.add_vertex(p[0])
	tr.commit(mesh)
	# ichki qorong'i konus: uzoqdan daraxt siyrak ko'rinmasin
	var co := SurfaceTool.new()
	co.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cs := 7
	for i in cs:
		var a0 := TAU * i / cs
		var a1 := TAU * (i + 1) / cs
		var p0 := Vector3(cos(a0) * core_r, 0.2, sin(a0) * core_r)
		var p1 := Vector3(cos(a1) * core_r, 0.2, sin(a1) * core_r)
		var top := Vector3(0, 0.97, 0)
		for p: Array in [[p0, Vector3(cos(a0), 0.3, sin(a0))], [top, Vector3.UP], [p1, Vector3(cos(a1), 0.3, sin(a1))], [p1, Vector3.DOWN], [Vector3(0, 0.16, 0), Vector3.DOWN], [p0, Vector3.DOWN]]:
			co.set_normal((p[1] as Vector3).normalized())
			co.set_uv(Vector2(0, 0))
			co.add_vertex(p[0])
	co.commit(mesh)
	return mesh
