extends Node3D
## Bejanjang Lok: jelajah kota. Angka mengikuti dev/game/src/world/main.js.
## Merakit komponen dan menyambungkan sinyalnya.
## Koordinat game (x, y) = 3D (x, tinggi, -y).

const Boot := preload("res://boot.gd")
const Player := preload("res://player.gd")
const Camera := preload("res://camera.gd")
const CityMap := preload("res://city_map.gd")
const Audio := preload("res://audio.gd")
const FpsLog := preload("res://fps_log.gd")
const Hud := preload("res://hud.gd")
const Online := preload("res://online.gd")
const Report := preload("res://report.gd")
const Terrain := preload("res://terrain.gd")
const Townsfolk := preload("res://townsfolk.gd")
const Options := preload("res://options.gd")
const Portal := preload("res://portal.gd")

const SETTINGS := "user://bejanjang_lok.cfg"
## Kualitas render: skala 3D, MSAA, ukuran bayangan (0 = mati), rumput.
## Tinggi = tampilan bawaan di project.godot.
const RENDER := {
	rendah = [0.6, Viewport.MSAA_DISABLED, 0, 0.0],
	sedang = [0.8, Viewport.MSAA_DISABLED, 1024, 0.5],
	tinggi = [1.0, Viewport.MSAA_2X, 2048, 1.0],
}

## Isi paket dari maps/<id>/map.json (ikut paket unduhan, bukan kode).
## Penjual (`sells`) diam di lapaknya, warga lain mondar-mandir.
var _data := Boot.meta()
var _city_id := Boot.map_id()
## Posisi terakhir disimpan per kota.
var _place := "tempat-" + _city_id
var _terrain := Terrain.new(_data)
var _townsfolk := Townsfolk.new(_data, _terrain)
var _player := Player.new(Vector2(_data.start[0], _data.start[1]), _terrain, _townsfolk)
var _city := CityMap.new()
var _cam := Camera.new()
var _audio := Audio.new()
var _sun := DirectionalLight3D.new()
var _grass := preload("res://rumput/taman.gd").new()
var _cfg := ConfigFile.new()
var _hud := Hud.new()
var _online := Online.new()
var _time := 0.0
var _render := "tinggi"
var _portal: Portal
var _sabo := false


func _ready() -> void:
	# Sama di Android (layar 60 Hz) dan iPhone 120 Hz.
	Engine.max_fps = 60
	_bind_wasd()
	get_tree().quit_on_go_back = false
	_setup_light()
	var map: Node3D = load(Boot.map_file("map.scn")).instantiate()
	_terrain.load_map(map)
	_city.setup(map, _terrain.shoreline())
	add_child(_city)
	_grass.position = Vector3(Terrain.PLAZA_CENTER.x,0.452,-Terrain.PLAZA_CENTER.y)
	add_child(_grass)
	_cfg.load(SETTINGS)
	_player.hero.pakai(Options.load_from(_cfg).gender)
	_restore()
	add_child(_townsfolk)
	add_child(_player)
	add_child(_online)
	_online.start(self)
	add_child(_cam)
	_setup_hud()
	add_child(_audio)
	_player.acted.connect(_audio.play)
	_set_sound(_cfg.get_value("suara", "aktif", true), false)
	_setup_settings()
	if _city_id == "sambas":
		_portal = Portal.new()
		add_child(_portal)
	_show_logo()
	if FpsLog.enabled():
		var fps := FpsLog.new()
		fps.city = _city
		add_child(fps)


func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	layer.add_child(_hud)
	add_child(layer)
	_hud.jump_pressed.connect(func():
		if _portal and _portal.terbuka():
			return
		_player.start_jump())
	_hud.sound_pressed.connect(func(): _set_sound(not _audio.on, true))
	for id: String in _hud.hints:
		_hud.hints[id] = not _cfg.get_value("petunjuk", id, false)
	_hud.hint_done.connect(func(id: String):
		_cfg.set_value("petunjuk", id, true)
		_cfg.save(SETTINGS))
	_hud.view_pressed.connect(_cam.turn)
	_hud.talk_pressed.connect(_townsfolk.talk)
	_hud.zoomed.connect(_cam.zoom_by)
	_hud.orbited.connect(_cam.orbit)
	_hud.chat_submitted.connect(_online.send_chat)
	_online.chat_received.connect(func(_id: String, nama: String, text: String): _hud.add_chat_line(nama, text))


