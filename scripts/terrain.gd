class_name Terrain
extends RefCounted
## Tog' yonbag'ri: balandlik to'ri (1 m), terrasalar, so'qmoqlar, irmoq o'zani, to'r va to'qnashuv.
## Koordinatalar: x - sharq, z - janub (vodiy tomon), shimol (-z) balandroq.

const HALF: float = 240.0
const N: int = 481

var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var n3 := FastNoiseLite.new()
var n4 := FastNoiseLite.new()
var h := PackedFloat32Array()
var m_path := PackedFloat32Array()      # so'qmoq (0..1)
var m_pave := PackedFloat32Array()      # tosh yotqizilgan maydon
var m_wet := PackedFloat32Array()       # irmoq o'zani
var m_leaf := PackedFloat32Array()      # xazon
var m_forest := PackedFloat32Array()    # o'rmon (0 ochiq .. 1 qalin)
var terraces: Array = []                # {c: Vector2, r: float, h: float, b: float, pave: float}
var trails: Array = []                  # {pts: PackedVector2Array, hs: PackedFloat32Array, w: float}
var stream_pts := PackedVector2Array()
var stream_hs := PackedFloat32Array()


func _init() -> void:
	n1.seed = 11
	n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n1.frequency = 0.0075
	n1.fractal_octaves = 4
	n2.seed = 5
	n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n2.frequency = 0.06
	n2.fractal_octaves = 3
	n3.seed = 23
	n3.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n3.frequency = 0.018
	n3.fractal_octaves = 2
	n4.seed = 41
	n4.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n4.frequency = 0.011
	n4.fractal_octaves = 2


## Tabiiy relyef (terrasa va so'qmoqsiz).
func base(x: float, z: float) -> float:
	var v := 34.0 - z * 0.2
	v -= smoothstep(60.0, 190.0, x) * 52.0          # sharqda vodiy
	v -= smoothstep(150.0, 235.0, z) * 40.0         # janubda pastlik
	v += smoothstep(-70.0, -220.0, z) * 70.0        # shimolda tik tog'
	v += smoothstep(-90.0, -230.0, x) * 55.0        # g'arbda tizma
	v += n1.get_noise_2d(x, z) * 9.0
	v += n2.get_noise_2d(x, z) * 0.4
	return v


func add_terrace(c: Vector2, r: float, blend: float, lift: float = 0.0, pave: float = 0.0) -> Dictionary:
	var t := {"c": c, "r": r, "b": blend, "h": base(c.x, c.y) + lift, "pave": pave}
	terraces.append(t)
	return t


func _with_terraces(x: float, z: float) -> float:
	var v := base(x, z)
	var p := Vector2(x, z)
	for t: Dictionary in terraces:
		var d := p.distance_to(t["c"])
		var r: float = t["r"]
		var b: float = t["b"]
		if d < r + b:
			v = lerpf(v, t["h"], 1.0 - smoothstep(r, r + b, d))
	return v


static func smooth(pts: Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, n - 1)]
		var k := maxi(int(p1.distance_to(p2) / (step * 0.25)), 1)
		for j in k:
			var t := float(j) / k
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[n - 1])
	# yoy uzunligi bo'yicha bir tekis qayta namuna olish
	var res := PackedVector2Array()
	res.append(out[0])
	var need := step
	for i in range(1, out.size()):
		var a := out[i - 1]
		var b := out[i]
		var seg := a.distance_to(b)
		var pos := 0.0
		while seg - pos >= need:
			pos += need
			res.append(a.lerp(b, pos / seg))
			need = step
		need -= seg - pos
	if res[res.size() - 1].distance_to(out[out.size() - 1]) > step * 0.4:
		res.append(out[out.size() - 1])
	else:
		res[res.size() - 1] = out[out.size() - 1]
	return res


func add_trail(pts: Array, width: float) -> void:
	trails.append({"pts": smooth(pts, 2.5), "w": width})


func set_stream(pts: Array) -> void:
	stream_pts = smooth(pts, 2.5)


func idx(i: int, j: int) -> int:
	return j * N + i


