extends Control
## Kontrol layar: separuh kiri untuk berjalan, separuh kanan untuk zoom dan
## memutar kamera, plus tombol lompat, suara, sudut pandang, dan chat.

signal jump_pressed
signal sound_pressed
signal view_pressed
signal talk_pressed
## Pengali zoom sejak event terakhir. Lebih dari 1 = mendekat.
signal zoomed(factor: float)
## Putaran kamera dalam radian.
signal orbited(angle: float)
signal hint_done(id: String)
signal chat_submitted(text: String)

const Palette := preload("res://palette.gd")
const Ui := preload("res://ui.gd")
const INK := Color(Palette.INK, 0.72)
const CREAM := Palette.CREAM
const GOLD := Palette.GOLD
const STICK := 62.0
const TRAVEL := 42.0
## Dorong melewati lingkaran = lari. Berhenti lari saat ditarik ke dalam lagi.
const RUN_ON := 72.0
const RUN_OFF := 58.0
## Tarikan penuh saat lari. Di ambang lari kecepatannya masih dekat jalan.
const RUN_FULL := 96.0
## 2.65 / 5.0: lari baru nyambung dari jalan penuh.
const RUN_START := 0.53
## Geser satu jari: 260 satuan kanvas = seluruh rentang zoom.
const SLIDE := 0.005
const SLIDE_START := 10.0
## Radian per satuan geser mendatar.
const ORBIT := 0.008
## Lama animasi tombol lompat dalam detik.
const JUMP_FX := 0.45
## Lama efek ketuk bar karakter dalam detik.
const PROFILE_FX := 0.3

## Arah seret, sudah dinormalkan. Nol = diam.
var direction := Vector2.ZERO
var running := false
var sound_on := true
## Putaran kamera dari sudut bawaan. Jarum kompas ikut nilai ini.
var view_spin := 0.0
## [{at: Vector2, name: String, line: String}] - diisi main.gd tiap frame.
var tags: Array[Dictionary] = []
## Kotak pemain di layar, supaya balon ucapan tidak menutupinya.
var hero_box := Rect2()
## Nama warga yang bisa disapa. Kosong = tombol sapa disembunyikan.
var listener := ""
var talking := false

## Petunjuk yang belum pernah dicoba. Diisi main.gd dari pengaturan.
var hints := { jalan = false, lari = false, zoom = false }

var _finger := -1
var _origin := Vector2.ZERO
var _drag := Vector2.ZERO
## Jari di separuh kanan (paling banyak dua): indeks -> posisi terakhir.
var _zoomers := {}
var _sliding := false
var _orbiting := false
var _held := {}
## Detik sejak tombol lompat ditekan.
var _jump_fx := JUMP_FX
## Detik sejak bar karakter diketuk.
var _profile_fx := PROFILE_FX
var _tag_box := StyleBoxFlat.new()
var _font := ThemeDB.fallback_font
## True selama logo pembuka: tap tidak boleh menggerakkan atau membuka chat.
var input_locked := false
var _chat_on := false
var _chat_open := false
var _chat_peek_until := 0.0
var _chat_log: Label
var _chat_peek: Label
var _chat_input: LineEdit
var _chat_send: Button
var _chat_lines: PackedStringArray = []
var _chat_box := StyleBoxFlat.new()
var _profile_box := StyleBoxFlat.new()
var settings := preload("res://settings.gd").new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_tag_box.set_corner_radius_all(12)
	_chat_box.set_corner_radius_all(12)
	_chat_box.bg_color = Color(INK, 0.88)
	_profile_box.set_corner_radius_all(26)
	_profile_box.bg_color = INK
	_profile_box.border_color = Color(CREAM, 0.5)
	_profile_box.set_border_width_all(2)
	_build_chat()
	add_child(settings)


func set_chat_enabled(on: bool) -> void:
	_chat_on = on
	if not on:
		_chat_open = false
		_chat_peek_until = 0.0
		if _chat_input:
			_chat_input.release_focus()
	_sync_chat_visible()


## Tutup panel yang sedang terbuka. `false` = tidak ada yang terbuka.
func back() -> bool:
	if settings.opened:
		settings.hide_panel()
	elif _chat_open:
		_toggle_chat()
	else:
		return false
	return true


func typing() -> bool:
	return _chat_input != null and _chat_input.has_focus()


## Papan ketik tidak boleh menggerakkan pemain selama mengetik atau mengatur.
func busy() -> bool:
	return typing() or settings.opened


