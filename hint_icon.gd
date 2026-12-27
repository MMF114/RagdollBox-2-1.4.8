class_name HintIcon
extends RefCounted

enum Icon{DENY, LOCK, FULL, EMPTY, WAIT, ON, OFF, INFO, USE}

const OUTLINE =  5.0
const SHADE =  Color(0, 0, 0, 0.85)


static func icon_for(text: String) -> int:
	return Icon.LOCK if text.begins_with("无权限") else Icon.DENY


static func draw(ci: CanvasItem, icon: int, c: Vector2, g: float, a: float) -> void :
	if icon == Icon.USE:
		var font =  UIStyle.display()
		var fs =  int(g * 0.62)
		var key =  Keys.short("use")
		var ks =  SlantButton.key_size(key, font, fs)
		SlantButton.draw_key(ci, Rect2(c - ks * 0.5, ks), key, font, fs, false, a)
		return
	_glyph(ci, icon, c, g, Color(SHADE, SHADE.a * a), OUTLINE)
	_glyph(ci, icon, c, g, Color(1, 1, 1, a), 0.0)


static func shadow(ci: CanvasItem, icon: int, c: Vector2, g: float, a: float) -> void :
	if icon == Icon.USE:
		var font =  UIStyle.display()
		var ks =  SlantButton.key_size(Keys.short("use"), font, int(g * 0.62))
		for k in [6.0, 3.0]:
			var r =  Rect2(c - ks * 0.5, ks).grow(k)
			SlantButton.fill(ci, SlantButton.para(r, SlantButton.SLANT), Color(0, 0, 0, 0.12 * a))
		return
	for layer in [[13.0, 0.08], [9.0, 0.12]]:
		_glyph(ci, icon, c, g, Color(0, 0, 0, layer[1] * a), layer[0])


static func _glyph(ci: CanvasItem, icon: int, c: Vector2, g: float, col: Color, o: float) -> void :
	var w =  maxf(2.0, g * 0.13) + o
	match icon:
		Icon.DENY:
			ci.draw_arc(c, g * 0.4, 0.0, TAU, 40, col, w, true)
			_line(ci, c + Vector2(-0.28, -0.28) * g, c + Vector2(0.28, 0.28) * g, col, w, o)
		Icon.LOCK:
			var top =  c.y - 0.02 * g
			var arc =  Vector2(c.x, top - 0.12 * g)
			ci.draw_arc(arc, 0.21 * g, PI, TAU, 18, col, w, true)
			_line(ci, arc + Vector2(-0.21 * g, 0.0), Vector2(c.x - 0.21 * g, top), col, w, 0.0)
			_line(ci, arc + Vector2(0.21 * g, 0.0), Vector2(c.x + 0.21 * g, top), col, w, 0.0)
			_rect(ci, Rect2(Vector2(c.x - 0.36 * g, top), Vector2(0.72 * g, 0.48 * g)), col, o)
			if o == 0.0:
				ci.draw_circle(Vector2(c.x, top + 0.22 * g), 0.07 * g, Color(SHADE, col.a))
		Icon.FULL:
			for i in 3:
				_rect(ci, Rect2(Vector2(c.x - 0.38 * g, c.y + (-0.4 + i * 0.3) * g), Vector2(0.76 * g, 0.2 * g)), col, o)
		Icon.EMPTY:
			var pts =  PackedVector2Array([Vector2(-0.2, 0.46), Vector2(-0.2, -0.08), Vector2(-0.15, -0.3), 
				Vector2(0.0, -0.5), Vector2(0.15, -0.3), Vector2(0.2, -0.08), Vector2(0.2, 0.46)])
			for i in pts.size():
				pts[i] = c + pts[i] * g
			_poly(ci, pts, col, o)
			if o == 0.0:
				ci.draw_line(c + Vector2(-0.2, -0.06) * g, c + Vector2(0.2, -0.06) * g, Color(SHADE, col.a), maxf(1.0, g * 0.06), true)
		Icon.WAIT:
			ci.draw_arc(c, g * 0.4, 0.0, TAU, 40, col, w, true)
			_line(ci, c, c + Vector2(0.0, -0.26 * g), col, w, o)
			_line(ci, c, c + Vector2(0.2 * g, 0.0), col, w, o)
		Icon.ON:
			_line(ci, c + Vector2(-0.36, 0.0) * g, c + Vector2(-0.1, 0.28) * g, col, w * 1.1, o)
			_line(ci, c + Vector2(-0.1, 0.28) * g, c + Vector2(0.38, -0.3) * g, col, w * 1.1, o)
			ci.draw_circle(c + Vector2(-0.1, 0.28) * g, w * 0.55, col)
		Icon.OFF:
			_line(ci, c + Vector2(-0.28, -0.28) * g, c + Vector2(0.28, 0.28) * g, col, w * 1.1, o)
			_line(ci, c + Vector2(-0.28, 0.28) * g, c + Vector2(0.28, -0.28) * g, col, w * 1.1, o)
		_:
			ci.draw_circle(c + Vector2(0.0, -0.32 * g), 0.09 * g + o * 0.5, col)
			_line(ci, c + Vector2(0.0, -0.1 * g), c + Vector2(0.0, 0.42 * g), col, w * 1.2, o)


static func _line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, o: float) -> void :
	var d =  (b - a).normalized() * o * 0.5
	ci.draw_line(a - d, b + d, col, w, true)


static func _rect(ci: CanvasItem, r: Rect2, col: Color, o: float) -> void :
	_poly(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col, o)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, o: float) -> void :
	ci.draw_colored_polygon(pts, col)
	if o > 0.0:
		var loop =  pts.duplicate()
		loop.append(pts[0])
		ci.draw_polyline(loop, col, o, true)
