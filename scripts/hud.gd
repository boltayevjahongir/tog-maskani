class_name Hud
extends CanvasLayer
## Interfeys: soat, joy nomi, maslahat, yordam; rasmli asboblar qatori, vazifa kartasi, kichik va to'liq xarita.

var _clock: Label
var _title: Label
var _hint: Label
var _toast: Label
var _help: PanelContainer
var _pause: Label
var _title_t: float = 0.0
var _toast_t: float = 0.0
var _bar: HBoxContainer
var _slots: Array = []
var _tool_name: Label
var _tool_t: float = 0.0
var _card: PanelContainer
var _card_box: VBoxContainer
var _card_sig: String = ""
var _work: ProgressBar
var _dot: ColorRect
var mini: MapView
var full: MapView
var _full_box: PanelContainer
var _icons: Dictionary = {}


func icon(n: String) -> Texture2D:
	if not _icons.has(n):
		var p := "res://tex/ic_%s.png" % n
		_icons[n] = load(p) if ResourceLoader.exists(p) else null
	return _icons[n]


func _label(size: int, col: Color = Color(1, 1, 1, 0.92)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 6)
	add_child(l)
	return l


## Yozuvni ekran eni bo'ylab yoyib, o'rtaga tekislaydi: y0..y1 - tepadan (yoki bottom bo'lsa pastdan) oraliq.
## (set_anchors_preset + position bilan yozuv ekrandan tashqarida qolib ketgan edi.)
func _band(l: Label, bottom: bool, y0: float, y1: float) -> void:
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.anchor_top = 1.0 if bottom else 0.0
	l.anchor_bottom = l.anchor_top
	l.offset_top = y0
	l.offset_bottom = y1
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _panel(bg: Color, radius: int, margin: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _progress(w: float, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.custom_minimum_size = Vector2(w, h)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_corner_radius_all(int(h * 0.5))
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.98, 0.78, 0.32)
	fg.set_corner_radius_all(int(h * 0.5))
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _ready() -> void:
	_clock = _label(20, Color(1, 1, 1, 0.75))
	_band(_clock, false, 206.0, 232.0)
	_clock.anchor_left = 1.0
	_clock.offset_left = -220.0
	_clock.offset_right = -28.0
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title = _label(44)
	_band(_title, false, 120.0, 180.0)
	_title.modulate.a = 0.0
	_hint = _label(24)
	_band(_hint, true, -168.0, -134.0)
	_toast = _label(22, Color(1, 1, 1, 0.88))
	_band(_toast, true, -210.0, -178.0)
	_pause = _label(30)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause.text = "To'xtatildi\nDavom etish: sichqonchani bosing     Chiqish: Esc"
	_pause.visible = false
	_help = _panel(Color(0.06, 0.08, 0.07, 0.78), 14, 22)
	_help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help.position = Vector2(26, -130)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_help)
	var t := Label.new()
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	t.text = "W A S D   yurish          Shift   tez yurish\nSichqoncha   atrofga qarash\nChap tugma   asbobni ishlatish\n1–5 yoki g'ildirak   asbob tanlash\nE   olish / qo'yish / o'tirish\nM   xarita          V   kamera: ko'zdan / tepadan\nT   vaqtni tezlashtirish     G   grafika\nH   shu oyna          Esc   to'xtatish"
	_help.add_child(t)
	_help.visible = false
	# nishon nuqtasi va ish jarayoni
	_dot = ColorRect.new()
	_dot.color = Color(1, 1, 1, 0.6)
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.position = Vector2(-2, -2)
	_dot.size = Vector2(4, 4)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)
	_work = _progress(170, 9)
	_work.set_anchors_preset(Control.PRESET_CENTER)
	_work.position = Vector2(-85, 34)
	_work.visible = false
	add_child(_work)
	# asboblar qatori
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 10)
	_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.position.y = -22
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_tool_name = _label(20, Color(1, 0.95, 0.8, 0.95))
	_tool_name.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_tool_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_name.position.y = -134
	_tool_name.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tool_name.modulate.a = 0.0
	# vazifa kartasi
	_card = _panel(Color(0.07, 0.06, 0.04, 0.66), 14, 16)
	_card.position = Vector2(22, 20)
	add_child(_card)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 9)
	_card.add_child(_card_box)
	_card.visible = false
	# kichik xarita
	mini = MapView.new()
	mini.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mini.position = Vector2(-206, 18)
	mini.size = Vector2(188, 188)
	mini.span = 110.0
	add_child(mini)
	mini.visible = false
	# to'liq xarita
	_full_box = _panel(Color(0.09, 0.07, 0.045, 0.92), 16, 16)
	_full_box.set_anchors_preset(Control.PRESET_CENTER)
	_full_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_full_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_full_box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_full_box.add_child(vb)
	var head := Label.new()
	head.add_theme_font_size_override("font_size", 24)
	head.add_theme_color_override("font_color", Color(1, 0.95, 0.82))
	head.text = "Xarita"
	vb.add_child(head)
	full = MapView.new()
	full.mini = false
	full.custom_minimum_size = Vector2(660, 660)
	full.span = 250.0
	vb.add_child(full)
	var foot := Label.new()
	foot.add_theme_font_size_override("font_size", 16)
	foot.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	foot.text = "Sariq belgilar - bajarilmagan ishlar.   M - yopish"
	vb.add_child(foot)
	_full_box.visible = false


func setup_map(w: World, p: Walker, tex: ImageTexture) -> void:
	for m: MapView in [mini, full]:
		m.world = w
		m.player = p
		m.tex = tex
	mini.visible = true