func add_chat_line(nama: String, text: String) -> void:
	_chat_lines.append("%s: %s" % [nama, text])
	while _chat_lines.size() > 5:
		_chat_lines.remove_at(0)
	if _chat_log:
		_chat_log.text = "\n".join(_chat_lines)
	if _chat_peek:
		_chat_peek.text = _chat_lines[_chat_lines.size() - 1]
	if _chat_on and not _chat_open:
		_chat_peek_until = Time.get_ticks_msec() / 1000.0 + 4.0
	_sync_chat_visible()


func _build_chat() -> void:
	_chat_log = Label.new()
	_chat_log.mouse_filter = MOUSE_FILTER_IGNORE
	_chat_log.add_theme_color_override("font_color", CREAM)
	_chat_log.add_theme_font_size_override("font_size", 14)
	_chat_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_peek = Label.new()
	_chat_peek.mouse_filter = MOUSE_FILTER_IGNORE
	_chat_peek.add_theme_color_override("font_color", CREAM)
	_chat_peek.add_theme_font_size_override("font_size", 13)
	_chat_peek.clip_text = true
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Tulis pesan..."
	_chat_input.max_length = 120
	_chat_input.mouse_filter = MOUSE_FILTER_STOP
	_chat_send = Button.new()
	_chat_send.text = "Kirim"
	_chat_send.mouse_filter = MOUSE_FILTER_STOP
	_chat_send.pressed.connect(_submit_chat)
	_chat_input.text_submitted.connect(func(_t): _submit_chat())
	add_child(_chat_log)
	add_child(_chat_peek)
	add_child(_chat_input)
	add_child(_chat_send)
	set_chat_enabled(false)


func _toggle_chat() -> void:
	if not _chat_on:
		return
	_chat_open = not _chat_open
	_chat_peek_until = 0.0
	if not _chat_open and _chat_input:
		_chat_input.release_focus()
	_sync_chat_visible()


func _sync_chat_visible() -> void:
	var panel := _chat_on and _chat_open
	var peek := _chat_on and not _chat_open and not settings.opened and _chat_peek_until > Time.get_ticks_msec() / 1000.0
	if _chat_log:
		_chat_log.visible = panel
		_chat_input.visible = panel
		_chat_send.visible = panel
		_chat_peek.visible = peek


func _submit_chat() -> void:
	if not _chat_on:
		return
	var text := _chat_input.text.strip_edges()
	_chat_input.clear()
	_chat_input.release_focus()
	if text.is_empty():
		return
	chat_submitted.emit(text)


func _chat_btn() -> Vector2:
	var s := _safe()
	# Kiri, di bawah bar karakter, di atas zona jempol jalan.
	return Vector2(s.position.x + 48, s.position.y + 118)


func _chat_panel() -> Rect2:
	var s := _safe()
	var kb := float(DisplayServer.virtual_keyboard_get_height())
	var w := minf(300.0, s.size.x * 0.42)
	var h := 148.0
	var top := _chat_btn().y + 40.0
	if kb > 0.0:
		top = minf(top, s.end.y - kb - h - 12.0)
	return Rect2(s.position.x + 12, top, w, h)


func _layout_chat() -> void:
	if _chat_input == null:
		return
	_sync_chat_visible()
	var panel := _chat_panel()
	_chat_log.position = panel.position + Vector2(12, 8)
	_chat_log.size = Vector2(panel.size.x - 24, 88)
	_chat_send.position = Vector2(panel.end.x - 80, panel.end.y - 44)
	_chat_send.size = Vector2(68, 32)
	_chat_input.position = Vector2(panel.position.x + 12, panel.end.y - 44)
	_chat_input.size = Vector2(maxf(80.0, _chat_send.position.x - _chat_input.position.x - 8), 32)
	var btn := _chat_btn()
	_chat_peek.position = Vector2(btn.x + 40, btn.y - 14)
	_chat_peek.size = Vector2(minf(220.0, _safe().size.x * 0.36), 28)


func _process(dt: float) -> void:
	_jump_fx = minf(JUMP_FX, _jump_fx + dt)
	_profile_fx = minf(PROFILE_FX, _profile_fx + dt)
	_layout_chat()
	queue_redraw()


## Area bebas poni dan sudut layar, dalam satuan kanvas.
func _safe() -> Rect2:
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if not OS.has_feature("mobile") or safe.size.x <= 0.0 or screen.x <= 0.0:
		return Rect2(Vector2.ZERO, size)
	var k := size / screen
	return Rect2(safe.position * k, safe.size * k).intersection(Rect2(Vector2.ZERO, size))


