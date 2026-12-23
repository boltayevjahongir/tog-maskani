class_name Dirt
extends RefCounted
## Tozalanadigan qatlamlar: xazon (so'qmoq va hovlida) va mox (tosh maydonda). 0.25 m katak, 1-2-zona hududi.
## Yer shaderi shu xaritani o'qiydi: R - xazon (0..2 → 0..1), G - mox.

const X0: float = -32.0
const Z0: float = -28.0
const CELL: float = 0.25
const W: int = 256
const H: int = 768
const YARD_Z: float = 12.5       # bundan shimolda (kichik z) - hovli, janubda - so'qmoq

var leaf := PackedFloat32Array()
var moss := PackedFloat32Array()
var zone := PackedByteArray()    # 0 hisobga kirmaydi, 1 so'qmoq, 2 hovli
var img: Image
var tex: ImageTexture
var leaf0: Array = [0.0, 0.0, 0.0]
var leaf_now: Array = [0.0, 0.0, 0.0]
var moss0: float = 0.0
var moss_now: float = 0.0
var _dirty: bool = false
var _rng := RandomNumberGenerator.new()


func setup(t: Terrain) -> void:
	leaf.resize(W * H)
	moss.resize(W * H)
	zone.resize(W * H)
	img = Image.create(W, H, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = 11
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.09
	n.fractal_octaves = 3
	var m := FastNoiseLite.new()
	m.seed = 29
	m.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	m.frequency = 0.16
	m.fractal_octaves = 2
	var main: PackedVector2Array = t.trails[0]["pts"]
	for j in H:
		var z := Z0 + (j + 0.5) * CELL
		for i in W:
			var x := X0 + (i + 0.5) * CELL
			var c := j * W + i
			var zid := 0
			if t.pave_at(x, z) > 0.45:
				zid = 2
			elif z > YARD_Z and t.path_at(x, z) > 0.4 and _near(main, Vector2(x, z), 2.4):
				zid = 1
			zone[c] = zid
			var lf := 0.0
			var ms := 0.0
			if zid == 1:
				lf = clampf(0.62 + n.get_noise_2d(x, z) * 0.75, 0.12, 1.0)
			elif zid == 2:
				lf = clampf(0.3 + n.get_noise_2d(x, z) * 0.9, 0.0, 1.0)
				ms = smoothstep(-0.3, 0.3, m.get_noise_2d(x, z)) * (0.65 + 0.35 * (n.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5))
			leaf[c] = lf
			moss[c] = ms
			leaf0[zid] += lf
			moss0 += ms
	leaf_now = leaf0.duplicate()
	moss_now = moss0
	_paint_all()
	tex = ImageTexture.create_from_image(img)


func _near(pts: PackedVector2Array, p: Vector2, r: float) -> bool:
	for q in pts:
		if absf(q.y - p.y) < r and q.distance_to(p) < r:
			return true
	return false


func _paint_all() -> void:
	var data := PackedByteArray()
	data.resize(W * H * 3)
	for c in W * H:
		data[c * 3] = int(clampf(leaf[c] * 0.5, 0.0, 1.0) * 255.0)
		data[c * 3 + 1] = int(clampf(moss[c], 0.0, 1.0) * 255.0)
	img = Image.create_from_data(W, H, false, Image.FORMAT_RGB8, data)
	_dirty = true


func rect() -> Vector4:
	return Vector4(X0, Z0, W * CELL, H * CELL)


func cell(x: float, z: float) -> int:
	var i := int(floor((x - X0) / CELL))
	var j := int(floor((z - Z0) / CELL))
	if i < 0 or j < 0 or i >= W or j >= H:
		return -1
	return j * W + i


func leaf_at(x: float, z: float) -> float:
	var c := cell(x, z)
	return leaf[c] if c >= 0 else 0.0


func moss_at(x: float, z: float) -> float:
	var c := cell(x, z)
	return moss[c] if c >= 0 else 0.0


func _px(c: int) -> void:
	@warning_ignore("integer_division")
	img.set_pixel(c % W, c / W, Color(clampf(leaf[c] * 0.5, 0.0, 1.0), clampf(moss[c], 0.0, 1.0), 0.0))
	_dirty = true


## Havo oqimi: at atrofidagi xazonni dir yo'nalishida suradi. Yo'ldan chiqqan barg yo'qoladi. Qaytaradi: surilgan miqdor.
func blow(at: Vector2, dir: Vector2, radius: float, amount: float) -> float:
	var i0 := int(floor((at.x - radius - X0) / CELL))
	var i1 := int(floor((at.x + radius - X0) / CELL))
	var j0 := int(floor((at.y - radius - Z0) / CELL))
	var j1 := int(floor((at.y + radius - Z0) / CELL))
	var moved := 0.0
	var side := Vector2(-dir.y, dir.x)
	for j in range(maxi(j0, 0), mini(j1, H - 1) + 1):
		for i in range(maxi(i0, 0), mini(i1, W - 1) + 1):
			var c := j * W + i
			var a := leaf[c]
			if a < 0.004:
				continue
			var x := X0 + (i + 0.5) * CELL
			var z := Z0 + (j + 0.5) * CELL
			var d := Vector2(x, z).distance_to(at) / radius
			if d >= 1.0:
				continue
			var m := a * minf(amount * (1.0 - d * d), 1.0)
			leaf[c] = a - m
			leaf_now[zone[c]] -= m
			_px(c)
			moved += m
			var to := Vector2(x, z) + dir * _rng.randf_range(1.4, 2.8) + side * _rng.randf_range(-0.5, 0.5)
			var dc := cell(to.x, to.y)
			if dc >= 0 and zone[dc] > 0:
				var add := minf(m, 2.0 - leaf[dc])
				if add > 0.0:
					leaf[dc] += add
					leaf_now[zone[dc]] += add
					_px(dc)
	return moved


## Bosimli suv: at atrofidagi moxni yuvadi (xazonni ham sidiradi). Qaytaradi: yuvilgan mox miqdori.
func wash(at: Vector2, radius: float, amount: float) -> float:
	var i0 := int(floor((at.x - radius - X0) / CELL))
	var i1 := int(floor((at.x + radius - X0) / CELL))
	var j0 := int(floor((at.y - radius - Z0) / CELL))
	var j1 := int(floor((at.y + radius - Z0) / CELL))
	var done := 0.0
	for j in range(maxi(j0, 0), mini(j1, H - 1) + 1):
		for i in range(maxi(i0, 0), mini(i1, W - 1) + 1):
			var c := j * W + i
			var d := Vector2(X0 + (i + 0.5) * CELL, Z0 + (j + 0.5) * CELL).distance_to(at) / radius
			if d >= 1.0:
				continue
			var k := amount * (1.0 - d * d * 0.7)
			var a := moss[c]
			if a > 0.0:
				var m := minf(a, k)
				moss[c] = a - m
				moss_now -= m
				done += m
				_px(c)
			var lf := leaf[c]
			if lf > 0.0:
				var ml := minf(lf, k * 0.5)
				leaf[c] = lf - ml
				leaf_now[zone[c]] -= ml
				_px(c)
	return done


## Tozalik ulushi (0..1).
func clean_leaf(z: int) -> float:
	return clampf(1.0 - float(leaf_now[z]) / maxf(float(leaf0[z]), 0.001), 0.0, 1.0)


func clean_moss() -> float:
	return clampf(1.0 - moss_now / maxf(moss0, 0.001), 0.0, 1.0)


func flush() -> void:
	if _dirty:
		tex.update(img)
		_dirty = false


## Sinov va "hammasini tozalash" uchun: z hududdagi qatlamni olib tashlaydi (what: "leaf" yoki "moss").
func clear(z: int, what: String) -> void:
	for c in W * H:
		if zone[c] != z:
			continue
		if what == "leaf":
			leaf[c] = 0.0
		else:
			moss[c] = 0.0
	_recount()
	_paint_all()


func _recount() -> void:
	leaf_now = [0.0, 0.0, 0.0]
	moss_now = 0.0
	for c in W * H:
		leaf_now[zone[c]] += leaf[c]
		moss_now += moss[c]


func save_png(path: String) -> void:
	img.save_png(path)


func load_png(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var im := Image.load_from_file(path)
	if im == null or im.get_width() != W or im.get_height() != H:
		return false
	im.convert(Image.FORMAT_RGB8)
	var data := im.get_data()
	for c in W * H:
		leaf[c] = data[c * 3] / 255.0 * 2.0
		moss[c] = data[c * 3 + 1] / 255.0
	_recount()
	_paint_all()
	return true