func _setup_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.hex(0xb6e7eeff)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.hex(0xe6e6e8ff)
	env.ambient_light_energy = 0.62
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := _sun
	sun.light_color = Color.hex(0xfff3deff)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 170.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-55, 90, 28), Vector3.ZERO)


func _set_sound(on: bool, save: bool) -> void:
	_hud.sound_on = on
	_audio.set_on(on)
	if save:
		_cfg.set_value("suara", "aktif", on)
		_cfg.save(SETTINGS)


func _setup_settings() -> void:
	var panel := _hud.settings
	var options := Options.load_from(_cfg)
	for key: String in options:
		_set_option(key, options[key])
		panel.set_option(key, options[key])
	panel.changed.connect(func(key: String, value: Variant):
		_set_option(key, value)
		Options.store(_cfg, key, value)
		# Geser volume saat suara mati = nyalakan lagi, supaya terdengar.
		if key in ["musik", "sekitar"] and value > 0.0 and not _audio.on:
			_set_sound(true, true))
	panel.hints_reset.connect(func():
		for id: String in _hud.hints:
			_hud.hints[id] = true
			_cfg.set_value("petunjuk", id, false))
	var report := Report.new()
	add_child(report)
	panel.help.submitted.connect(func(text: String):
		panel.help.done(await report.send(Boot.api_base(), text, _report_context())))
	panel.closed.connect(func(): _cfg.save(SETTINGS))
	panel.exit_pressed.connect(_leave)


## Keadaan game saat laporan dikirim. Tanpa data pribadi.
func _report_context() -> String:
	return "kota=%s render=%s fps=%d/%d online=%s perangkat=%s os=%s gpu=%s" % [
		_city_id, _render, Engine.get_frames_per_second(), Engine.max_fps,
		"ya" if _online.live() else "tidak", OS.get_model_name(), OS.get_version(),
		RenderingServer.get_video_adapter_name()]


func _set_option(key: String, value: Variant) -> void:
	match key:
		"render": _set_render(value)
		"fps": Engine.max_fps = value
		"musik", "sekitar": _audio.set_volume(key, value)
		"getar": _player.vibrate = value
		"chat": _online.set_chat(value)
		"gender": _player.hero.pakai(str(value))


func _set_render(level: String) -> void:
	_render = level
	var r: Array = RENDER[level]
	var view := get_viewport()
	view.scaling_3d_scale = r[0]
	view.msaa_3d = r[1]
	_sun.shadow_enabled = r[2] > 0
	if r[2] > 0:
		RenderingServer.directional_shadow_atlas_set_size(r[2], true)
	_grass.mutu = r[3]


## Lanjut dari tempat terakhir. Dipanggil sebelum warga ada, jadi hanya
## peta yang menentukan apakah titik itu masih bisa dipijak.
func _restore() -> void:
	_player.restore(_cfg.get_value(_place, "posisi", false), float(_cfg.get_value(_place, "tinggi", 1.55)))
	_cam.restore(_player.pos, float(_cfg.get_value(_place, "zoom", 1.0)), float(_cfg.get_value(_place, "putar", int(_cfg.get_value(_place, "sudut", 0)) * PI / 2)))


func _save_place() -> void:
	if _sabo:
		return
	_cfg.set_value(_place, "posisi", _player.pos)
	_cfg.set_value(_place, "tinggi", _player.floor_y)
	_cfg.set_value(_place, "zoom", _cam.zoom_goal)
	_cfg.set_value(_place, "putar", _cam.angle())
	_cfg.save(SETTINGS)


func _leave() -> void:
	_save_place()
	Boot.leave(get_tree())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		# Tombol kembali menutup panel dulu, baru keluar dari game.
		if _portal and _portal.back():
			return
		if not _hud.back():
			_leave()
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready():
		_save_place()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready() and Boot.reopened():
		if _hud.settings.opened:
			_hud.settings.hide_panel()
		if Boot.map_id() == _city_id:
			if not _sabo:
				_online.start(self)
		else:
			get_tree().change_scene_to_file.call_deferred(Boot.SCENE)


