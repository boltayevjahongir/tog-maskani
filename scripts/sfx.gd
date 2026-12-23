class_name Sfx
extends Node
## Tabiat tovushlari: shamol, irmoq (eng yaqin nuqtada), qushlar (kunduz), chirildoq va boyqush (tun), qadamlar.

var world: World
var sky: SkyCtl
var player: Walker
var _wind: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _stream: AudioStreamPlayer3D
var _steps: Dictionary = {}
var _birds: Array = []
var _owl: AudioStream
var _bird_t: float = 3.0
var _owl_t: float = 20.0
var _rng := RandomNumberGenerator.new()
var birds_k: float = 1.0          # hudud tiklangan sari qushlar ko'payadi
var _lp: Dictionary = {}          # uzluksiz tovushlar: nom -> [player, maqsad dB, maqsad tezlik]
var _cache: Dictionary = {}
var _fountain: AudioStreamPlayer3D


func _load(n: String) -> AudioStream:
	var p := "res://audio/%s.wav" % n
	return load(p) if ResourceLoader.exists(p) else null


func _loop(n: String, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	var s := _load(n)
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	a.stream = s
	a.volume_db = db
	add_child(a)
	if s != null:
		a.play()
	return a


func setup(w: World, s: SkyCtl, p: Walker) -> void:
	world = w
	sky = s
	player = p
	_wind = _loop("shamol", -13.0)
	_crickets = _loop("chirildoq", -60.0)
	_stream = AudioStreamPlayer3D.new()
	var st := _load("irmoq")
	if st is AudioStreamWAV:
		(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate)
	_stream.stream = st
	_stream.unit_size = 7.0
	_stream.max_distance = 70.0
	_stream.volume_db = -4.0
	add_child(_stream)
	if st != null:
		_stream.play()
	for surf: String in ["maysa", "shagal", "tosh", "barg", "suv"]:
		var arr: Array = []
		for i in range(1, 4):
			var x := _load("%s%d" % [surf, i])
			if x != null:
				arr.append(x)
		_steps[surf] = arr
	for i in range(1, 7):
		var b := _load("qush%d" % i)
		if b != null:
			_birds.append(b)
	_owl = _load("boyqush")


func _snd(n: String) -> AudioStream:
	if not _cache.has(n):
		_cache[n] = _load(n)
	return _cache[n]


func play(n: String, db: float = 0.0, pitch: float = 1.0) -> void:
	var st := _snd(n)
	if st == null:
		return
	var a := AudioStreamPlayer.new()
	a.stream = st
	a.volume_db = db
	a.pitch_scale = pitch
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


func play_any(prefix: String, count: int, db: float = 0.0) -> void:
	play(prefix + str(_rng.randi() % count + 1), db, _rng.randf_range(0.9, 1.12))


## Uzluksiz tovushni yoqadi yoki o'chiradi (balandlik silliq o'zgaradi).
func loop(n: String, active: bool, db: float = 0.0, pitch: float = 1.0) -> void:
	if not _lp.has(n):
		if not active:
			return
		var st := _snd(n)
		if st == null:
			return
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate)
		var p := AudioStreamPlayer.new()
		p.stream = st
		p.volume_db = -60.0
		add_child(p)
		_lp[n] = [p, db, pitch]
	var e: Array = _lp[n]
	e[1] = db if active else -60.0
	e[2] = pitch
	var pl: AudioStreamPlayer = e[0]
	if active and not pl.playing:
		pl.play()


## Favvora suvi tovushi (kran ochilgach).
func fountain(at: Vector3) -> void:
	if _fountain != null:
		return
	_fountain = AudioStreamPlayer3D.new()
	_fountain.stream = _stream.stream
	_fountain.unit_size = 4.0
	_fountain.max_distance = 45.0
	_fountain.volume_db = -7.0
	_fountain.pitch_scale = 1.25
	add_child(_fountain)
	_fountain.global_position = at
	if _fountain.stream != null:
		_fountain.play()


func step(surface: String, run: bool) -> void:
	var arr: Array = _steps.get(surface, [])
	if arr.is_empty():
		return
	var a := AudioStreamPlayer.new()
	a.stream = arr[_rng.randi() % arr.size()]
	a.volume_db = (-12.0 if not run else -9.0) + _rng.randf_range(-2.0, 1.0)
	a.pitch_scale = _rng.randf_range(0.9, 1.1)
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


func _spot(s: AudioStream, db: float, dist_min: float, dist_max: float) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = s
	a.unit_size = 14.0
	a.max_distance = 120.0
	a.volume_db = db
	a.pitch_scale = _rng.randf_range(0.92, 1.1)
	var ang := _rng.randf() * TAU
	var d := _rng.randf_range(dist_min, dist_max)
	add_child(a)
	a.global_position = player.global_position + Vector3(cos(ang) * d, _rng.randf_range(3.0, 11.0), sin(ang) * d)
	a.play()
	a.finished.connect(a.queue_free)


func _process(dt: float) -> void:
	if player == null:
		return
	var day := 1.0 - sky.night
	for n: String in _lp:
		var e: Array = _lp[n]
		var pl: AudioStreamPlayer = e[0]
		pl.volume_db = lerpf(pl.volume_db, float(e[1]), 1.0 - exp(-dt * 14.0))
		pl.pitch_scale = lerpf(pl.pitch_scale, float(e[2]), 1.0 - exp(-dt * 8.0))
		if pl.playing and pl.volume_db < -55.0 and float(e[1]) < -55.0:
			pl.stop()
	_stream.global_position = world.nearest_stream(player.global_position)
	_crickets.volume_db = lerpf(-60.0, -17.0, smoothstep(0.35, 0.9, sky.night))
	_wind.volume_db = -13.0 + sin(Time.get_ticks_msec() * 0.00021) * 2.5
	_bird_t -= dt
	if _bird_t <= 0.0:
		# tongda ko'proq sayraydi
		var dawn := clampf(1.0 - absf(sky.hour - 7.0) / 3.0, 0.0, 1.0)
		_bird_t = _rng.randf_range(1.2, 5.0) * lerpf(1.6, 0.45, dawn) / birds_k
		if day > 0.5 and not _birds.is_empty():
			_spot(_birds[_rng.randi() % _birds.size()], -9.0, 8.0, 34.0)
	_owl_t -= dt
	if _owl_t <= 0.0:
		_owl_t = _rng.randf_range(25.0, 60.0)
		if sky.night > 0.8 and _owl != null:
			_spot(_owl, -8.0, 25.0, 60.0)
