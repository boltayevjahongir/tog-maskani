class_name Walker
extends CharacterBody3D
## Sayr: WASD yurish, Shift tez yurish, Probel sakrash, sichqoncha qarash, E - o'rindiqqa o'tirish.
## Ikki kamera: ko'zdan (birinchi shaxs) va tepadan (orqadan-yuqoridan, gavda ko'rinadi).

signal stepped(surface: String, run: bool)
signal seat_changed(sitting: bool)

const WALK: float = 2.6           # tez yurish (m/s)
const RUN: float = 5.6
const CYCLE_WALK: float = 1.3     # ikki qadam uzunligi (m): oyoq harakati yerga nisbatan sirpanmasligi uchun
const CYCLE_RUN: float = 2.7
const SEAT_REACH: float = 2.4
const TP_DIST: float = 4.8          # tepadan kamera: gavdadan uzoqligi
const TP_PIVOT: float = 1.55        # kamera aylanadigan nuqta balandligi

var cam: Camera3D
var yaw: float = 0.0
var pitch: float = 0.0
var world: World
var frozen: bool = false         # skrinshot/rolik: boshqaruv o'qilmaydi
var sitting: bool = false
var near_seat: int = -1
var e_busy: bool = false          # E tugmasi boshqa ish uchun band (olish/qo'yish)
var _eye: float = 1.62
var _stand_pos: Vector3
var third: bool = false           # tepadan kamera yoqilganmi
var body: Body                    # tepadan ko'rinishdagi gavda (skeletli)
var gait: float = 0.0             # qadam fazasi (radian); to'liq aylanish = ikki qadam
var pose: String = ""             # gavdaning ish holati (Rig beradi): "", asbob, arra, gola, qol
var pose_work: bool = false
var pose_swing: float = -1.0
var auto_move: Vector2 = Vector2.ZERO     # sinov/rolik: x - o'ngga, y - oldinga (tugmasiz yurish)
var auto_run: bool = false
var _pitch_alt: float = -0.52     # boshqa kamera rejimining saqlangan qarash burchagi
var _dist: float = TP_DIST
var _sit_third: bool = false


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	cam = Camera3D.new()
	cam.position.y = _eye
	cam.fov = 70.0
	cam.near = 0.08
	cam.far = 5000.0
	add_child(cam)
	cam.current = true
	body = Body.new()
	body.visible = false
	add_child(body)
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	if DisplayServer.get_name() != "headless" and not frozen:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func look(y: float, p: float) -> void:
	yaw = y
	pitch = clampf(p, -1.3, 0.12) if third else clampf(p, -1.45, 1.45)
	rotation.y = yaw
	cam.rotation.x = pitch
	if third:
		_place_cam(1.0)


## Kamera rejimi: false - ko'zdan, true - tepadan.
func set_view(t: bool) -> void:
	if t == third:
		return
	third = t
	var p := _pitch_alt
	_pitch_alt = pitch
	body.visible = third
	_dist = 1.2 if third else TP_DIST
	if not third:
		cam.position = Vector3(0, _eye, 0)
	look(yaw, p)


## Tepadan kamera joyi: gavda ortida-yuqorida; devor yoki yonbag'ir to'sib qolsa yaqinlashadi.
func _place_cam(k: float) -> void:
	var pivot := Vector3(0, TP_PIVOT, 0)
	var back := Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, 1)
	var want := TP_DIST
	if is_inside_tree():
		var from := global_transform * pivot
		var q := PhysicsRayQueryParameters3D.create(from, global_transform * (pivot + back * (TP_DIST + 0.4)))
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			want = clampf(from.distance_to(hit["position"]) - 0.4, 0.9, TP_DIST)
	_dist = lerpf(_dist, want, k) if want > _dist else want
	var p := pivot + back * _dist
	if world != null and is_inside_tree():
		var g := global_transform * p
		var gy := world.terrain.height(clampf(g.x, -239.0, 239.0), clampf(g.z, -239.0, 239.0)) + 0.4
		if g.y < gy:
			p.y += gy - g.y
	cam.position = p


func _unhandled_input(ev: InputEvent) -> void:
	if frozen:
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := ev as InputEventMouseMotion
		look(yaw - m.relative.x * 0.0022, pitch - m.relative.y * 0.0022)
	elif ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k := (ev as InputEventKey).physical_keycode
		if k == KEY_E and not e_busy:
			if sitting:
				stand()
			elif near_seat >= 0:
				sit(near_seat)