func _buttons() -> Dictionary:
	var s := _safe()
	var buttons := {
		jump = [Vector2(s.end.x - 96, s.end.y - 92), 54.0],
		sound = [Vector2(s.end.x - 54, s.position.y + 50), 33.0],
		view = [Vector2(s.end.x - 54, s.position.y + 126), 33.0],
	}
	if _chat_on:
		buttons["chat"] = [_chat_btn(), 28.0]
	return buttons


## Bar karakter di pojok kiri atas. Ketuk untuk membuka profil.
func _profile_rect() -> Rect2:
	var s := _safe()
	return Rect2(s.position.x + 20, s.position.y + 24, 196, 52)


## Tombol sapa di atas tombol lompat, dekat jempol kanan.
func _talk_rect() -> Rect2:
	var s := _safe()
	var width := Ui.bold().get_string_size(_talk_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 62
	return Rect2(s.end.x - 42 - width, s.end.y - 210, width, 44)


func _talk_label() -> String:
	return "Tutup" if talking else listener


func _input(e: InputEvent) -> void:
	if input_locked or settings.opened:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_press(e.index, e.position)
		else:
			_release(e.index)
	elif e is InputEventScreenDrag:
		if e.index == _finger:
			_walk_with(e.position - _origin)
		elif _zoomers.has(e.index):
			_zoom_with(e.index, e.position)
	if typing():
		direction = Vector2.ZERO
		return
	direction = Vector2.ZERO
	if _drag.length() > 6.0:
		# Geser sedikit = jalan pelan, penuh sebelum batas supaya tidak melelahkan.
		# Lari: tarikan lebih jauh menaikkan laju dari jalan penuh ke lari penuh.
		var pace := clampf(remap(_drag.length(), RUN_ON, RUN_FULL, RUN_START, 1.0), RUN_START, 1.0) if running else clampf(remap(_drag.length(), 6.0, 30.0, 0.42, 1.0), 0.42, 1.0)
		direction = _drag.normalized() * pace


func _press(index: int, at: Vector2) -> void:
	if typing():
		return
	var buttons := _buttons()
	for id: String in buttons:
		if at.distance_to(buttons[id][0]) < buttons[id][1] + 8.0:
			_held[index] = id
			match id:
				"jump":
					_jump_fx = 0.0
					jump_pressed.emit()
				"sound": sound_pressed.emit()
				"view": view_pressed.emit()
				"chat": _toggle_chat()
			return
	if listener != "" and _talk_rect().grow(6).has_point(at):
		_held[index] = "talk"
		talk_pressed.emit()
		return
	if _profile_rect().grow(4).has_point(at):
		_held[index] = "profile"
		_profile_fx = 0.0
		return
	if _chat_on and _chat_open:
		if _chat_input.get_rect().has_point(at) or _chat_send.get_rect().has_point(at):
			return
		if _chat_panel().has_point(at):
			return
		_toggle_chat()
		return
	if at.x < size.x / 2.0:
		if _finger < 0:
			_finger = index
			_origin = at
			_drag = Vector2.ZERO
	elif _zoomers.size() < 2:
		_zoomers[index] = at
		_sliding = false


func _open_settings() -> void:
	if _chat_open:
		_toggle_chat()
	_release_input()
	settings.open()


func _walk_with(pull: Vector2) -> void:
	running = pull.length() > (RUN_OFF if running else RUN_ON)
	_drag = pull.limit_length(RUN_FULL if running else TRAVEL)
	if running:
		_tried("lari")
	if _drag.length() > 6.0:
		_tried("jalan")


func _release(index: int) -> void:
	var held: String = _held.get(index, "")
	_held.erase(index)
	# Dibuka saat jari diangkat supaya efek tekannya sempat terlihat.
	if held == "profile":
		_open_settings()
		return
	if index == _finger:
		_finger = -1
		_drag = Vector2.ZERO
		running = false
	elif _zoomers.erase(index):
		_sliding = false


## Dua jari = cubit. Satu jari = geser naik mendekat, turun menjauh, dan
## geser mendatar memutar kamera. Arah dikunci di awal geseran.
func _zoom_with(index: int, at: Vector2) -> void:
	var from: Vector2 = _zoomers[index]
	if _zoomers.size() == 2 or _sliding:
		_tried("zoom")
	if _zoomers.size() == 2:
		var before := _gap()
		_zoomers[index] = at
		zoomed.emit(_gap() / before)
	elif _sliding:
		_zoomers[index] = at
		if _orbiting:
			orbited.emit((at.x - from.x) * ORBIT)
		else:
			zoomed.emit(exp((from.y - at.y) * SLIDE))
	elif from.distance_to(at) > SLIDE_START:
		_zoomers[index] = at
		_sliding = true
		_orbiting = absf(at.x - from.x) > absf(at.y - from.y)


func _tried(id: String) -> void:
	if hints[id]:
		hints[id] = false
		hint_done.emit(id)


func _gap() -> float:
	var at := _zoomers.values()
	return maxf(1.0, at[0].distance_to(at[1]))


func _notification(what: int) -> void:
	# Jari yang diangkat saat aplikasi di latar tidak mengirim event lepas.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_input()


func _release_input() -> void:
	_finger = -1
	_zoomers.clear()
	_drag = Vector2.ZERO
	running = false
	direction = Vector2.ZERO
	_held.clear()


func _draw() -> void:
	for tag in tags:
		_draw_tag(tag)
	if not input_locked and not _chat_open:
		_draw_hint("jalan", "Geser untuk jalan", 0.25)
		if not hints.jalan:
			_draw_hint("lari", "Dorong lebih jauh untuk lari", 0.25)
		_draw_hint("zoom", "Geser untuk zoom atau putar kamera", 0.7)
	if _chat_on and _chat_open:
		draw_style_box(_chat_box, _chat_panel())
	elif _chat_peek.visible:
		var peek := Rect2(_chat_peek.position - Vector2(8, 4), _chat_peek.size + Vector2(16, 8))
		draw_style_box(_chat_box, peek)
	if _finger >= 0:
		draw_circle(_origin, STICK, Color(INK, 0.34), true, -1.0, true)
		# Alas gelap supaya lingkaran tetap terbaca di atas lantai krem.
		draw_arc(_origin, STICK, 0, TAU, 48, INK, 9.0 if running else 6.0, true)
		draw_arc(_origin, STICK, 0, TAU, 48, GOLD if running else Color(CREAM, 0.75), 5.0 if running else 3.0, true)
		draw_circle(_origin + _drag, 26.0, CREAM, true, -1.0, true)
	_draw_profile()
	if listener != "":
		_draw_talk()
	var buttons := _buttons()
	for id: String in buttons:
		var at: Vector2 = buttons[id][0]
		var down: bool = _held.values().has(id)
		var r: float = buttons[id][1] * (0.93 if down else 1.0)
		if id == "jump" and _jump_fx < JUMP_FX:
			var u := _jump_fx / JUMP_FX
			# Mengempis lalu memantul sedikit melewati ukuran semula.
			r = buttons[id][1] * (1.0 - 0.12 * cos(u * PI * 1.5) * (1.0 - u))
			draw_arc(at, buttons[id][1] + 26.0 * ease(u, 0.4), 0, TAU, 48, Color(CREAM, 0.9 * (1.0 - u)), 5.0, true)
		draw_circle(at, r, GOLD if id == "jump" else INK, true, -1.0, true)
		draw_arc(at, r, 0, TAU, 48, Color(CREAM, 0.85), 3.0, true)
		match id:
			"jump": _chevrons(at)
			"sound": Palette.speaker(self, at, CREAM, 1.0, not sound_on)
			"chat": _bubble(at)
			"view": _compass_icon(at)


func _draw_talk() -> void:
	var box := _talk_rect()
	if _held.values().has("talk"):
		box = box.grow(-2)
	_tag_box.bg_color = Color(INK, 0.86) if talking else GOLD
	draw_style_box(_tag_box, box)
	var ink := CREAM if talking else Color(0.04, 0.22, 0.24)
	var mid := box.position + Vector2(22, box.size.y / 2)
	draw_circle(mid + Vector2(0, -1), 7.0, ink, true, -1.0, true)
	draw_colored_polygon([mid + Vector2(-5, 3), mid + Vector2(-1, 3), mid + Vector2(-6, 9)], ink)
	draw_string(Ui.bold(), box.position + Vector2(40, box.size.y / 2 + 6), _talk_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)


func _draw_profile() -> void:
	var box := _profile_rect()
	var profile: Dictionary = settings.PROFILE
	var down: bool = _held.values().has("profile")
	var glow := 1.0 if down else 1.0 - _profile_fx / PROFILE_FX
	_profile_box.bg_color = INK.lerp(Color(0.16, 0.36, 0.38, 0.95), glow)
	_profile_box.border_color = Color(CREAM, 0.5).lerp(GOLD, glow)
	# Mengecil sedikit dari tengah saat ditekan.
	var k := 1.0 - 0.06 * glow
	var c := box.get_center()
	draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))
	draw_style_box(_profile_box, box)
	var face := box.position + Vector2(26, 26)
	draw_circle(face, 21, GOLD, true, -1.0, true)
	draw_circle(face, 18.5, Color(0.08, 0.24, 0.26), true, -1.0, true)
	draw_string(Ui.bold(), face + Vector2(-20, 7), profile.name.left(1), HORIZONTAL_ALIGNMENT_CENTER, 40, 19, GOLD)
	draw_string(Ui.bold(), box.position + Vector2(56, 23), profile.name, HORIZONTAL_ALIGNMENT_LEFT, 128, 15, CREAM)
	draw_string(_font, box.position + Vector2(56, 40), profile.title, HORIZONTAL_ALIGNMENT_LEFT, 128, 12, Color(CREAM, 0.65))
	draw_set_transform(Vector2.ZERO)


