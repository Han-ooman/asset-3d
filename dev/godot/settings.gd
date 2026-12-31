extends Control
## Panel pengaturan: tab Profil (bawaan), Video, Suara, Umum, dan Bantuan.
## Nilainya disimpan dan diterapkan main.gd.

## key: render (String), musik dan sekitar (0..1), fps (int), getar dan chat (bool), gender (String).
signal changed(key: String, value: Variant)
signal hints_reset
signal exit_pressed
signal closed

const Ui := preload("res://ui.gd")
const Options := preload("res://options.gd")
const Pemain := preload("res://pemain.gd")
const HelpForm := preload("res://help_form.gd")
const Palette := preload("res://palette.gd")
const SURFACE := Color(0.06, 0.15, 0.17)
const SIDE := Color(0.035, 0.095, 0.11)
## id -> [judul, keterangan]
const TABS := {
	profil = ["Profil", "Ringkasan perjalanan kamu."],
	video = ["Video", "Pilih Rendah kalau game terasa berat."],
	suara = ["Suara", "Atur suara yang kamu dengar di kota."],
	umum = ["Umum", "Atur kenyamanan selama bermain."],
	bantuan = ["Bantuan", "Ada yang tidak beres? Ceritakan ke kami."],
}
## ponytail: isi contoh sampai profil pemain dikirim dari aplikasi.
const PROFILE := { name = "Biak Sambas", title = "Penjelajah Sambas" }
const LEVELS := {
	rendah = ["Rendah", "Paling ringan, tanpa bayangan."],
	sedang = ["Sedang", "Seimbang untuk kebanyakan HP."],
	tinggi = ["Tinggi", "Paling tajam, bayangan penuh."],
}

var tab := "profil"
## True selama panel dipakai. Langsung false saat ditutup, walau animasinya masih jalan.
var opened := false
var help: HelpForm
var _tab_buttons := {}
## key pilihan -> kontrol. fps -> { nilai: Button }
var _controls := {}
var _pages := {}
var _stack: MarginContainer
var _level_note: Label
var _level_marks := {}
var _gender := Pemain.DEFAULT
var _percents := {}
var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _center: CenterContainer
var _outside := false
var _fade: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	_center = CenterContainer.new()
	_panel = PanelContainer.new()
	_title = Ui.label("", 20, Ui.CREAM, true)
	_subtitle = Ui.label("", 13, Ui.MUTED)
	help = HelpForm.new()
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.04, 0.05, 0.35)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	_center.mouse_filter = MOUSE_FILTER_IGNORE
	_center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_center)
	var frame := Ui.outlined(SURFACE, 12, 0, Color(Ui.CREAM, 0.14))
	frame.shadow_color = Color(0, 0, 0, 0.18)
	frame.shadow_size = 10
	frame.shadow_offset = Vector2(0, 4)
	_panel.custom_minimum_size = Vector2(720, 390)
	_panel.add_theme_stylebox_override("panel", frame)
	_center.add_child(_panel)

	var body := Ui.hbox(0)
	_panel.add_child(body)
	body.add_child(_build_side())

	var main := MarginContainer.new()
	main.size_flags_horizontal = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		main.add_theme_constant_override("margin_" + side, 20)
	body.add_child(main)
	var column := Ui.vbox(16)
	main.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var titles := Ui.vbox(2, true)
	titles.add_child(_title)
	titles.add_child(_subtitle)
	head.add_child(titles)
	head.add_child(_close_button())
	var rule := ColorRect.new()
	rule.color = Ui.LINE
	rule.custom_minimum_size.y = 1
	column.add_child(rule)
	_stack = MarginContainer.new()
	_stack.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(_stack)
	for id: String in TABS:
		var page := Ui.vbox(12)
		_stack.add_child(page)
		_pages[id] = page
	_build_profile(_pages.profil)
	_build_video(_pages.video)
	_volume_card(_pages.suara, "musik", "musik", "Volume musik", "Musik latar selama menjelajah.")
	_volume_card(_pages.suara, "sekitar", "suara", "Volume suara sekitar", "Kicau burung dan suasana kota.")
	_build_general(_pages.umum)
	Ui.card(_pages.bantuan, help)
	show_tab(tab)
	set_option("render", "tinggi")


func open() -> void:
	show_tab("profil")
	_outside = false
	opened = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	_animate(1.0)


func hide_panel() -> void:
	if not opened:
		return
	help.input.release_focus()
	opened = false
	mouse_filter = MOUSE_FILTER_IGNORE
	_animate(0.0)
	closed.emit()