func sit(i: int) -> void:
	var s: Dictionary = world.seats[i]
	_sit_third = third
	set_view(false)          # o'tirganda manzara ko'zdan ko'riladi
	_stand_pos = global_position
	sitting = true
	velocity = Vector3.ZERO
	global_position = (s["pos"] as Vector3) - Vector3(0, 0.55, 0)
	cam.position.y = 1.18
	look(s["yaw"], -0.04)
	seat_changed.emit(true)


func stand() -> void:
	sitting = false
	global_position = _stand_pos
	cam.position.y = _eye
	set_view(_sit_third)
	seat_changed.emit(false)


func _physics_process(dt: float) -> void:
	if frozen:
		return
	if sitting:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_SPACE):
			stand()
		return
	var f := 0.0
	var r := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		f += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		f -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		r += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		r -= 1.0
	var run := Input.is_physical_key_pressed(KEY_SHIFT) or auto_run
	f += auto_move.y
	r += auto_move.x
	var dir := (-transform.basis.z * f + transform.basis.x * r)
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	var sp := RUN if run else WALK
	if world != null and world.terrain.wet_at(global_position.x, global_position.z) > 0.6:
		sp *= 0.7
	# tezlanish va to'xtash bir zumda emas
	var k := 1.0 - exp(-dt * ((7.0 if dir.length() > 0.1 else 9.0) if is_on_floor() else 2.0))
	velocity.x = lerpf(velocity.x, dir.x * sp, k)
	velocity.z = lerpf(velocity.z, dir.z * sp, k)
	if is_on_floor():
		velocity.y = -1.0
		if Input.is_physical_key_pressed(KEY_SPACE):
			velocity.y = 4.6
	else:
		velocity.y -= 16.0 * dt
	move_and_slide()
	# chegaradan chiqmaslik
	global_position.x = clampf(global_position.x, -228.0, 228.0)
	global_position.z = clampf(global_position.z, -228.0, 228.0)
	if world != null:
		var gy := world.terrain.height(global_position.x, global_position.z)
		if global_position.y < gy - 1.5:
			global_position.y = gy + 0.2
			velocity.y = 0.0
	# qadam fazasi bosib o'tilgan masofaga bog'langan: tezroq yurilsa oyoq ham tezroq harakatlanadi
	var hs := Vector2(velocity.x, velocity.z).length()
	var lv := transform.basis.inverse() * velocity
	var back := lv.z > 0.3 and lv.z > absf(lv.x)
	var rk := clampf((hs - WALK) / (RUN - WALK), 0.0, 1.0)
	if is_on_floor() and hs > 0.3:
		var before := floori(gait / PI + 0.5)
		gait += dt * hs / lerpf(CYCLE_WALK, CYCLE_RUN, rk) * TAU * (-1.0 if back else 1.0)
		if floori(gait / PI + 0.5) != before:
			# tovon yerga tegdi
			stepped.emit(world.surface(global_position.x, global_position.z) if world != null else "maysa", run)
	elif hs <= 0.3:
		# to'xtaganda oyoqlar yonma-yon holatga qaytadi
		gait = lerpf(gait, roundf(gait / PI) * PI, 1.0 - exp(-dt * 6.0))
	var hk := clampf(hs / WALK, 0.0, 1.3)
	if third:
		_place_cam(1.0 - exp(-dt * 5.0))
		# yon tomonga yurganda gavda harakat yo'nalishiga buriladi
		var turn := 0.0
		if hs > 0.4:
			turn = -atan2(lv.x, maxf(absf(lv.z), 0.01)) * 0.7 * (-1.0 if back else 1.0)
		body.rotation.y = lerp_angle(body.rotation.y, turn, 1.0 - exp(-dt * 8.0))
		body.animate(dt, gait, hs, WALK, RUN, is_on_floor(), pose, pose_work, pose_swing)
	else:
		# bosh har qadamda bir marta pastga tushadi, chap-o'ngga biroz chayqaladi
		var sn := sin(gait)
		cam.position.y = lerpf(cam.position.y, _eye - (0.03 + 0.025 * rk) * hk * sn * sn, 1.0 - exp(-dt * 14.0))
		cam.position.x = lerpf(cam.position.x, sn * 0.014 * hk, 1.0 - exp(-dt * 14.0))
	# yaqindagi o'rindiq
	near_seat = -1
	if world != null:
		var best := SEAT_REACH
		for i in world.seats.size():
			var d := ((world.seats[i]["pos"] as Vector3) - global_position).length()
			if d < best:
				best = d
				near_seat = i