func _chevrons(at: Vector2) -> void:
	for y in [-9.0, 9.0]:
		# Panah atas melompat lebih dulu, panah bawah menyusul.
		var u := clampf((_jump_fx - (0.0 if y < 0.0 else 0.05)) / 0.32, 0.0, 1.0)
		var lift := -8.0 * sin(u * PI)
		var wide := 17.0 - 3.0 * sin(u * PI)
		draw_polyline([at + Vector2(-wide, y + 8 + lift), at + Vector2(0, y - 8 + lift), at + Vector2(wide, y + 8 + lift)],
			Color(0.04, 0.22, 0.24), 6.0, true)


## Jarum kompas untuk tombol putar sudut pandang. Lingkaran tombol sudah jadi cincin.
func _compass_icon(at: Vector2) -> void:
	draw_set_transform(at, view_spin, Vector2.ONE)
	draw_colored_polygon([Vector2(0, -18), Vector2(6.0, 0), Vector2(-6.0, 0)], GOLD)
	draw_colored_polygon([Vector2(0, 18), Vector2(6.0, 0), Vector2(-6.0, 0)], Color(CREAM, 0.55))
	draw_circle(Vector2.ZERO, 2.6, CREAM, true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _bubble(at: Vector2) -> void:
	draw_circle(at + Vector2(0, -2), 9.0, CREAM, true, -1.0, true)
	draw_colored_polygon([
		at + Vector2(-6, 4), at + Vector2(-1, 4), at + Vector2(-8, 12),
	], CREAM)
	if _chat_peek.visible:
		draw_circle(at + Vector2(16, -16), 5.0, GOLD, true, -1.0, true)


func _draw_hint(id: String, text: String, across: float) -> void:
	if not hints[id]:
		return
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var box := Rect2(size.x * across - width / 2 - 16, _safe().end.y - 76, width + 32, 36)
	_tag_box.bg_color = Color(INK, 0.86)
	draw_style_box(_tag_box, box)
	draw_string(_font, box.position + Vector2(16, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)


func _draw_tag(tag: Dictionary) -> void:
	var line: String = tag.line
	var talking := line != ""
	var title: String = tag.name
	var width := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	if talking:
		width = maxf(width, _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
	var box := Rect2(0, 0, width + 22, 50 if talking else 26)
	box.position = tag.at - Vector2(box.size.x / 2, box.size.y)
	if box.intersects(hero_box):
		box.position.y = hero_box.position.y - box.size.y
	# Label di balik tombol tidak terbaca dan bikin ramai.
	if box.intersects(_profile_rect()) or (listener != "" and box.intersects(_talk_rect())):
		return
	for b: Array in _buttons().values():
		if b[0].clamp(box.position, box.end).distance_to(b[0]) < b[1]:
			return
	_tag_box.bg_color = Color(CREAM, 0.96) if talking else Color(0.553, 0.267, 0.145, 0.92)
	draw_style_box(_tag_box, box)
	draw_string(_font, box.position + Vector2(11, 19), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color(0.553, 0.267, 0.145) if talking else CREAM)
	if talking:
		draw_string(_font, box.position + Vector2(11, 40), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.04, 0.16, 0.18))