## Panel muncul dan hilang dengan pudar dan sedikit membesar.
func _animate(to: float) -> void:
	if _fade:
		_fade.kill()
	if to > 0.0:
		modulate.a = 0.0
	_center.mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED if to > 0.0 else MOUSE_BEHAVIOR_DISABLED
	_panel.pivot_offset = _panel.size.max(_panel.custom_minimum_size) / 2
	_panel.scale = Vector2.ONE * (0.96 if to > 0.0 else 1.0)
	_fade = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fade.tween_property(self, "modulate:a", to, 0.16)
	_fade.tween_property(_panel, "scale", Vector2.ONE * (1.0 if to > 0.0 else 0.96), 0.16)
	if to == 0.0:
		_fade.chain().tween_callback(hide)


func show_tab(id: String) -> void:
	help.input.release_focus()
	tab = id
	_title.text = TABS[id][0]
	_subtitle.text = TABS[id][1]
	# Tinggi tetap sebesar halaman tertinggi, supaya panel tidak berubah saat pindah tab.
	var tallest := 0.0
	for page: Control in _pages.values():
		tallest = maxf(tallest, page.get_combined_minimum_size().y)
	_stack.custom_minimum_size.y = tallest
	for key: String in _pages:
		var on := key == id
		_pages[key].visible = on
		var b: Button = _tab_buttons[key]
		_paint_tab(b, Color(Ui.GOLD, 0.14) if on else Color(0, 0, 0, 0), Ui.GOLD if on else Ui.MUTED)
		b.get_child(0).queue_redraw()


func set_option(key: String, value: Variant) -> void:
	match key:
		"render":
			_controls.render.set_value_no_signal(LEVELS.keys().find(value))
			_level_note.text = LEVELS[value][1]
			for id: String in _level_marks:
				_level_marks[id].add_theme_color_override("font_color", Ui.GOLD if id == value else Ui.MUTED)
		"musik", "sekitar":
			var slider: HSlider = _controls[key]
			slider.set_value_no_signal(roundf(value * 100.0))
			_percents[key].text = "%d%%" % roundi(slider.value)
		"fps":
			for n: int in _controls.fps:
				Ui.choice(_controls.fps[n], n == value)
		"gender":
			_gender = str(value)
			for id: String in _controls.gender:
				var b: Button = _controls.gender[id]
				Ui.choice(b, id == value)
				_icon_button(b)
				b.get_child(0).queue_redraw()
		_:
			_controls[key].set_pressed_no_signal(value)


func _change(key: String, value: Variant) -> void:
	set_option(key, value)
	changed.emit(key, value)


## Ketuk di luar panel = tutup. Ditutup saat jari diangkat: klik mouse datang
## sebelum event sentuhnya, jadi tutup saat ditekan akan meneruskan sentuhan
## ke tombol game di bawahnya.
func _gui_input(e: InputEvent) -> void:
	if not opened:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_outside = not _panel.get_global_rect().has_point(e.global_position)
		elif _outside:
			hide_panel()


## Angkat panel supaya kolom laporan tidak tertutup papan ketik.
func _process(_dt: float) -> void:
	if not visible:
		return
	var lift := 0.0
	if help.input.has_focus() and OS.has_feature("mobile"):
		var screen := float(DisplayServer.window_get_size().y)
		var kb := DisplayServer.virtual_keyboard_get_height() * size.y / maxf(screen, 1.0)
		var bottom := help.input.get_global_rect().end.y - _center.position.y
		lift = maxf(0.0, bottom + 8.0 - (size.y - kb)) if kb > 0.0 else 0.0
	_center.position.y = -lift


func _build_side() -> Control:
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 176
	var s := Ui.box(SIDE, 12, 12)
	s.corner_radius_top_right = 0
	s.corner_radius_bottom_right = 0
	s.border_color = Ui.LINE
	s.border_width_right = 1
	s.content_margin_top = 20
	side.add_theme_stylebox_override("panel", s)
	var column := Ui.vbox(4)
	side.add_child(column)
	var brand := MarginContainer.new()
	brand.add_theme_constant_override("margin_left", 10)
	brand.add_theme_constant_override("margin_bottom", 14)
	brand.add_child(Ui.label("Pengaturan", 16, Ui.CREAM, true))
	column.add_child(brand)
	for id: String in TABS:
		var b := Ui.button(TABS[id][0], Vector2(0, 42))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(show_tab.bind(id))
		var icon := Control.new()
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		icon.draw.connect(func(): _icon(icon, id, Vector2(20, icon.size.y / 2), Ui.GOLD if tab == id else Ui.MUTED))
		b.add_child(icon)
		column.add_child(b)
		_tab_buttons[id] = b
	return side


