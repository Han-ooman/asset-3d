extends SceneTree
## Buka pengaturan lewat sentuhan, ganti tab, kualitas render, dan volume
## musik, lalu pastikan tersimpan. Jalankan setelah bake:
## godot --headless --path dev/godot --script tools/test_settings.gd

const CFG := "user://bejanjang_lok.cfg"
var errors := 0


func _initialize() -> void:
	var backup := FileAccess.get_file_as_bytes(CFG) if FileAccess.file_exists(CFG) else PackedByteArray()
	DirAccess.remove_absolute(CFG)
	var game := await _open_game()
	var hud = game._hud
	var panel = hud.settings
	_same("render bawaan", game._render, "tinggi")
	_same("tingkat render sama", game.RENDER.keys().map(func(k): return str(k)), game.Options.RENDER_LEVELS)
	_same("pilihan render sama", panel.LEVELS.keys().map(func(k): return str(k)), game.Options.RENDER_LEVELS)
	_same("tertutup di awal", panel.opened, false)

	_same("tanpa tombol pengaturan terpisah", hud._buttons().has("settings"), false)
	await _tap(hud._profile_rect().get_center())
	_same("terbuka", panel.opened, true)
	_same("tab bawaan", panel.tab, "profil")
	_same("pemain diam", hud.busy(), true)
	await _tap(hud._buttons().jump[0])
	_same("ketuk di luar menutup", panel.opened, false)
	_same("ketuk di luar tidak melompat", game._player.jump, -1.0)

	await _tap(hud._profile_rect().get_center())
	_same("bar karakter membuka profil", panel.opened and panel.tab == "profil", true)
	_same("bar karakter tidak menggerakkan", hud.direction, Vector2.ZERO)
	await process_frame
	var tall: float = panel._panel.size.y
	panel.show_tab("video")
	await process_frame
	await process_frame
	_same("ukuran panel tetap", panel._panel.size.y, tall)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_same("tombol kembali menutup panel", panel.opened, false)
	await _tap(hud._profile_rect().get_center())
	_same("tanpa tombol kembali di layar", hud._buttons().has("exit"), false)
	for link in panel.exit_pressed.get_connections():
		panel.exit_pressed.disconnect(link.callable)
	var left := []
	panel.exit_pressed.connect(func(): left.append(true))
	await _press(panel, "Keluar")
	_same("keluar dari profil", left.size(), 1)
	await _press(panel, "Video")
	_same("tab video", panel.tab, "video")
	for level: String in ["rendah", "sedang", "tinggi", "rendah"]:
		var track: Rect2 = _find(panel, "Kualitas render").get_global_rect()
		var across: float = [0.05, 0.5, 0.95][game.RENDER.keys().find(level)]
		await _tap(Vector2(track.position.x + track.size.x * across, track.get_center().y))
		var r: Array = game.RENDER[level]
		_same("render " + level, game._render, level)
		_same("skala " + level, snappedf(root.scaling_3d_scale, 0.01), r[0])
		_same("msaa " + level, root.msaa_3d, r[1])
		_same("bayangan " + level, game._sun.shadow_enabled, r[2] > 0)
		_same("rumput " + level, game._grass.mutu, r[3])

	game._set_sound(false, true)
	await _press(panel, "Suara")
	_same("tab suara", panel.tab, "suara")
	var bar: Rect2 = _find(panel, "Volume musik").get_global_rect()
	await _tap(Vector2(bar.position.x + bar.size.x * 0.5, bar.get_center().y))
	var volume: float = game._cfg.get_value("opsi", "musik", 1.0)
	_same("volume turun", volume > 0.3 and volume < 0.7, true)
	_same("volume diterapkan", snappedf(db_to_linear(game._audio.music.volume_db), 0.001), snappedf(game._audio.MUSIC * volume, 0.001))
	_same("suara nyala lagi", hud.sound_on, true)
	await _check_report(game, panel)

	await _press(panel, "Video")
	await _press(panel, "30")
	_same("batas fps", Engine.max_fps, 30)
	await _press(panel, "Suara")
	bar = _find(panel, "Volume suara sekitar").get_global_rect()
	await _tap(Vector2(bar.position.x + bar.size.x * 0.5, bar.get_center().y))
	var ambient: float = game._cfg.get_value("opsi", "sekitar", 1.0)
	_same("suara sekitar", snappedf(db_to_linear(game._audio.chirp.volume_db), 0.001), snappedf(game._audio.AMBIENT * ambient, 0.001))
	_same("suara sekitar turun", ambient < 0.7, true)
	await _press(panel, "Umum")
	await _press(panel, "Getaran")
	_same("getar mati", game._player.vibrate, false)
	await _press(panel, "Chat")
	game._online._hear({ id = "2", name = "Ayu", text = "halo" })
	_same("chat disembunyikan", game._online.bubble("2"), "")
	for id: String in hud.hints:
		hud.hints[id] = false
	await _press(panel, "Ulangi")
	_same("petunjuk diulang", hud.hints.jalan and hud.hints.lari and hud.hints.zoom, true)
	_same("panel tertutup setelah petunjuk", panel.opened, false)

	game.queue_free()
	await process_frame
	game = await _open_game()
	_same("render tersimpan", game._render, "rendah")
	_same("slider render tersimpan", _find(game._hud.settings, "Kualitas render").value, 0.0)
	_same("fps tersimpan", Engine.max_fps, 30)
	_same("suara sekitar tersimpan", roundi(_find(game._hud.settings, "Volume suara sekitar").value), roundi(ambient * 100.0))
	_same("getar tersimpan", _find(game._hud.settings, "Getaran").button_pressed, false)
	_same("chat tersimpan", game._online.chat_on, false)
	_same("volume tersimpan", roundi(_find(game._hud.settings, "Volume musik").value), roundi(volume * 100.0))
	game.queue_free()
	await process_frame

	var bad := ConfigFile.new()
	bad.set_value("opsi", "render", "ultra")
	bad.set_value("opsi", "musik", 7.0)
	bad.save(CFG)
	game = await _open_game()
	_same("render asing kembali ke bawaan", game._render, "tinggi")
	_same("volume dibatasi", roundi(_find(game._hud.settings, "Volume musik").value), 100)
	game.queue_free()
	await process_frame

	DirAccess.remove_absolute(CFG)
	if not backup.is_empty():
		FileAccess.open(CFG, FileAccess.WRITE).store_buffer(backup)
	print("errors=", errors)
	quit(errors)


