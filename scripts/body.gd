class_name Body
extends Node3D
## Tepadan ko'rinishdagi gavda: skeletli ishchi modeli (tools/rig_qil.gd yasagan) va protsedurali harakat -
## turish, yurish, yugurish, sakrash, asbob ushlash, g'o'la ko'tarish, machete zarbasi.
## Gavda fazosi: old tomon -Z, o'ng +X. Suyaklarning tinch holati buralmagan, shuning uchun burchaklar gavda o'qlari bo'yicha:
## X atrofida musbat - oldinga (oyoq, qo'l), manfiy - orqaga (tizza bukilishi) yoki oldinga engashish (bel).

const WALK_SWING: float = 0.6          # yurishda son tebranishi (radian)
const RUN_SWING: float = 0.95

var skel: Skeleton3D
var _b: Dictionary = {}                 # suyak nomi -> indeks
var _cur: Dictionary = {}               # suyak nomi -> hozirgi burchaklar (Vector3: x, y, z)
var _rest_hip: Vector3
var _move: float = 0.0                  # 0 turibdi .. 1 yuryapti (silliqlangan)
var _run: float = 0.0
var _air: float = 0.0
var _hip_y: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	var sc: Node3D = (load("res://models/ishchi_mv_rig.scn") as PackedScene).instantiate()
	add_child(sc)
	skel = sc.get_node("Skelet")
	for i in skel.get_bone_count():
		_b[skel.get_bone_name(i)] = i
		_cur[skel.get_bone_name(i)] = Vector3.ZERO
	_rest_hip = skel.get_bone_rest(_b["tos"]).origin


## Kaftning ushlash nuqtasi (gavda fazosida). side: -1 chap, 1 o'ng.
func hand(side: int) -> Vector3:
	var i: int = _b["kaft_R" if side > 0 else "kaft_L"]
	return skel.transform * (skel.get_bone_global_pose(i) * Vector3(0.0, -0.09, 0.0))


