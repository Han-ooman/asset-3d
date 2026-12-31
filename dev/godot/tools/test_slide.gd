extends SceneTree
## Langkah serong dicoba utuh dulu. Kalau terhalang, baru geser per sumbu.
## Jalankan: godot --headless --path dev/godot --script tools/test_slide.gd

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
	var spawn: Vector2 = player.pos
	var spawn_y: float = player.floor_y
	_around_post(player, terrain)
	_open_diagonal(player, terrain, spawn, spawn_y)
	_fence_slide(player, terrain)
	player.queue_free()
	map.free()
	townsfolk.free()
	if errors:
		print("slide: %d gagal" % errors)
		quit(1)
	else:
		print("slide: ok")
		quit(0)


func _around_post(player, terrain) -> void:
	# X dulu tertahan tiang, padahal serong tenggara masih lapang.
	var at := Vector2(-13.0, 18.5)
	player.place(at, terrain.ground(at, 2.0))
	var heading := Vector2(1, -1).normalized()
	# Satu langkah penuh: X dulu tertahan, serong masih lapang.
	player._vel = heading * 2.65
	player.move(0.05, heading, false, 1.0)
	_expect(player.pos.x > at.x + 0.05, "serong harus maju di X, sekarang %s" % player.pos)
	_expect(player.pos.y < at.y - 0.05, "serong harus maju di Y, sekarang %s" % player.pos)


func _open_diagonal(player, _terrain, spawn: Vector2, spawn_y: float) -> void:
	player.place(spawn, spawn_y)
	var heading := Vector2(1, 1).normalized()
	for i in 8:
		player.move(0.05, heading, false, 1.0)
	_expect(player.pos.x > spawn.x + 0.05 and player.pos.y > spawn.y + 0.05, "lapang serong harus maju dua sumbu")


func _fence_slide(player, terrain) -> void:
	var at := Vector2(-20.0, 10.4)
	player.place(at, terrain.ground(at, 0.5))
	var heading := Vector2(1, 0.4).normalized()
	for i in 16:
		player.move(0.05, heading, false, 1.0)
	_expect(player.pos.x > at.x + 0.3, "geser pagar harus maju di X, sekarang %s" % player.pos)
	_expect(player.pos.y < 10.7, "geser pagar tidak boleh tembus, sekarang %s" % player.pos)


func _expect(ok: bool, msg: String) -> void:
	if ok:
		return
	errors += 1
	push_error(msg)
	print("slide: ", msg)
