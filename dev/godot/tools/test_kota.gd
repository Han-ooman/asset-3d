extends SceneTree
## Buka kota default, pindah ke kota kedua, lalu buka lagi kota yang sama,
## tanpa mematikan mesin (yang terjadi di iOS). Jalankan setelah bake:
## godot --headless --path dev/godot --script tools/test_kota.gd

const Boot := preload("res://boot.gd")
const PACK := "user://uji.pck"
var errors := 0
var _left_at := Vector2.ZERO


func _initialize() -> void:
	_pack_second_city()
	change_scene_to_file("res://boot.tscn")
	var first := await _city_scene(null)
	_same("kota awal", Boot.map_id(), "sambas")

	_open(["--pack=" + ProjectSettings.globalize_path(PACK), "--id=uji", "--ticket=dua"])
	var second := await _city_scene(first)
	_same("kota kedua", Boot.map_id(), "uji")
	_same("tiket kedua", Boot.ticket(), "dua")
	# Bukan posisi terakhir di Sambas, dan bukan data Sambas.
	_same("titik awal kota kedua", second._player.pos, Vector2(-9, -14))

	_open(["--id=uji", "--ticket=tiga"])
	for i in 5:
		await process_frame
	_same("kota sama tidak dimuat ulang", current_scene, second)
	_same("tiket baru", Boot.ticket(), "tiga")

	await _check_play(second)

	_open(["--id=sambas", "--ticket="])
	var back := await _city_scene(second)
	_same("kembali ke kota awal", Boot.map_id(), "sambas")
	_same("tiket lama tidak dipakai lagi", Boot.ticket(), "")

	_open(["--pack=" + ProjectSettings.globalize_path(PACK), "--id=uji", "--ticket="])
	var again := await _city_scene(back)
	_same("posisi tersimpan", again._player.pos, _left_at)
	_same("sudut kamera tersimpan", snappedf(again._cam.angle(), 0.01), snappedf(PI / 2 + 0.3, 0.01))
	_same("zoom kamera tersimpan", snappedf(again._cam.zoom, 0.01), 1.5)
	again._cfg.erase_section("tempat-uji")
	again._cfg.save(again.SETTINGS)
	print("errors=", errors)
	quit(errors)


## Jalan, lompat, dan kamera lewat sinyal HUD, lalu simpan tempat terakhir.
func _check_play(game: Node) -> void:
	var player = game._player
	var hud = game._hud
	var heard := []
	player.acted.connect(func(kind: String, _s: float): heard.append(kind))
	var start: Vector2 = player.pos
	hud.direction = Vector2.RIGHT
	await create_timer(0.3).timeout
	hud.direction = Vector2.ZERO
	_same("pemain berjalan", player.pos.distance_to(start) > 0.1, true)
	hud.jump_pressed.emit()
	_same("pemain melompat", player.jump >= 0.0, true)
	hud.view_pressed.emit()
	hud.zoomed.emit(1.5)
	_same("kamera berputar", snappedf(game._cam.angle(), 0.01), snappedf(PI / 2, 0.01))
	var right := Vector2(hud.size.x * 0.75, hud.size.y * 0.5)
	hud._press(5, right)
	hud._zoom_with(5, right + Vector2(20, 0))
	hud._zoom_with(5, right + Vector2(20 + 0.3 / hud.ORBIT, 30))
	hud._release(5)
	_same("geser mendatar memutar kamera", snappedf(game._cam.angle(), 0.01), snappedf(PI / 2 + 0.3, 0.01))
	_same("memutar kamera tidak mengubah zoom", snappedf(game._cam.zoom_goal, 0.01), 1.5)
	await create_timer(1.5).timeout
	_same("pemain mendarat", player.jump, -1.0)
	_same("sayap istana tinggi", game._terrain.barrier_rise(Vector2(-26, 25.2), 0.15) >= 1.8, true)
	_same("pagar taman rendah", game._terrain.barrier_rise(Vector2(-25, 10.95), 0.15) < 1.8, true)
	_same("pohon rendah", game._terrain.barrier_rise(Vector2(-47.52, -29), 0.15) < 1.8, true)
	player._collide(0.5, 2.0, 2.0, 0.6)
	_same("pagar rendah tidak terbentur", player.hero._bump, 0.0)
	player._collide(0.5, 0.0)
	player._collide(0.5, 2.0, 2.0, 2.4)
	_same("terbentur saat jalan", player.hero._bump > 0.0 and not player.hero._bump_hard and heard.has("tap"), true)
	player._collide(0.5, 0.0)
	player._collide(0.5, 4.5, 4.5, 2.4)
	_same("terbentur saat lari", player.hero._bump > 0.0 and player.hero._bump_hard, true)
	_same("suara gerak", ["jump", "land", "bump"].all(func(k): return heard.has(k)), true)
	player.hero._bump = 0.0
	player._collide(0.5, 3.0, 3.0, 2.4)
	_same("menekan dinding tidak terbentur lagi", player.hero._bump, 0.0)
	player._collide(0.5, 0.0)
	var folk = game._townsfolk
	var back: Vector2 = player.pos
	player.pos = folk._folk_at[0] + Vector2(1.5, 0)
	await process_frame
	await process_frame
	_same("tombol sapa muncul", hud.listener, folk._people[0].name)
	_same("balon tertutup sebelum disapa", hud.tags.all(func(t): return t.line == ""), true)
	hud._press(6, hud._talk_rect().get_center())
	hud._release(6)
	await process_frame
	await process_frame
	_same("balon terbuka setelah disapa", hud.tags.any(func(t): return t.line == folk._people[0].line), true)
	player.pos = back
	await process_frame
	await process_frame
	_same("menjauh menutup balon", folk.talking(), false)
	game._save_place()
	_left_at = player.pos


## Yang dilakukan ios/BejanjangLok.mm setiap game dibuka.
func _open(args: Array) -> void:
	OS.set_environment(Boot.OPEN_ARGS, "\n".join(args))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


## Tunggu scene kota yang bukan `old`.
func _city_scene(old: Node) -> Node:
	for i in 600:
		await process_frame
		if is_instance_valid(current_scene) and current_scene != old and current_scene is Node3D and current_scene.is_node_ready():
			return current_scene
	print("GAGAL scene kota tidak terbuka")
	quit(1)
	return null


func _pack_second_city() -> void:
	var city: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://maps/sambas/map.json"))
	city.start = [-9, -14]
	var file := FileAccess.open("user://uji.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(city))
	file.close()
	var packer := PCKPacker.new()
	packer.pck_start(PACK)
	packer.add_file("res://maps/uji/map.json", "user://uji.json")
	packer.add_file("res://maps/uji/map.scn", "res://maps/sambas/map.scn")
	packer.flush()


func _same(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		print("GAGAL ", label, ": ", got, " bukan ", want)
		errors += 1
