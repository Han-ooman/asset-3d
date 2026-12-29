extends SceneTree
## Buka kota default, pindah ke kota kedua, lalu buka lagi kota yang sama,
## tanpa mematikan mesin (yang terjadi di iOS). Jalankan setelah bake:
## godot --headless --path dev/godot --script tools/test_kota.gd

const Boot := preload("res://boot.gd")
const PACK := "user://uji.pck"
var errors := 0


func _initialize() -> void:
	_pack_second_city()
	change_scene_to_file("res://boot.tscn")
	var first := await _city_scene(null)
	_same("kota awal", Boot.city_id(), "sambas")

	_open(["--pack=" + ProjectSettings.globalize_path(PACK), "--city=uji", "--ticket=dua"])
	var second := await _city_scene(first)
	_same("kota kedua", Boot.city_id(), "uji")
	_same("tiket kedua", Boot.ticket(), "dua")
	# Bukan posisi terakhir di Sambas, dan bukan data Sambas.
	_same("titik awal kota kedua", second._pos, Vector2(-9, -14))

	_open(["--city=uji", "--ticket=tiga"])
	for i in 5:
		await process_frame
	_same("kota sama tidak dimuat ulang", current_scene, second)
	_same("tiket baru", Boot.ticket(), "tiga")

	_open(["--city=sambas", "--ticket="])
	await _city_scene(second)
	_same("kembali ke kota awal", Boot.city_id(), "sambas")
	_same("tiket lama tidak dipakai lagi", Boot.ticket(), "")
	print("errors=", errors)
	quit(errors)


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
	var city: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kota/sambas/kota.json"))
	city.start = [-9, -14]
	var file := FileAccess.open("user://uji.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(city))
	file.close()
	var packer := PCKPacker.new()
	packer.pck_start(PACK)
	packer.add_file("res://kota/uji/kota.json", "user://uji.json")
	packer.add_file("res://kota/uji/map.scn", "res://kota/sambas/map.scn")
	packer.flush()


func _same(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		print("GAGAL ", label, ": ", got, " bukan ", want)
		errors += 1