func _build_profile(page: VBoxContainer) -> void:
	var row := Ui.hbox(14)
	Ui.card(page, row)
	var avatar := Control.new()
	avatar.custom_minimum_size = Vector2(60, 60)
	avatar.draw.connect(func():
		var c := avatar.size / 2
		avatar.draw_circle(c, 30, Ui.GOLD, true, -1.0, true)
		avatar.draw_circle(c, 27, Color(0.08, 0.24, 0.26), true, -1.0, true)
		avatar.draw_string(Ui.bold(), Vector2(0, c.y + 9), PROFILE.name.left(1), HORIZONTAL_ALIGNMENT_CENTER, avatar.size.x, 26, Ui.GOLD))
	row.add_child(avatar)
	var who := Ui.vbox(2, true)
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_child(Ui.label(PROFILE.name, 18, Ui.CREAM, true))
	who.add_child(Ui.label(PROFILE.title, 13, Ui.MUTED))
	row.add_child(who)
	var badge := PanelContainer.new()
	badge.size_flags_vertical = SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", Ui.box(Color(Ui.GOLD, 0.14), 8, 4))
	badge.add_child(Ui.label("Contoh", 12, Ui.GOLD, true))
	row.add_child(badge)

	var stats := Ui.hbox(12)
	page.add_child(stats)
	for pair in [["1", "Kota dijelajahi"], ["12 menit", "Waktu bermain"]]:
		var col := Ui.vbox(2)
		col.add_child(Ui.label(pair[0], 20, Ui.CREAM, true))
		col.add_child(Ui.label(pair[1], 13, Ui.MUTED))
		Ui.card(stats, col).size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_child(Ui.label("Ini masih contoh. Profil kamu menyusul.", 13, Ui.MUTED))
	var gender_row := Ui.row(page, "Karakter", "Pilih tokoh yang kamu pakai di kota.")
	_controls.gender = {}
	for id: String in Pemain.IDS:
		var b := Ui.button("", Vector2(36, 36))
		b.accessibility_name = Pemain.LABEL[id]
		b.pressed.connect(_change.bind("gender", id))
		var icon := Control.new()
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		icon.draw.connect(func():
			_icon(icon, id, icon.size / 2, Ui.INK if _gender == id else Ui.MUTED))
		b.add_child(icon)
		gender_row.add_child(b)
		_controls.gender[id] = b
	set_option("gender", Pemain.DEFAULT)
	var leave := Ui.button("Keluar", Vector2(84, 36))
	Ui.choice(leave, false)
	leave.pressed.connect(exit_pressed.emit)
	Ui.row(page, "Keluar dari game", "Posisi terakhir kamu tetap tersimpan.").add_child(leave)


func _build_video(page: VBoxContainer) -> void:
	var col := Ui.vbox(8)
	Ui.card(page, col)
	var key := Ui.texts("Kualitas render", "")
	_level_note = key.get_child(1)
	col.add_child(key)
	var level := Ui.slider(col, LEVELS.size() - 1, true)
	level.accessibility_name = "Kualitas render"
	level.value_changed.connect(func(v: float): _change("render", LEVELS.keys()[int(v)]))
	_controls.render = level
	var marks := HBoxContainer.new()
	col.add_child(marks)
	var align := [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT]
	for id: String in LEVELS:
		var mark := Ui.label(LEVELS[id][0], 13, Ui.MUTED)
		mark.size_flags_horizontal = SIZE_EXPAND_FILL
		mark.horizontal_alignment = align[_level_marks.size()]
		marks.add_child(mark)
		_level_marks[id] = mark
	var row := Ui.row(page, "Batas FPS", "30 FPS lebih hemat baterai.")
	_controls.fps = {}
	for n: int in Options.FPS_LIMITS:
		var b := Ui.button(str(n), Vector2(64, 36))
		b.pressed.connect(_change.bind("fps", n))
		row.add_child(b)
		_controls.fps[n] = b
	set_option("fps", 60)


func _volume_card(page: VBoxContainer, key: String, glyph: String, title: String, note: String) -> void:
	var col := Ui.vbox(4)
	Ui.card(page, col)
	var row := Ui.hbox(12)
	col.add_child(row)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(36, 36)
	icon.draw.connect(func():
		icon.draw_circle(icon.size / 2, 18, Color(Ui.GOLD, 0.14), true, -1.0, true)
		_icon(icon, glyph, icon.size / 2, Ui.GOLD))
	row.add_child(icon)
	row.add_child(Ui.texts(title, note))
	var value := Ui.label("", 15, Ui.GOLD, true)
	value.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(value)
	_percents[key] = value
	var slider := Ui.slider(col, 100)
	slider.accessibility_name = title
	slider.value_changed.connect(func(v: float): _change(key, v / 100.0))
	_controls[key] = slider
	set_option(key, 1.0)