## Logo menutupi patah-patah saat GPU menyiapkan shader pertama kali.
func _show_logo() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	_hud.input_locked = true
	var bg := ColorRect.new()
	bg.color = Color.hex(0xc0e8e6ff)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := TextureRect.new()
	logo.texture = load("res://baked/logo.png")
	logo.mouse_filter = Control.MOUSE_FILTER_STOP
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 90)
	bg.add_child(logo)
	layer.add_child(bg)
	add_child(layer)
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(bg, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		_hud.input_locked = false
		layer.queue_free()
	)


## Panah tetap jalan. WASD ditambah di posisi fisik, jadi QWERTY dan AZERTY sama.
func _bind_wasd() -> void:
	for pair in [["ui_up", KEY_W], ["ui_left", KEY_A], ["ui_down", KEY_S], ["ui_right", KEY_D]]:
		var key := InputEventKey.new()
		key.physical_keycode = pair[1]
		if not InputMap.action_has_event(pair[0], key):
			InputMap.action_add_event(pair[0], key)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") and not _hud.settings.opened and not (_portal and _portal.terbuka()):
		_player.start_jump()
	elif e.pressed and not e.echo and e.keycode == KEY_E and not _hud.busy() and not _sabo:
		_townsfolk.talk()


func _process(dt: float) -> void:
	var step := minf(dt, 0.083)
	_time += step
	if not _sabo:
		_townsfolk.tick(step, _time, _player.pos)
	_cam.smooth(step)
	if not (_portal and _portal.sibuk):
		var d := _hud.direction
		if d == Vector2.ZERO and not _hud.busy():
			d = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		var running := _hud.running or Input.is_key_pressed(KEY_SHIFT)
		_player.move(step, _cam.heading(d), running, _cam.zoom)
	var hero := _player.hero
	if not _sabo:
		_grass.ikuti(hero.position, _cam.zoom)
		_online.tick(step, _player.pos, hero.position.y, hero.rotation.y, _player.jump >= 0.0)
	_cam.follow(step, _player.pos, _player.visual_floor)
	_hud.view_spin = _cam.spin()
	# Selama logo tampil semua petak memakai varian lubang, supaya shader-nya
	# sudah siap dan tidak patah saat pertama kali dipakai.
	if not _sabo:
		_city.reveal(step, hero.position, _cam.back, _time < 0.5)
	# Bar chat tampil selama sesi online diminta. Kirim tetap menunggu soket hidup.
	_hud.set_chat_enabled(not _sabo and _online.chat_on and not Boot.relay_url().is_empty())
	if not _sabo:
		_tag_people()
		_player.say(_online.bubble(_online.self_id()))
	else:
		_hud.tags.clear()
		_player.say("")


## Sembunyikan Keraton, taruh pemain di gerbang area tujuan.
func pindah_area(ke_sabo: bool) -> void:
	if ke_sabo:
		_save_place()
		_online.stop()
		_hud.tags.clear()
	else:
		_online.start(self)
	_sabo = ke_sabo
	_city.visible = not ke_sabo
	_townsfolk.visible = not ke_sabo
	_grass.visible = not ke_sabo
	var at := _portal.balik + Vector2(0, -4) if ke_sabo else Portal.BARAT + Vector2(4, 0)
	var height := _portal.height(at) if ke_sabo else _terrain.ground(at, 0.6)
	_player.place(at, height, _portal if ke_sabo else null)
	_cam.snap(at)
	_cam.follow(0.0, at, height)


func _tag_people() -> void:
	_hud.tags.clear()
	var at := _player.hero.position
	var head := _cam.unproject_position(at + Vector3(0, 1.9, 0))
	var feet := _cam.unproject_position(at)
	_hud.hero_box = Rect2(head, feet - head).grow_individual(14, 4, 14, 4)
	_hud.listener = _townsfolk.listener()
	_hud.talking = _townsfolk.talking()
	for tag in _townsfolk.nearby(_player.pos):
		tag.at = _cam.unproject_position(tag.at)
		_hud.tags.append(tag)
