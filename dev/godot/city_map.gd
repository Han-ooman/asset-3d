extends Node3D
## Peta kota: material bangunan dan sungai, serta lubang pada bangunan yang
## menutupi pemain.

var cut := 0.0
var _blocks: Array[MeshInstance3D] = []
var _solids: Array[TriangleMesh] = []
var _city := ShaderMaterial.new()
var _city_cut := ShaderMaterial.new()


func setup(map: Node3D, shoreline: Texture2D) -> void:
	_city.shader = load("res://shaders/city.gdshader")
	_city_cut.shader = load("res://shaders/city_cut.gdshader")
	var river := ShaderMaterial.new()
	river.shader = load("res://shaders/river.gdshader")
	river.set_shader_parameter("bank_map", shoreline)
	for mi: MeshInstance3D in map.get_children():
		mi.material_override = river if mi.name == "Sungai" else _city
		if String(mi.name).begins_with("Blok"):
			_blocks.append(mi)
			_solids.append(mi.mesh.generate_triangle_mesh())
	add_child(map)


## Lubangi bangunan yang menutupi pemain, hanya pada petak yang terlibat.
## `warming`: semua petak memakai varian lubang supaya shader-nya sudah siap.
func reveal(dt: float, feet: Vector3, back: Vector3, warming: bool) -> void:
	var chest := feet + Vector3(0, 0.95, 0)
	var eye := chest + back * 80.0
	var legs := feet + Vector3(0, 0.4, 0)
	var hidden := false
	var near: Array[bool] = []
	for i in _blocks.size():
		var box := _blocks[i].get_aabb()
		near.append(box.grow(3.0).intersects_segment(chest, eye) != null)
		if near[i] and not hidden and box.grow(1.0).intersects_segment(chest, eye) != null:
			# Mulai dari kaki supaya semak rendah yang menutupi badan ikut terhitung.
			hidden = not _solids[i].intersect_segment(chest, eye).is_empty() \
				or not _solids[i].intersect_segment(legs, legs + back * 3.0).is_empty()
	cut = move_toward(cut, 1.0 if hidden else 0.0, dt * 5.0)
	_city_cut.set_shader_parameter("hero", chest)
	_city_cut.set_shader_parameter("cut", cut)
	for i in _blocks.size():
		var mat := _city_cut if warming or (cut > 0.0 and near[i]) else _city
		if _blocks[i].material_override != mat:
			_blocks[i].material_override = mat
