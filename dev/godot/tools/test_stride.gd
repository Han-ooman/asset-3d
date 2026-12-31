extends SceneTree
## Langkah jalan dan lari sama-sama berbunyi. Diam dan lompat tidak.
## Jalankan: godot --headless --path dev/godot --script tools/test_stride.gd

var errors := 0


func _initialize() -> void:
	var data = preload("res://boot.gd").meta()
	var terrain = preload("res://terrain.gd").new(data)
	var map = load("res://maps/sambas/map.scn").instantiate()
	terrain.load_map(map)
	var townsfolk = preload("res://townsfolk.gd").new(data, terrain)
	var player = preload("res://player.gd").new(Vector2(data.start[0], data.start[1]), terrain, townsfolk)
	root.add_child(player)
	await process_frame
	var heard: Array[String] = []
	player.acted.connect(func(kind: String, _s: float): heard.append(kind))
	_walk(player, heard, false, "jalan")
	_walk(player, heard, true, "lari")
	for i in 20:
		player.move(0.05, Vector2.ZERO, false, 1.0)
	heard.clear()
	for i in 8:
		player.move(0.05, Vector2.ZERO, false, 1.0)
	_expect(not heard.has("step"), "diam tidak boleh bunyi langkah")
	heard.clear()
	player.start_jump()
	for i in 12:
		player.move(0.05, Vector2.RIGHT, false, 1.0)
	_expect(not heard.has("step"), "saat lompat tidak boleh bunyi langkah")
	player.queue_free()
	if errors:
		print("stride: %d gagal" % errors)
		quit(1)
	else:
		print("stride: ok")
		quit(0)


func _walk(player, heard: Array[String], running: bool, label: String) -> void:
	heard.clear()
	player.place(player.pos, player.floor_y)
	var start: Vector2 = player.pos
	for i in 24:
		player.move(0.05, Vector2.RIGHT, running, 1.0)
	_expect(player.pos.distance_to(start) > 0.4, "%s harus maju" % label)
	_expect(heard.has("step"), "%s harus bunyi langkah" % label)


func _expect(ok: bool, msg: String) -> void:
	if ok:
		return
	errors += 1
	push_error(msg)
	print("stride: ", msg)