func _check_report(game: Node, panel: Control) -> void:
	await _press(panel, "Bantuan")
	_same("tab bantuan", panel.tab, "bantuan")
	var form = panel.help
	var send: Button = _find(form, "Kirim")
	_same("kirim mati saat kosong", send.disabled, true)
	_type(form, "pendek")
	_same("kirim mati saat terlalu pendek", send.disabled, true)
	var limit: int = game.Report.MAX_LENGTH
	_type(form, "x".repeat(limit + 5))
	_same("laporan dibatasi", form.input.text.length(), limit)
	_type(form, "Game tersendat di pasar")
	await _press(form, "Kirim")
	_same("tanpa API gagal", _shows(form, form.ERRORS.offline), true)
	_same("isi laporan tetap", form.input.text, "Game tersendat di pasar")
	form.done("limit")
	_same("batas kirim", _shows(form, form.ERRORS.limit), true)
	form.done("")
	_same("laporan dikosongkan", form.input.text, "")

	var report: Node = game.Report.new()
	root.add_child(report)
	for case in [[200, ""], [429, "limit"], [500, "failed"]]:
		var server := TCPServer.new()
		server.listen(0, "127.0.0.1")
		var got := {}
		_serve(server, case[0], got)
		var result: String = await report.send("http://127.0.0.1:%d/" % server.get_local_port(), "Game tersendat di pasar", game._report_context())
		_same("hasil %d" % case[0], result, case[1])
		_same("jalur laporan", str(got.get("head", "")).begins_with("POST /api/v1/bug-reports "), true)
		_same("isi laporan", str(got.get("body", {}).get("description", "")).ends_with("Game tersendat di pasar"), true)
		_same("konteks laporan", str(got.get("body", {}).get("description", "")).begins_with("[Bejanjang Lok] kota=sambas"), true)
		server.stop()
	_same("server mati", await report.send("http://127.0.0.1:1", "Game tersendat di pasar", ""), "offline")
	report.queue_free()


func _serve(server: TCPServer, status: int, got: Dictionary) -> void:
	while not server.is_connection_available():
		await process_frame
	var peer := server.take_connection()
	var raw := ""
	while true:
		peer.poll()
		raw += peer.get_utf8_string(peer.get_available_bytes())
		var cut := raw.find("\r\n\r\n")
		if cut >= 0:
			var head := raw.left(cut)
			var length := int(head.get_slice("Content-Length: ", 1).get_slice("\r\n", 0))
			if raw.substr(cut + 4).to_utf8_buffer().size() >= length:
				got.head = head
				got.body = JSON.parse_string(raw.substr(cut + 4))
				break
		await process_frame
	peer.put_data(("HTTP/1.1 %d X\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}" % status).to_utf8_buffer())
	await process_frame
	peer.disconnect_from_host()


func _open_game() -> Node:
	root.size = Vector2i(1280, 583)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._hud.input_locked = false
	# Logo pembuka menutupi layar dan menahan sentuhan.
	for child in game.get_children():
		if child is CanvasLayer and child.layer == 10:
			child.visible = false
	await process_frame
	return game


## Cari kontrol lewat teks atau nama aksesibilitasnya, seperti pemain melihatnya.
func _find(root_node: Node, name: String) -> Control:
	for node: Control in root_node.find_children("*", "Control", true, false):
		if node.accessibility_name == name or (node is Button and node.text == name):
			return node
	return null


func _shows(root_node: Node, text: String) -> bool:
	return root_node.find_children("*", "Label", true, false).any(func(l: Label): return l.text == text)


func _press(root_node: Node, name: String) -> void:
	await _tap(_find(root_node, name).get_global_rect().get_center())


func _type(form: Control, text: String) -> void:
	form.input.text = text
	form.input.text_changed.emit()


## Sentuhan sungguhan: mesin yang membuat klik mouse pasangannya.
func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.position = root.get_final_transform() * at
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame
	await process_frame


func _same(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		print("GAGAL ", label, ": ", got, " bukan ", want)
		errors += 1
