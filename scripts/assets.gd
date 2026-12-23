extends Node
## Modellar ombori: models/*.glb ni meta.json dagi tekislash/o'lcham bilan beradi.

var meta: Dictionary = {}
var cache: Dictionary = {}


func _ready() -> void:
	var p := "res://models/meta.json"
	if FileAccess.file_exists(p):
		meta = JSON.parse_string(FileAccess.get_file_as_string(p))


func has(n: String) -> bool:
	return meta.has(n) and ResourceLoader.exists("res://models/%s.glb" % n)


func size(n: String) -> Vector3:
	if not meta.has(n):
		return Vector3.ONE
	var s: Array = meta[n]["size"]
	return Vector3(s[0], s[1], s[2])


func make(n: String) -> Node3D:
	var h := Node3D.new()
	h.name = n
	if not has(n):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 0.6, 0.6)
		mi.mesh = bm
		mi.position.y = 0.3
		h.add_child(mi)
		push_warning("model yo'q: " + n)
		return h
	if not cache.has(n):
		cache[n] = load("res://models/%s.glb" % n)
	var m: Node3D = (cache[n] as PackedScene).instantiate()
	var d: Dictionary = meta[n]
	var r: Array = d["r"]
	var o: Array = d["o"]
	var bs := Basis(Vector3(r[0], r[3], r[6]), Vector3(r[1], r[4], r[7]), Vector3(r[2], r[5], r[8])) * float(d["s"])
	m.transform = Transform3D(bs, Vector3(o[0], o[1], o[2]))
	h.add_child(m)
	return h