## Har kadr: phase - qadam fazasi (radian, to'liq aylanish = 2 qadam), speed - gorizontal tezlik (m/s),
## walk/run - yurish va yugurish tezligi, pose - "", "asbob" (o'ng qo'lda), "arra" (ikki qo'lda), "gola", "qol" (qo'l bilan ish),
## swing - machete zarbasi 0..1 (yo'q bo'lsa -1).
func animate(dt: float, phase: float, speed: float, walk: float, run: float, on_floor: bool, pose: String, working: bool, swing: float) -> void:
	_t += dt
	var k := 1.0 - exp(-dt * 10.0)
	_move = lerpf(_move, clampf(speed / (walk * 0.8), 0.0, 1.0), k)
	_run = lerpf(_run, clampf((speed - walk) / (run - walk), 0.0, 1.0), k)
	_air = lerpf(_air, 0.0 if on_floor else 1.0, 1.0 - exp(-dt * 8.0))
	var m := _move
	var s := sin(phase)
	var c := cos(phase)
	var amp := lerpf(WALK_SWING, RUN_SWING, _run) * m
	var e: Dictionary = {}
	# oyoqlar: chap son = +amp*sin, o'ng - teskari fazada; oyoq oldinga ketayotganda tizza bukiladi
	var knee := lerpf(0.95, 1.7, _run)
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		var sfx: String = "_L" if i == 0 else "_R"
		var leg := amp * s * sg + 0.1 * _run * m
		var kb := -(0.1 + knee * pow(maxf(c * sg, 0.0), 0.8)) * m
		# havoda: oyoqlar biroz yig'iladi
		leg = lerpf(leg, 0.35 * sg + 0.15, _air)
		kb = lerpf(kb, -0.7 + 0.3 * sg, _air)
		e["son" + sfx] = Vector3(leg, 0.0, 0.0)
		e["boldir" + sfx] = Vector3(kb, 0.0, 0.0)
		e["oyoq" + sfx] = Vector3(-(leg + kb) * 0.55 + 0.18 * maxf(s * sg, 0.0) * m, 0.0, 0.0)
	# tos va bel: tos oldinga ketgan oyoq tomonga buriladi, yelkalar teskari; yugurganda oldinga engashadi
	var lean := -(0.03 + 0.07 * m + 0.17 * _run)
	e["tos"] = Vector3(lean * 0.4, -0.11 * s * m, 0.035 * c * m)
	e["bel"] = Vector3(lean * 0.6 + sin(_t * 1.5) * 0.012, 0.16 * s * m, -0.03 * c * m)
	e["kokrak"] = Vector3(sin(_t * 1.5 + 0.6) * 0.012, 0.08 * s * m, 0.0)
	e["bosh"] = Vector3(-lean * 0.8, -0.13 * s * m, 0.0)
	# qo'llar: oyoqlarga teskari tebranadi, tirsak yurishda biroz, yugurishda ko'p bukiladi
	var arm := lerpf(0.5, 0.9, _run) * m
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0          # chap qo'l o'ng oyoq bilan birga
		var sfx: String = "_L" if i == 0 else "_R"
		var sw := -arm * s * sg
		e["yelka" + sfx] = Vector3(sw + 0.05, 0.0, 0.2 * sg + sin(_t * 1.1 + i) * 0.01)
		e["bilak" + sfx] = Vector3(0.18 + 0.2 * m + 1.05 * _run * m + 0.25 * maxf(sw, 0.0), 0.0, 0.0)
		e["kaft" + sfx] = Vector3(0.1, 0.0, 0.0)
	# ish holatlari (o'ng qo'l +X tomonda)
	match pose:
		"asbob":
			var jig := sin(_t * 31.0) * 0.012 if working else 0.0
			e["yelka_R"] = Vector3(0.5 + (e["yelka_R"] as Vector3).x * 0.2 + jig, 0.0, -0.12)
			e["bilak_R"] = Vector3(0.85, 0.0, 0.0)
			if swing >= 0.0:
				var a := sin(pow(swing, 0.7) * PI)
				e["yelka_R"] = Vector3(0.5 + 1.5 * a, 0.0, -0.12)
				e["bilak_R"] = Vector3(0.85 + 0.5 * a, 0.0, 0.0)
				e["bel"] = (e["bel"] as Vector3) + Vector3(-0.22 * a, 0.2 * a, 0.0)
		"arra":
			var jig := sin(_t * 37.0) * 0.015 if working else 0.0
			e["yelka_R"] = Vector3(0.45 + jig, 0.0, -0.1)
			e["bilak_R"] = Vector3(0.95, 0.0, 0.0)
			e["yelka_L"] = Vector3(0.75 + jig, 0.45, 0.12)
			e["bilak_L"] = Vector3(0.7, 0.0, 0.0)
			if working:
				e["bel"] = (e["bel"] as Vector3) + Vector3(-0.3, 0.0, 0.0)
		"gola":
			for sfx: String in ["_L", "_R"]:
				var sg := 1.0 if sfx == "_L" else -1.0
				e["yelka" + sfx] = Vector3(0.55, 0.25 * sg, 0.05 * sg)
				e["bilak" + sfx] = Vector3(1.0, 0.0, 0.0)
			e["bel"] = (e["bel"] as Vector3) + Vector3(0.08, 0.0, 0.0)
		"qol":
			if working:
				var r := sin(_t * 7.0)
				e["bel"] = Vector3(-0.55, 0.0, 0.0)
				e["tos"] = Vector3(-0.2, 0.0, 0.0)
				e["yelka_L"] = Vector3(0.95 + 0.25 * r, 0.0, 0.1)
				e["yelka_R"] = Vector3(0.95 - 0.25 * r, 0.0, -0.1)
				e["bilak_L"] = Vector3(0.3, 0.0, 0.0)
				e["bilak_R"] = Vector3(0.3, 0.0, 0.0)
				e["bosh"] = Vector3(0.3, 0.0, 0.0)
	var kb2 := 1.0 - exp(-dt * 16.0)
	for nm: String in e:
		var v: Vector3 = (_cur[nm] as Vector3).lerp(e[nm], kb2)
		_cur[nm] = v
		skel.set_bone_pose_rotation(_b[nm], Quaternion(Vector3.UP, v.y) * Quaternion(Vector3.RIGHT, v.x) * Quaternion(Vector3.BACK, v.z))
	# tos balandligi: ikki oyoq ochilganda pastga tushadi; yugurishda sakrab-sakrab
	var drop := -(0.03 + 0.05 * _run) * m * s * s + 0.03 * _run * m * absf(c)
	_hip_y = lerpf(_hip_y, drop, kb2)
	skel.set_bone_pose_position(_b["tos"], _rest_hip + Vector3(0.0, _hip_y, 0.0))
