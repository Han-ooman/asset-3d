extends SceneTree
## Gabung map.glb jadi mesh per petak dengan warna di vertex.
## Jalankan: godot --headless --path dev/godot --script tools/bake.gd

const CELL := 24.0
const OUT := "res://baked/"
## Peta masuk folder id paketnya. Yang di OUT dipakai bersama semua paket.
const MAP := "res://maps/sambas/map.scn"
## Sama dengan versi web: warga hidup, jalan dari streets.json, lapak baru.
const SKIP := ["Pengunjung", "Jalan", "Warung", "Tenda"]
## Jenis motif permukaan, dibaca shaders/city.gdshaderinc dari alpha vertex.
const FINISH := {
	roof = 1, tile = 1, slate = 1, slate2 = 1, wood = 2, glass = 3,
	gold = 4, bronze = 4, grass = 5, pave = 6, path = 6,
}
const GROUND := ["Daratan", "Riak"]
const Boot := preload("res://boot.gd")


var surfaces := {}
var layer := ""
var removed := 0
var garden := false
var mosque := false
var cleared := 0
## Albedo `light` dinding kuning istana setelah impor GLTF. Dipakai dinding masjid.
var istana_wall := Color.BLACK

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "pemain"))
	var runtime := ProjectSettings.globalize_path("res://").path_join("../../assets/runtime")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(runtime.path_join("map.glb"), state)
	if err != OK:
		push_error("map.glb gagal dibaca: %d" % err)
		quit(1)
		return
	var scene := doc.generate_scene(state)
	istana_wall = _istana_wall(scene)
	if istana_wall.r <= 0.0:
		push_error("Material light istana tidak ketemu. Peta tidak ditimpa.")
		scene.free()
		quit(1)
		return

	var city := Boot.meta()
	var chunks := {}
	var walls: Array = []
	var source := 0
	for node: Node3D in scene.get_children():
		var kind := String(node.name)
		if SKIP.any(func(s): return kind.begins_with(s)):
			continue
		if kind.begins_with("Balai_terbuka") or kind.begins_with("Balai terbuka"):
			node.position.x = city.balai_x[0 if node.position.x < 0 else 1]
			node.position.z = -city.balai_y
		# Pindahkan dua pohon tepi akses bersama penghalangnya.
		if kind.begins_with("Palem") and node.position.distance_to(Vector3(26,0,-15)) < 0.1:
			node.position.x -= 2.5
		if kind.begins_with("Pohon") and node.position.distance_to(Vector3(32,0,24)) < 0.1:
			node.position.x += 2.5
		var p := node.position
		if kind.begins_with("Rumah"):
			var r := 3.7 * node.scale.x
			walls.append([p.x, -p.z, r, r])
		elif kind.begins_with("Pohon") or kind.begins_with("Palem"):
			walls.append([p.x, -p.z, 0.66, 0.66])
		var ground := GROUND.any(func(s): return kind.begins_with(s))
		garden = kind.begins_with("Taman")
		mosque = kind.begins_with("Masjid") or kind.begins_with("Menara") or kind.begins_with("Serambi masjid")
		layer = ""
		for key in ["Istana", "Serambi", "Rumah", "Masjid", "Jembatan", "Dermaga", "Balai", "Daratan", "Lantai", "Atap", "Tangga"]:
			if kind.begins_with(key):
				layer = key
				break
		source += _collect(node, node.transform, ground, chunks)
		_joinery(kind, node.transform, chunks)
	layer = ""
	garden = false
	mosque = false
	var crest := GLTFState.new()
	var file := runtime.path_join("../eksterior/Kuda-Laut-Keraton.glb").simplify_path()
	if removed == 0 or doc.append_from_file(file, crest) != OK:
		push_error("Periksa lambang lama dan " + file + ". Peta tidak ditimpa.")
		scene.free()
		quit(1)
		return
	var badge := doc.generate_scene(crest)
	var inserted := _collect(badge, Transform3D(Basis.IDENTITY, Vector3(-9,7.15,-22.68)) * badge.transform, false, chunks)
	badge.free()
	print("Keraton: ",removed," segitiga lama, ",inserted," bagian baru")
	if inserted != 10:
		push_error("Lambang tidak lengkap")
		scene.free()
		quit(1)
		return
	layer = "Daratan"
	_streets(chunks)
	layer = ""
	for at in city.stalls:
		walls.append([at[0], at[1], 1.18, 1.7])
		_stall(Vector3(at[0], 0.11, -at[1]), chunks)

	var root := Node3D.new()
	root.name = "Peta"
	for key: String in chunks:
		var c: Dictionary = chunks[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = c.v
		arrays[Mesh.ARRAY_NORMAL] = c.n
		arrays[Mesh.ARRAY_COLOR] = c.c
		arrays[Mesh.ARRAY_INDEX] = c.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = key
		mi.mesh = mesh
		if not key.begins_with("Blok"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.owner = root
	root.set_meta("walls", walls)
	root.set_meta("surfaces", surfaces)
	var packed := PackedScene.new()
	packed.pack(root)
	err = ResourceSaver.save(packed, MAP, ResourceSaver.FLAG_COMPRESS)
	var game := ProjectSettings.globalize_path("res://").path_join("../game/assets")
	for pair in [
		[runtime.path_join("pemain/male.glb"), "pemain/male.glb"],
		[runtime.path_join("pemain/female.glb"), "pemain/female.glb"],
		[game.path_join("runtime/musik.mp3"), "musik.mp3"],
		[game.path_join("runtime/burung.mp3"), "burung.mp3"],
		[game.path_join("branding/Bejanjang-Lok.png"), "logo.png"],
	]:
		if DirAccess.copy_absolute(pair[0], ProjectSettings.globalize_path(OUT + pair[1])) != OK:
			push_error("gagal menyalin " + pair[0])
			err = FAILED
	print("Taman: ", cleared, " objek dibersihkan")
	print("BAKE ok=%s surface_asal=%d petak=%d penghalang=%d" % [err == OK, source, chunks.size(), walls.size()])
	scene.free()
	root.free()
	quit(0 if err == OK else 1)


func _collect(node: Node, xf: Transform3D, ground: bool, chunks: Dictionary) -> int:
	var count := 0
	if node is MeshInstance3D and node.mesh:
		for s in node.mesh.get_surface_count():
			var mat: BaseMaterial3D = node.mesh.surface_get_material(s)
			var label := mat.resource_name if mat else ""
			if ground and label in ["wave", "aqua", "pave", "path"]:
				continue
			var key := "Tanah"
			if label == "river":
				key = "Sungai"
			elif not ground:
				key = _cell(xf.origin)
			var arrays: Array = node.mesh.surface_get_arrays(s)
			if layer == "Istana" and label in ["gold","light"]:
				_strip_crest(arrays, xf)
				if arrays[Mesh.ARRAY_INDEX].is_empty():
					continue
			if layer == "Serambi" and label in ["base", "wood", "gold", "sun"]:
				# Geser tangga dan pegangan bersama. Pintu kayu tetap di tempatnya.
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var front := 16.5 if absf(xf.basis.z.x) > 0.5 else 14.5
				for vi in verts.size():
					var p := verts[vi]
					if label in ["gold","sun"] or (absf(p.x) < 2.6 and p.z >= front-0.01 and (label != "wood" or absf(p.x)>2.0)):
						p.z += 0.60
						verts[vi] = p
				arrays[Mesh.ARRAY_VERTEX] = verts
			if garden:
				_clear_path(arrays, xf)
			if layer != "" and label not in ["river", "glass", "sun", "jade"]:
				_capture(arrays, xf, label)
			var color := mat.albedo_color if mat else Color.WHITE
			# Dinding putih masjid diselaraskan ke warna dinding istana.
			if mosque and label in ["white", "cream"]:
				color = istana_wall
			_append(chunks, key, arrays, xf, color, FINISH.get(label, 0))
			count += 1
	for child in node.get_children():
		if child is Node3D:
			count += _collect(child, xf * child.transform, ground, chunks)
	return count


func _istana_wall(root: Node) -> Color:
	for node in root.get_children():
		if not String(node.name).begins_with("Istana"):
			continue
		var found := _light_albedo(node)
		if found.r > 0.0:
			return found
	return Color.BLACK


func _light_albedo(node: Node) -> Color:
	if node is MeshInstance3D and node.mesh:
		for s in node.mesh.get_surface_count():
			var mat: BaseMaterial3D = node.mesh.surface_get_material(s)
			if mat and mat.resource_name == "light":
				return mat.albedo_color
	for child in node.get_children():
		var found := _light_albedo(child)
		if found.r > 0.0:
			return found
	return Color.BLACK


func _cell(at: Vector3) -> String:
	return "Blok_%d_%d" % [floori(at.x / CELL), floori(at.z / CELL)]


func _box(chunks: Dictionary, xf: Transform3D, at: Vector3, size: Vector3, color: int, finish := 0, roll := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	# Rotasi mengikuti three.js: balok diputar di titik nol, baru digeser.
	var local := Transform3D(Basis(Vector3.BACK, roll), at)
	_append(chunks, _cell(xf.origin), mesh.get_mesh_arrays(), xf * local, Color.hex((color << 8) | 0xff), finish)


## Lapak pasar: port dari `market` di dev/game/src/world/main.js.
func _stall(at: Vector3, chunks: Dictionary) -> void:
	var xf := Transform3D(Basis.IDENTITY, at)
	_box(chunks, xf, Vector3(0, 0.5, 0), Vector3(1.55, 0.96, 2.5), 0x693528, 2)
	_box(chunks, xf, Vector3(0, 1.0, 0), Vector3(1.77, 0.14, 2.7), 0xffedbc)
	for side in [-1, 1]:
		_box(chunks, xf, Vector3(0, 1.85, -side), Vector3(0.11, 2.0, 0.11), 0x693528, 2)
	for k in 7:
		_box(chunks, xf, Vector3(0, 2.85, 1.29 - k * 0.43), Vector3(2.45, 0.26, 0.43), 0xffedbc if k % 2 else 0x14655d)
		_box(chunks, xf, Vector3(0, 1.22, 0.93 - k * 0.31), Vector3(0.45, 0.28, 0.24), 0xffc448 if k % 2 else 0xed5825)


## Lis dan ukiran: port dari `joinery` di dev/game/src/world/finish.js.
func _joinery(kind: String, xf: Transform3D, chunks: Dictionary) -> void:
	const TEAK := 0x673323
	const BRASS := 0xffc651
	if kind.begins_with("Istana") and kind.contains("utama"):
		for side in [-1, 1]:
			var x: float = side * 2.29
			for y in [1.5, 4.61, 4.85]:
				_box(chunks, xf, Vector3(x, y, 11.94), Vector3(0.42, 0.105, 0.46), BRASS, 4)
			_box(chunks, xf, Vector3(x, 4.03, 12.02), Vector3(0.055, 1.04, 0.13), BRASS, 4)
			_box(chunks, xf, Vector3(x - side * 0.39, 4.51, 12.01), Vector3(1.05, 0.13, 0.16), TEAK, 2, -side * 0.72)
			for i in 11:
				_box(chunks, xf, Vector3(side * (2.68 + 0.39 * i), 1.86, 7.74), Vector3(0.19, 0.19, 0.095), BRASS, 4, PI / 4)
	elif kind.begins_with("Masjid"):
		for side in [-1, 1]:
			for j in 9:
				var x := (j - 4) * 2.88
				_box(chunks, xf, Vector3(x, 5.88, side * 10.73), Vector3(2.83, 0.14, 0.19), 0x126453)
				for k in range(-2, 3):
					_box(chunks, xf, Vector3(x + k * 0.51, 5.71, side * 10.75), Vector3(0.205, 0.205, 0.11), BRASS, 4, PI / 4)
	elif kind.begins_with("Serambi"):
		# Perpanjang bordes sampai melewati batas kaki di depan pintu.
		var offset := 2.0 if absf(xf.basis.z.x) > 0.5 else 0.0
		var lip := Vector3(0,1.375,14.80 + offset)
		var size := Vector3(5.0,0.25,0.60)
		_box(chunks, xf, lip, size, 0x783f32, 2)
		var landing := BoxMesh.new()
		landing.size = size
		_capture(landing.get_mesh_arrays(), xf * Transform3D(Basis.IDENTITY,lip), "wood")
	elif kind == "Dermaga":
		for j in 24:
			_box(chunks, xf, Vector3(0, 0.172, -7.15 + j * 0.3), Vector3(4.43, 0.025, 0.282), 0xae7044 if j % 3 else 0x975d37, 2)
		for x in [-2.21, 2.21]:
			for z in [-6.85, -3.6, -0.48]:
				_box(chunks, xf, Vector3(x, 0.66, z), Vector3(0.21, 1.15, 0.21), TEAK, 2)
				_box(chunks, xf, Vector3(x, 1.25, z), Vector3(0.255, 0.095, 0.255), BRASS, 4)


## Jalan dan pelataran dari streets.json. Poligon berlubang dibelah di tengah
## tiap lubang supaya tidak ada potongan yang masih mengurung lubang.
func _streets(chunks: Dictionary) -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../game/src/world/streets.json")
	var roads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for label: String in roads:
		var color := Color.hex(0xd7c5acff if label == "pave" else 0xf1d39fff)
		for rings: Array in roads[label]:
			var parts: Array[PackedVector2Array] = [_ring(rings[0])]
			for r in range(1, rings.size()):
				parts = _punch(parts, _ring(rings[r]))
			for part in parts:
				_flat(chunks, part, color)


func _ring(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(Vector2(p[0], p[1]))
	return out


func _punch(parts: Array[PackedVector2Array], hole: PackedVector2Array) -> Array[PackedVector2Array]:
	var mid := 0.0
	for p in hole:
		mid += p.x / hole.size()
	var out: Array[PackedVector2Array] = []
	for part in parts:
		for x in [mid - 500.0, mid]:
			var half := PackedVector2Array([Vector2(x, -500), Vector2(x + 500, -500), Vector2(x + 500, 500), Vector2(x, 500)])
			for piece in Geometry2D.intersect_polygons(part, half):
				out.append_array(Geometry2D.clip_polygons(piece, hole))
	return out


func _flat(chunks: Dictionary, poly: PackedVector2Array, color: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		push_error("jalan gagal dipecah jadi segitiga")
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for p in poly:
		v.append(Vector3(p.x, 0.096, p.y))
		n.append(Vector3.UP)
	for t in range(0, idx.size(), 3):
		# Muka depan Godot searah jarum jam dilihat dari atas.
		if (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]]).y < 0.0:
			var swap := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = swap
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	_capture(a, Transform3D.IDENTITY, "path")
	_append(chunks, "Tanah", a, Transform3D.IDENTITY, color, 6)


func _append(chunks: Dictionary, key: String, a: Array, xf: Transform3D, color: Color, finish := 0) -> void:
	if not chunks.has(key):
		chunks[key] = {
			v = PackedVector3Array(), n = PackedVector3Array(),
			c = PackedColorArray(), i = PackedInt32Array(),
		}
	var c: Dictionary = chunks[key]
	var base: int = c.v.size()
	var verts: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) \
		* (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	for k in normals.size():
		normals[k] = normals[k].normalized()
	var colors := PackedColorArray()
	colors.resize(verts.size())
	colors.fill(Color(color, finish * 32 / 255.0))
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	else:
		idx = PackedInt32Array(range(verts.size()))
	var flip := xf.basis.determinant() < 0.0
	for t in range(0, idx.size(), 3):
		var second := idx[t + 1]
		idx[t] += base
		idx[t + 1] = (idx[t + 2] if flip else second) + base
		idx[t + 2] = (second if flip else idx[t + 2]) + base
	# PackedArray di Dictionary disalin saat diubah, jadi simpan ulang.
	var v: PackedVector3Array = c.v; v.append_array(verts); c.v = v
	var n: PackedVector3Array = c.n; n.append_array(normals); c.n = n
	var cc: PackedColorArray = c.c; cc.append_array(colors); c.c = cc
	var ii: PackedInt32Array = c.i; ii.append_array(idx); c.i = ii

# Bake only upward facing triangles. Keep roofs separate from ordinary steps.
func _capture(arrays: Array, xf: Transform3D, material: String) -> void:
	var vertices: PackedVector3Array = xf * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
	var roof := material in ["roof", "tile", "slate", "slate2"] or layer == "Atap"
	var key := "Atap" if roof else layer
	var faces: PackedVector3Array = surfaces.get(key, PackedVector3Array())
	var sign_y := signf(xf.basis.determinant())
	for i in range(0, ids.size(), 3):
		var a := vertices[ids[i]]
		var b := vertices[ids[i+1]]
		var c := vertices[ids[i+2]]
		var n := (c-a).cross(b-a) * sign_y
		if n.y < 0.001 or n.y < n.length() * (0.5 if roof else 0.7):
			continue
		if not roof and layer != "Daratan" and n.y < 0.18:
			continue
		faces.append(a)
		faces.append(b)
		faces.append(c)
	if not faces.is_empty():
		surfaces[key] = faces


# Taman GLB terdiri dari bola-bola terpisah. Kelompokkan segitiga berdasarkan
# posisi sudut agar bunga dan semak diangkat utuh meski indeks terpisah.
func _clear_path(a: Array, xf: Transform3D) -> void:
	var v: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var linked := {}
	for i in range(0,ids.size(),3):
		for j in 3:
			var p := v[ids[i+j]]
			if not linked.has(p):
				linked[p] = []
			linked[p].append(i)
	var seen := {}
	var keep := PackedInt32Array()
	for first in range(0, ids.size(), 3):
		if seen.has(first):
			continue
		var stack := [first]
		var part := PackedInt32Array()
		var box := AABB(v[ids[first]], Vector3.ZERO)
		while not stack.is_empty():
			var i: int = stack.pop_back()
			if seen.has(i):
				continue
			seen[i] = true
			for j in 3:
				var p := v[ids[i+j]]
				part.append(ids[i+j])
				box = box.expand(p)
				if linked.has(p):
					stack.append_array(linked[p])
					linked.erase(p)
		var rect := Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
		if rect.intersects(Rect2(25.9,-16.5,6.2,41)) or rect.intersects(Rect2(6.5,0.9,45,6.2)):
			cleared += 1
		else:
			keep.append_array(part)
	a[Mesh.ARRAY_INDEX] = keep

# Batas relief bawaan map.glb mengikuti emblem() versi awal.
func _strip_crest(a: Array, xf: Transform3D) -> void:
	var vertices: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0, ids.size(), 3):
		var inside := true
		for j in 3:
			var p := vertices[ids[i+j]]
			if absf(p.x + 9.0) >= 2.5 or p.z <= -23.5 or p.z >= -22.5 or p.y <= 6.75:
				inside = false
				break
		if inside:
			removed += 1
		else:
			keep.append(ids[i])
			keep.append(ids[i+1])
			keep.append(ids[i+2])
	a[Mesh.ARRAY_INDEX] = keep