func _build_general(page: VBoxContainer) -> void:
	for item in [["getar", "Getaran", "HP bergetar saat kamu melompat."], ["chat", "Chat", "Tampilkan chat dari pemain lain."]]:
		var key: String = item[0]
		var b := Ui.toggle(item[1])
		b.toggled.connect(func(on: bool): changed.emit(key, on))
		Ui.row(page, item[1], item[2]).add_child(b)
		_controls[key] = b
	var hints_button := Ui.button("Ulangi", Vector2(84, 36))
	Ui.choice(hints_button, false)
	hints_button.pressed.connect(func():
		hints_reset.emit()
		hide_panel())
	Ui.row(page, "Petunjuk", "Tampilkan lagi cara jalan, lari, dan atur kamera.").add_child(hints_button)


func _close_button() -> Button:
	var b := Ui.button("", Vector2(36, 36))
	b.size_flags_vertical = SIZE_SHRINK_BEGIN
	b.accessibility_name = "Tutup"
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.CREAM, 0.08), 10, 0))
	b.add_theme_stylebox_override("hover", Ui.box(Color(Ui.CREAM, 0.14), 10, 0))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.CREAM, 0.2), 10, 0))
	b.draw.connect(func():
		var c := b.size / 2
		b.draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), Ui.CREAM, 2.0, true)
		b.draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), Ui.CREAM, 2.0, true))
	b.pressed.connect(hide_panel)
	return b


## Tombol ikon gender: pilihan emas, tanpa margin yang memotong gambar.
func _icon_button(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var src := b.get_theme_stylebox(state)
		if src is StyleBoxFlat:
			var copy: StyleBoxFlat = src.duplicate()
			copy.content_margin_left = 0
			copy.content_margin_right = 0
			copy.content_margin_top = 0
			copy.content_margin_bottom = 0
			b.add_theme_stylebox_override(state, copy)


## Tombol tab di sisi kiri. Ruang kiri untuk ikon.
func _paint_tab(b: Button, bg: Color, fg: Color) -> void:
	for state in ["normal", "hover", "pressed"]:
		var s := Ui.box(bg if state == "normal" or bg.a > 0.0 else Color(Ui.CREAM, 0.06), 10, 8)
		s.content_margin_left = 40
		b.add_theme_stylebox_override(state, s)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, fg)


func _icon(on: CanvasItem, id: String, c: Vector2, color: Color) -> void:
	match id:
		"profil":
			on.draw_circle(c + Vector2(0, -4), 3.8, color, true, -1.0, true)
			on.draw_arc(c + Vector2(0, 8), 6.5, PI, TAU, 16, color, 2.6, true)
		"male":
			var hub := c + Vector2(-2, 2)
			var aim := Vector2(1, -1).normalized()
			on.draw_arc(hub, 5.0, 0, TAU, 28, color, 2.0, true)
			var tip := hub + aim * 11.0
			on.draw_line(hub + aim * 5.0, tip, color, 2.0, true)
			on.draw_line(tip, tip + Vector2(-4.4, 0.6), color, 2.0, true)
			on.draw_line(tip, tip + Vector2(-0.6, 4.4), color, 2.0, true)
		"female":
			var ring := c + Vector2(0, -3.5)
			on.draw_arc(ring, 5.0, 0, TAU, 28, color, 2.0, true)
			on.draw_line(ring + Vector2(0, 5), ring + Vector2(0, 11), color, 2.0, true)
			on.draw_line(c + Vector2(-4.2, 4.2), c + Vector2(4.2, 4.2), color, 2.0, true)
		"video":
			on.draw_rect(Rect2(c + Vector2(-8, -6), Vector2(16, 11)), color, false, 2.0)
			on.draw_line(c + Vector2(-4, 8), c + Vector2(4, 8), color, 2.0, true)
		"suara":
			Palette.speaker(on, c, color, 0.6)
		"umum":
			for i in 3:
				var y := c.y - 6 + i * 6
				on.draw_line(Vector2(c.x - 8, y), Vector2(c.x + 8, y), color, 2.0, true)
				on.draw_circle(Vector2(c.x + (-3 if i % 2 == 0 else 3), y), 2.8, color, true, -1.0, true)
		"bantuan":
			on.draw_arc(c, 8, 0, TAU, 24, color, 2.0, true)
			on.draw_string(Ui.bold(), c + Vector2(-8, 4.5), "?", HORIZONTAL_ALIGNMENT_CENTER, 16, 12, color)
		"musik":
			on.draw_circle(c + Vector2(-3, 5), 3.5, color, true, -1.0, true)
			on.draw_line(c + Vector2(0, 5), c + Vector2(0, -7), color, 2.2, true)
			on.draw_line(c + Vector2(0, -7), c + Vector2(6, -4), color, 2.6, true)