## Tayyor to'rdan balandlik (bilinear).
func height(x: float, z: float) -> float:
	var fx := clampf(x + HALF, 0.0, float(N - 1) - 0.001)
	var fz := clampf(z + HALF, 0.0, float(N - 1) - 0.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := lerpf(h[idx(i, j)], h[idx(i + 1, j)], tx)
	var b := lerpf(h[idx(i, j + 1)], h[idx(i + 1, j + 1)], tx)
	return lerpf(a, b, tz)


func _sample(arr: PackedFloat32Array, x: float, z: float) -> float:
	var i := clampi(int(round(x + HALF)), 0, N - 1)
	var j := clampi(int(round(z + HALF)), 0, N - 1)
	return arr[idx(i, j)]


func path_at(x: float, z: float) -> float:
	return _sample(m_path, x, z)


func pave_at(x: float, z: float) -> float:
	return _sample(m_pave, x, z)


func wet_at(x: float, z: float) -> float:
	return _sample(m_wet, x, z)


func forest_at(x: float, z: float) -> float:
	return _sample(m_forest, x, z)


func leaf_at(x: float, z: float) -> float:
	return _sample(m_leaf, x, z)


func slope_at(x: float, z: float) -> float:
	var dx := height(x + 1.0, z) - height(x - 1.0, z)
	var dz := height(x, z + 1.0) - height(x, z - 1.0)
	return Vector2(dx, dz).length() * 0.5


func normal_at(x: float, z: float) -> Vector3:
	var dx := height(x + 1.0, z) - height(x - 1.0, z)
	var dz := height(x, z + 1.0) - height(x, z - 1.0)
	return Vector3(-dx, 2.0, -dz).normalized()


## Chiziq bo'ylab to'rni tekislash: kbest/tgt massivlariga eng kuchli ta'sirni yozadi.
func _stamp(pts: PackedVector2Array, hs: PackedFloat32Array, half_w: float, blend: float, kbest: PackedFloat32Array, tgt: PackedFloat32Array) -> void:
	var reach := half_w + blend
	for s in pts.size() - 1:
		var a := pts[s]
		var b := pts[s + 1]
		var ab := b - a
		var l2 := maxf(ab.length_squared(), 0.0001)
		var i0 := clampi(int(floor(minf(a.x, b.x) - reach + HALF)), 0, N - 1)
		var i1 := clampi(int(ceil(maxf(a.x, b.x) + reach + HALF)), 0, N - 1)
		var j0 := clampi(int(floor(minf(a.y, b.y) - reach + HALF)), 0, N - 1)
		var j1 := clampi(int(ceil(maxf(a.y, b.y) + reach + HALF)), 0, N - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var p := Vector2(i - HALF, j - HALF)
				var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
				var d := p.distance_to(a + ab * t)
				if d >= reach:
					continue
				var k := 1.0 - smoothstep(half_w, reach, d)
				var q := idx(i, j)
				if k > kbest[q]:
					kbest[q] = k
					tgt[q] = lerpf(hs[s], hs[s + 1], t)


func build() -> void:
	var total := N * N
	h.resize(total)
	m_path.resize(total)
	m_pave.resize(total)
	m_wet.resize(total)
	m_leaf.resize(total)
	m_forest.resize(total)
	m_path.fill(0.0)
	m_wet.fill(0.0)
	for j in N:
		var z := j - HALF
		for i in N:
			var x := i - HALF
			var q := idx(i, j)
			h[q] = _with_terraces(x, z)
			var pv := 0.0
			var p := Vector2(x, z)
			for t: Dictionary in terraces:
				if float(t["pave"]) > 0.0:
					pv = maxf(pv, 1.0 - smoothstep(float(t["pave"]) - 1.0, float(t["pave"]) + 0.6, p.distance_to(t["c"])))
			m_pave[q] = pv
			var fr := smoothstep(-0.2, 0.15, n4.get_noise_2d(x, z))
			fr = maxf(fr, smoothstep(105.0, 150.0, p.length()))          # chetlar - qalin o'rmon
			for t: Dictionary in terraces:
				fr *= smoothstep(float(t["r"]) + 1.0, float(t["r"]) + 9.0, p.distance_to(t["c"]))
			m_forest[q] = fr
			m_leaf[q] = clampf(n3.get_noise_2d(x, z) * 1.3 + 0.3 + fr * 0.35, 0.0, 1.0)
	# so'qmoqlar
	var kbest := PackedFloat32Array()
	var tgt := PackedFloat32Array()
	kbest.resize(total)
	tgt.resize(total)
	kbest.fill(0.0)
	for tr: Dictionary in trails:
		var pts: PackedVector2Array = tr["pts"]
		var hs := PackedFloat32Array()
		for p in pts:
			hs.append(height(p.x, p.y))
		# balandlikni yo'l bo'ylab silliqlash
		for _it in 260:
			for k in range(1, hs.size() - 1):
				hs[k] = (hs[k - 1] + hs[k] * 2.0 + hs[k + 1]) * 0.25
		tr["hs"] = hs
		_stamp(pts, hs, float(tr["w"]) * 0.5, 2.6, kbest, tgt)
	for q in total:
		if kbest[q] > 0.0:
			h[q] = lerpf(h[q], tgt[q], kbest[q])
			m_path[q] = kbest[q]
			m_forest[q] *= 1.0 - kbest[q]
	# irmoq o'zani
	if stream_pts.size() > 1:
		stream_hs.clear()
		var prev := 1e9
		for k in stream_pts.size():
			var p := stream_pts[k]
			var v := minf(height(p.x, p.y) - 0.15, prev - 0.03)
			stream_hs.append(v)
			prev = v
		kbest.fill(0.0)
		_stamp(stream_pts, stream_hs, 0.8, 2.4, kbest, tgt)
		for q in total:
			if kbest[q] > 0.0:
				h[q] = lerpf(h[q], tgt[q] - 0.5, kbest[q])
				m_wet[q] = kbest[q]
				m_forest[q] *= 1.0 - kbest[q]
				m_path[q] *= 1.0 - kbest[q]


func mesh() -> ArrayMesh:
	var total := N * N
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	uvs.resize(total)
	verts.resize(total)
	norms.resize(total)
	cols.resize(total)
	for j in N:
		for i in N:
			var q := idx(i, j)
			verts[q] = Vector3(i - HALF, h[q], j - HALF)
			var hl := h[idx(maxi(i - 1, 0), j)]
			var hr := h[idx(mini(i + 1, N - 1), j)]
			var hu := h[idx(i, maxi(j - 1, 0))]
			var hd := h[idx(i, mini(j + 1, N - 1))]
			norms[q] = Vector3(hl - hr, 2.0, hu - hd).normalized()
			cols[q] = Color(m_path[q], m_pave[q], m_wet[q], m_leaf[q])
			uvs[q] = Vector2(m_forest[q], 0.0)
	var inds := PackedInt32Array()
	inds.resize((N - 1) * (N - 1) * 6)
	var w := 0
	for j in N - 1:
		for i in N - 1:
			var a := idx(i, j)
			var b := a + 1
			var c := a + N
			var d := c + 1
			inds[w] = a
			inds[w + 1] = b
			inds[w + 2] = c
			inds[w + 3] = b
			inds[w + 4] = d
			inds[w + 5] = c
			w += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = inds
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func shape() -> HeightMapShape3D:
	var s := HeightMapShape3D.new()
	s.map_width = N
	s.map_depth = N
	s.map_data = h
	return s


## Ikki siniq chiziq kesishgan birinchi nuqta: [nuqta, a chizig'ining yo'nalishi] yoki [].
static func crossing(a: PackedVector2Array, b: PackedVector2Array) -> Array:
	for i in a.size() - 1:
		for j in b.size() - 1:
			var r: Variant = Geometry2D.segment_intersects_segment(a[i], a[i + 1], b[j], b[j + 1])
			if r != null:
				return [r, (a[i + 1] - a[i]).normalized(), (b[j + 1] - b[j]).normalized(), j]
	return []