func set_markers(arr: Array) -> void:
	mini.markers = arr
	full.markers = arr


func map_open() -> bool:
	return _full_box.visible


func toggle_map() -> void:
	_full_box.visible = not _full_box.visible
	if _full_box.visible:
		var h := get_viewport().get_visible_rect().size.y
		var s := clampf(h - 190.0, 360.0, 760.0)
		full.custom_minimum_size = Vector2(s, s)
		_full_box.reset_size()


## Asboblar qatori: list - [{id, name, icon, owned}], sel - tanlangan tartib raqami.
func set_tools(list: Array, sel: int) -> void:
	if _slots.size() != list.size():
		for c in _bar.get_children():
			c.queue_free()
		_slots.clear()
		for i in list.size():
			var p := PanelContainer.new()
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(66, 66)
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(holder)
			var tr := TextureRect.new()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.position = Vector2(3, 3)
			tr.size = Vector2(60, 60)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(tr)
			var num := Label.new()
			num.text = str(i + 1)
			num.add_theme_font_size_override("font_size", 15)
			num.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
			num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			num.add_theme_constant_override("outline_size", 5)
			num.position = Vector2(6, 1)
			holder.add_child(num)
			_bar.add_child(p)
			_slots.append([p, tr])
	for i in list.size():
		var d: Dictionary = list[i]
		var p: PanelContainer = _slots[i][0]
		var tr: TextureRect = _slots[i][1]
		tr.texture = icon(d["icon"])
		var own: bool = d["owned"]
		tr.modulate = Color(1, 1, 1, 1) if own else Color(0.5, 0.5, 0.5, 0.75)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.04, 0.72)
		sb.set_corner_radius_all(11)
		sb.set_content_margin_all(3)
		sb.set_border_width_all(3)
		sb.border_color = Color(1.0, 0.82, 0.36) if i == sel else Color(1, 1, 1, 0.14)
		p.add_theme_stylebox_override("panel", sb)
		p.scale = Vector2.ONE * (1.1 if i == sel else 1.0)
		p.pivot_offset = Vector2(36, 72)
	_bar.reset_size()


func tool_name(s: String) -> void:
	_tool_name.text = s
	_tool_t = 2.4


## Vazifa kartasi. rows - [{icon, text, k (0..1), done}]
func set_tasks(head: String, rows: Array) -> void:
	_card.visible = not rows.is_empty()
	var sig := head
	for r: Dictionary in rows:
		sig += "|%s:%d" % [r["text"], int(float(r["k"]) * 200.0)]
	if sig == _card_sig:
		return
	_card_sig = sig
	for c in _card_box.get_children():
		_card_box.remove_child(c)
		c.queue_free()
	var h := Label.new()
	h.add_theme_font_size_override("font_size", 21)
	h.add_theme_color_override("font_color", Color(1, 0.93, 0.78))
	h.text = head
	_card_box.add_child(h)
	for r: Dictionary in rows:
		var done: bool = r["done"]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		var tr := TextureRect.new()
		tr.texture = icon(r["icon"])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(38, 38)
		tr.modulate = Color(1, 1, 1, 0.5) if done else Color(1, 1, 1, 1)
		hb.add_child(tr)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color(0.72, 0.9, 0.62, 0.8) if done else Color(1, 1, 1, 0.94))
		l.text = r["text"]
		vb.add_child(l)
		var b := _progress(230, 6)
		b.value = float(r["k"])
		if done:
			var fg := StyleBoxFlat.new()
			fg.bg_color = Color(0.55, 0.8, 0.45)
			fg.set_corner_radius_all(3)
			b.add_theme_stylebox_override("fill", fg)
		vb.add_child(b)
		hb.add_child(vb)
		_card_box.add_child(hb)
	_card.reset_size()


## Ish jarayoni (0..1); manfiy bo'lsa yashiriladi.
func work(k: float) -> void:
	_work.visible = k >= 0.0
	_work.value = k


func intro(first: bool = true) -> void:
	_help.visible = true
	title("Tog' Maskani")
	toast("Shoshadigan joy yo'q. Oldingizdagi ustaxonadan asboblarni oling (E) yoki shunchaki sayr qiling." if first else "Xush kelibsiz. Ish qolgan joyidan davom etadi.", 11.0)
	get_tree().create_timer(18.0).timeout.connect(func() -> void: _help.visible = false)


func toggle_help() -> void:
	_help.visible = not _help.visible


func pause(on: bool) -> void:
	_pause.visible = on


func set_clock(s: String) -> void:
	_clock.text = s


func title(s: String) -> void:
	_title.text = s
	_title_t = 5.0


func hint(s: String) -> void:
	_hint.text = s


func toast(s: String, secs: float) -> void:
	_toast.text = s
	_toast_t = secs if s != "" else 0.0


func _process(dt: float) -> void:
	_title_t = maxf(_title_t - dt, 0.0)
	_title.modulate.a = lerpf(_title.modulate.a, clampf(_title_t, 0.0, 1.0), 1.0 - exp(-dt * 3.0))
	_toast_t = maxf(_toast_t - dt, 0.0)
	_toast.modulate.a = lerpf(_toast.modulate.a, clampf(_toast_t, 0.0, 1.0), 1.0 - exp(-dt * 3.0))
	_tool_t = maxf(_tool_t - dt, 0.0)
	_tool_name.modulate.a = lerpf(_tool_name.modulate.a, clampf(_tool_t, 0.0, 1.0), 1.0 - exp(-dt * 5.0))
	_dot.visible = not _full_box.visible
