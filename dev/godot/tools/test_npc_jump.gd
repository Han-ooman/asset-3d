extends SceneTree
## Di tanah, badan warga menahan langkah. Saat kaki sudah naik, boleh lewat.
## Jalankan: godot --headless --path dev/godot --script tools/test_npc_jump.gd

var errors := 0


func _initialize() -> void:
	var data = preload("res://boot.gd").meta()
	var terrain = preload("res://terrain.gd").new(data)
	var map = load("res://maps/sambas/map.scn").instantiate()
	terrain.load_map(map)
	var townsfolk = preload("res://townsfolk.gd").new(data, terrain)
	var start := Vector2(data.start[0], data.start[1])
	var player = preload("res://player.gd").new(start, terrain, townsfolk)
	var npc := start + Vector2(1.2, 0)
	townsfolk._crowd_at = PackedVector2Array([npc])
	player.place(start + Vector2(0.7, 0), terrain.ground(start + Vector2(0.7, 0), 2.0))
	_expect(not player.walkable(npc.x - 0.4, npc.y, 0.0), "di tanah harus tertahan warga")
	_expect(player.walkable(npc.x - 0.4, npc.y, 0.5), "saat kaki naik harus boleh lewat warga")
	_expect(not player.advance(Vector2(0.12, 0), 0.0), "langkah tanah ke warga harus gagal")
	player.place(start + Vector2(0.7, 0), terrain.ground(start + Vector2(0.7, 0), 2.0))
	_expect(player.advance(Vector2(0.12, 0), 0.5), "langkah udara ke warga harus lolos")
	player.free()
	map.free()
	townsfolk.free()
	if errors:
		print("npc_jump: %d gagal" % errors)
		quit(1)
	else:
		print("npc_jump: ok")
		quit(0)


func _expect(ok: bool, msg: String) -> void:
	if ok:
		return
	errors += 1
	push_error(msg)
	print("npc_jump: ", msg)
