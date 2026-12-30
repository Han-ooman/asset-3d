extends RefCounted
## Komponen tampilan untuk panel pengaturan.

const Palette := preload("res://palette.gd")
const INK := Palette.INK
const CREAM := Palette.CREAM
const GOLD := Palette.GOLD
const MUTED := Color(Palette.CREAM, 0.62)
const LINE := Color(Palette.CREAM, 0.1)
const KNOB := 24

static var _bold: FontVariation


static func bold() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.7
	return _bold


static func box(color: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad + (4 if pad > 0 else 0)
	s.content_margin_right = s.content_margin_left
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


static func outlined(color: Color, radius: int, pad: int, edge := LINE) -> StyleBoxFlat:
	var s := box(color, radius, pad)
	s.border_color = edge
	s.set_border_width_all(1)
	return s


static func vbox(gap: int, expand := false) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	if expand:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func hbox(gap: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func label(text: String, px: int, color: Color, heavy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	if heavy:
		l.add_theme_font_override("font", bold())
	return l


static func button(text: String, size := Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func choice(b: Button, on: bool) -> void:
	var bg := GOLD if on else Color(CREAM, 0.08)
	b.add_theme_stylebox_override("normal", box(bg, 10, 6))
	b.add_theme_stylebox_override("hover", box(bg if on else Color(CREAM, 0.14), 10, 6))
	b.add_theme_stylebox_override("pressed", box(Color(GOLD, 0.8), 10, 6))
	b.add_theme_stylebox_override("disabled", box(Color(CREAM, 0.08), 10, 6))
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK if on else CREAM)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.4))


static func card(parent: Control, child: Control) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", outlined(Color(CREAM, 0.05), 10, 14))
	c.add_child(child)
	parent.add_child(c)
	return c


static func texts(title: String, note: String) -> VBoxContainer:
	var col := vbox(0, true)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(label(title, 15, CREAM, true))
	col.add_child(label(note, 13, MUTED))
	return col


## Kartu satu baris: judul dan keterangan di kiri, kontrol ditambah di kanan.
static func row(parent: Control, title: String, note: String) -> HBoxContainer:
	var r := hbox(6)
	r.add_child(texts(title, note))
	card(parent, r)
	return r


## Jalur digambar sendiri supaya ujungnya tepat di tengah tombol geser.
static func slider(parent: Control, top: int, stops := false) -> HSlider:
	var s := HSlider.new()
	s.max_value = top
	s.step = 1
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size.y = 36
	var none := StyleBoxEmpty.new()
	for state in ["slider", "grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(state, none)
	# Tombol bawaan transparan: hanya menentukan jarak geser.
	var knob := ImageTexture.create_from_image(Image.create_empty(KNOB, KNOB, false, Image.FORMAT_RGBA8))
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)
	s.draw.connect(_draw_slider.bind(s, stops))
	# Lebarkan supaya jalur lebih sejajar dengan teks di atasnya.
	var bleed := MarginContainer.new()
	bleed.add_theme_constant_override("margin_left", -KNOB / 4)
	bleed.add_theme_constant_override("margin_right", -KNOB / 4)
	bleed.add_child(s)
	parent.add_child(bleed)
	return s


static func _draw_slider(s: HSlider, stops: bool) -> void:
	var r := KNOB / 2.0
	var from := Vector2(r, s.size.y / 2)
	var to := Vector2(s.size.x - r, from.y)
	var at := from.lerp(to, s.ratio)
	_bar(s, from, to, Color(0.2, 0.27, 0.28))
	if at.x > from.x:
		_bar(s, from, at, GOLD)
	if stops:
		for i in int(s.max_value) + 1:
			s.draw_circle(from.lerp(to, i / s.max_value), 5, GOLD if i < s.value else Color(0.45, 0.5, 0.48), true, -1.0, true)
	s.draw_circle(at, r - 1, CREAM, true, -1.0, true)


static func _bar(on: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	on.draw_line(from, to, color, 6.0, true)
	on.draw_circle(from, 3, color, true, -1.0, true)
	on.draw_circle(to, 3, color, true, -1.0, true)


static func toggle(name: String) -> Button:
	var b := button("", Vector2(52, 32))
	b.toggle_mode = true
	b.button_pressed = true
	b.accessibility_name = name
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.toggled.connect(func(on: bool):
		var from: float = b.get_meta("slide", 0.0 if on else 1.0)
		var tween := b.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		b.set_meta("slide", from)
		tween.tween_method(func(v: float):
			b.set_meta("slide", v)
			b.queue_redraw(), from, 1.0 if on else 0.0, 0.16)
		tween.tween_callback(b.remove_meta.bind("slide")))
	b.draw.connect(func():
		# Di luar animasi, posisi mengikuti nilai sakelar.
		var v: float = b.get_meta("slide", 1.0 if b.button_pressed else 0.0)
		var left := Vector2(13, b.size.y / 2)
		var right := Vector2(b.size.x - 13, left.y)
		var track := Color(0.3, 0.36, 0.36).lerp(GOLD, v)
		b.draw_line(left, right, track, 24.0, true)
		b.draw_circle(left, 12, track, true, -1.0, true)
		b.draw_circle(right, 12, track, true, -1.0, true)
		b.draw_circle(left.lerp(right, v), 9, CREAM.lerp(INK, v), true, -1.0, true))
	return b
