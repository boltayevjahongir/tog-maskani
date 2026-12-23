class_name MapView
extends Control
## Xarita: relyef, so'qmoqlar, joy nomlari, bajarilmagan vazifalar va o'yinchi. mini = burchakdagi kichik xarita
## (o'yinchi markazda), aks holda to'liq xarita (center/span bo'yicha). Shimol - tepada.

var world: World
var player: Walker
var tex: ImageTexture
var mini: bool = true
var span: float = 120.0                  # eni bo'yicha ko'rinadigan masofa (m)
var center: Vector2 = Vector2(14, 42)
var markers: Array = []                  # {pos: Vector2, icon: Texture2D, col: Color}


## Relyef xaritasini chizadi (1 piksel = 1 m).
static func render(w: World) -> ImageTexture:
	var t := w.terrain
	var n := Terrain.N
	var data := PackedByteArray()
	data.resize(n * n * 3)
	var meadow := Color(0.56, 0.63, 0.38)
	var forest := Color(0.27, 0.42, 0.26)
	var rock := Color(0.62, 0.6, 0.55)
	var path := Color(0.9, 0.8, 0.58)
	var pave := Color(0.8, 0.78, 0.74)
	var water := Color(0.36, 0.6, 0.78)
	for j in n:
		var j0 := maxi(j - 1, 0)
		var j1 := mini(j + 1, n - 1)
		for i in n:
			var c := j * n + i
			var dx := t.h[j * n + mini(i + 1, n - 1)] - t.h[j * n + maxi(i - 1, 0)]
			var dz := t.h[j1 * n + i] - t.h[j0 * n + i]
			var steep := clampf((absf(dx) + absf(dz)) * 0.55 - 0.45, 0.0, 1.0)
			var col := meadow.lerp(forest, clampf(t.m_forest[c] * 1.1, 0.0, 1.0)).lerp(rock, steep)
			col = col * clampf(1.0 + (dx + dz) * 0.3, 0.62, 1.32)
			col = col.lerp(path, smoothstep(0.25, 0.6, t.m_path[c]))
			col = col.lerp(pave, smoothstep(0.3, 0.6, t.m_pave[c]))
			col = col.lerp(water, smoothstep(0.3, 0.7, t.m_wet[c]))
			if t.h[c] < World.LAKE_Y + 0.15:
				col = water * 0.92
			# balandlik chiziqlari (har 10 m)
			var hh := t.h[c] * 0.1
			if absf(hh - roundf(hh)) < 0.012 + (absf(dx) + absf(dz)) * 0.012:
				col = col * 0.86
			data[c * 3] = int(clampf(col.r, 0.0, 1.0) * 255.0)
			data[c * 3 + 1] = int(clampf(col.g * 0.98, 0.0, 1.0) * 255.0)
			data[c * 3 + 2] = int(clampf(col.b * 0.92, 0.0, 1.0) * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGB8, data))


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if tex == null:
		return
	var sz := size
	var c := center
	if mini and player != null:
		c = Vector2(player.global_position.x, player.global_position.z)
	var px := sz.x / span
	var half := Vector2(span, span * sz.y / sz.x) * 0.5
	c.x = clampf(c.x, -Terrain.HALF + half.x, Terrain.HALF - half.x)
	c.y = clampf(c.y, -Terrain.HALF + half.y, Terrain.HALF - half.y)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, sz), Rect2(c - half + Vector2(Terrain.HALF, Terrain.HALF), half * 2.0))
	var font := ThemeDB.fallback_font
	if not mini and world != null:
		for pl: Dictionary in world.places:
			var p := ((pl["pos"] as Vector2) - c + half) * px
			var nm: String = pl["name"]
			var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string_outline(font, p + Vector2(-w * 0.5, -16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.98, 0.95, 0.86, 0.85))
			draw_string(font, p + Vector2(-w * 0.5, -16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.2, 0.14, 0.08))
	for m: Dictionary in markers:
		var p := ((m["pos"] as Vector2) - c + half) * px
		var edge := 9.0
		var inside := p.x > edge and p.y > edge and p.x < sz.x - edge and p.y < sz.y - edge
		if not inside:
			if not mini:
				continue
			p = Vector2(clampf(p.x, edge, sz.x - edge), clampf(p.y, edge, sz.y - edge))
		var col: Color = m.get("col", Color(1.0, 0.78, 0.25))
		if mini and not inside and m.get("main", false):
			# navbatdagi ish kichik xaritadan tashqarida: chetda yo'nalish ko'rsatkichi
			var dv := (((m["pos"] as Vector2) - c + half) * px - sz * 0.5).normalized()
			var sd := Vector2(-dv.y, dv.x)
			var tip := p + dv * 5.0
			var tri := PackedVector2Array([tip, tip - dv * 17.0 + sd * 10.0, tip - dv * 17.0 - sd * 10.0])
			draw_colored_polygon(tri, col)
			tri.append(tri[0])
			draw_polyline(tri, Color(0.12, 0.08, 0.04), 2.5, true)
		elif mini or m.get("icon") == null:
			draw_circle(p, 6.5 if inside else 4.5, Color(0.12, 0.08, 0.04, 0.95))
			draw_circle(p, 4.6 if inside else 3.0, col)
		else:
			var r := Rect2(p - Vector2(17, 17), Vector2(34, 34))
			draw_rect(r.grow(3.0), Color(0.12, 0.08, 0.04, 0.95))
			draw_texture_rect(m["icon"], r, false, Color(1.5, 1.5, 1.5))
			draw_rect(r.grow(3.0), col, false, 3.0)
	if player != null:
		var pp := (Vector2(player.global_position.x, player.global_position.z) - c + half) * px
		var f := Vector2(-sin(player.yaw), -cos(player.yaw))
		var r := Vector2(-f.y, f.x)
		var k := 1.0 if mini else 1.25
		var pts := PackedVector2Array([pp + f * 11.0 * k, pp - f * 7.0 * k + r * 7.0 * k, pp - f * 3.0 * k, pp - f * 7.0 * k - r * 7.0 * k])
		draw_colored_polygon(pts, Color(1.0, 0.95, 0.62))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.15, 0.1, 0.05), 2.0, true)
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.16, 0.11, 0.06, 0.95), false, 5.0 if not mini else 3.0)
	if mini:
		draw_string_outline(font, Vector2(sz.x * 0.5 - 8.0, 19), "Sh", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.1, 0.07, 0.04, 0.9))
		draw_string(font, Vector2(sz.x * 0.5 - 8.0, 19), "Sh", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.8))
