extends SceneTree
## Nama berkas pemain, gender bawaan laki-laki, dan ganti dari profil.
## Jalankan setelah bake:
## godot --headless --path dev/godot --script tools/test_pemain.gd

const CFG := "user://bejanjang_lok.cfg"
const SUMBER := "res://../../assets/runtime/pemain/"
var errors := 0


func _initialize() -> void:
	_same("sumber male", FileAccess.file_exists(SUMBER + "male.glb"), true)
	_same("sumber female", FileAccess.file_exists(SUMBER + "female.glb"), true)
	_same("nama lama laki hilang", FileAccess.file_exists(SUMBER + "laki.glb"), false)
	_same("nama lama perempuan hilang", FileAccess.file_exists(SUMBER + "perempuan.glb"), false)
	_same("bake male", ResourceLoader.exists("res://baked/pemain/male.glb"), true)
	_same("bake female", ResourceLoader.exists("res://baked/pemain/female.glb"), true)

	var backup := FileAccess.get_file_as_bytes(CFG) if FileAccess.file_exists(CFG) else PackedByteArray()
	DirAccess.remove_absolute(CFG)
	var game := await _open_game()
	_same("gender bawaan", game._player.hero.gender, "male")
	_same("model bawaan", game._player.hero.model_path(), "res://baked/pemain/male.glb")
	_same("tulang female ada", _bones_ok("res://baked/pemain/female.glb"), true)

	var panel = game._hud.settings
	await _tap(game._hud._profile_rect().get_center())
	_same("profil terbuka", panel.opened and panel.tab == "profil", true)
	_same("pilihan laki ada", _find(panel, "Laki-laki") != null, true)
	_same("pilihan perempuan ada", _find(panel, "Perempuan") != null, true)
	_same("ikon laki", _icon_only(_find(panel, "Laki-laki")), true)
	_same("ikon perempuan", _icon_only(_find(panel, "Perempuan")), true)
	await _press(panel, "Perempuan")
	_same("ganti female", game._player.hero.gender, "female")
	_same("model female", game._player.hero.model_path(), "res://baked/pemain/female.glb")
	_same("gender tersimpan", game._cfg.get_value("opsi", "gender", ""), "female")
	await _press(panel, "Laki-laki")
	_same("kembali male", game._player.hero.gender, "male")
	await _press(panel, "Perempuan")
	panel.hide_panel()
	await process_frame
	game.queue_free()
	await process_frame

	game = await _open_game()
	_same("gender tersimpan setelah buka lagi", game._player.hero.gender, "female")
	_same("model tersimpan", game._player.hero.model_path(), "res://baked/pemain/female.glb")
	game.queue_free()
	await process_frame

	var bad := ConfigFile.new()
	bad.set_value("opsi", "gender", "robot")
	bad.save(CFG)
	game = await _open_game()
	_same("gender asing kembali male", game._player.hero.gender, "male")
	game.queue_free()
	await process_frame

	DirAccess.remove_absolute(CFG)
	if not backup.is_empty():
		FileAccess.open(CFG, FileAccess.WRITE).store_buffer(backup)
	print("errors=", errors)
	quit(errors)


func _bones_ok(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var model: Node3D = load(path).instantiate()
	var skeletons: Array = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		model.free()
		return false
	var skel: Skeleton3D = skeletons[0]
	var names := ["Hips", "Chest", "Head", "Thigh.L", "Thigh.R", "Shin.L", "Shin.R", "Foot.L", "Foot.R", "UpperArm.L", "UpperArm.R", "Forearm.L", "Forearm.R"]
	var ok := true
	for bone_name: String in names:
		if skel.find_bone(bone_name) < 0:
			ok = false
	var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	ok = ok and anim != null and anim.has_animation("Idle") and anim.has_animation("Walk")
	model.free()
	return ok


func _open_game() -> Node:
	root.size = Vector2i(1280, 583)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._hud.input_locked = false
	for child in game.get_children():
		if child is CanvasLayer and child.layer == 10:
			child.visible = false
	await process_frame
	return game


func _icon_only(node: Control) -> bool:
	if node == null or not (node is Button):
		return false
	var button := node as Button
	if button.text != "":
		return false
	for child in button.get_children():
		if child is Control and child.get_script() == null:
			return true
	return false


func _find(root_node: Node, name: String) -> Control:
	for node: Control in root_node.find_children("*", "Control", true, false):
		if node.accessibility_name == name or (node is Button and node.text == name):
			return node
	return null


func _press(root_node: Node, name: String) -> void:
	var node := _find(root_node, name)
	if node == null:
		print("GAGAL tombol hilang: ", name)
		errors += 1
		return
	await _tap(node.get_global_rect().get_center())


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
