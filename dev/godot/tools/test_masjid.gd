extends SceneTree
## Dinding Masjid Jami' yang dulu putih harus sama dengan dinding kuning istana.
## Jalankan setelah bake:
## godot --headless --path dev/godot --script tools/test_masjid.gd

## Pusat masjid dan istana di koordinat 3D peta.
const MASJID := Vector2(29, 4)
const ISTANA := Vector2(-9, -22)
## Rumah tetangga di luar inti masjid. Dindingnya tetap putih.
const RUMAH := Vector2(19, -10.7)
var errors := 0


func _initialize() -> void:
	var map: Node3D = load("res://maps/sambas/map.scn").instantiate()
	var palace := _tone(map, ISTANA, 16.0)
	var mosque_cols := _colors(map, MASJID, 14.0)
	var wall := _mode(palace)
	_same("istana punya dinding", palace.size() > 20, true)
	_same("dinding masjid tidak putih", _near_white(mosque_cols), 0)
	_same("dinding masjid kuning seperti istana", _near(mosque_cols, wall) > 2000, true)
	_same("rumah tetangga tetap putih", _near_white(_colors(map, RUMAH, 3.0)) > 0, true)
	map.free()
	print("errors=", errors)
	quit(errors)


func _tone(map: Node3D, at: Vector2, radius: float) -> Array[Color]:
	var out: Array[Color] = []
	for c in _colors(map, at, radius):
		# Dinding `light` istana: kuning, finish 0. Bukan emas atap.
		if c.a > 0.05:
			continue
		if c.r < 0.92 or c.g < 0.80 or c.g > 0.95 or c.b < 0.40 or c.b > 0.62:
			continue
		out.append(c)
	return out


func _colors(map: Node3D, at: Vector2, radius: float) -> Array[Color]:
	var out: Array[Color] = []
	for mi: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arrays: Array = mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			if colors.size() != verts.size():
				continue
			for i in verts.size():
				var p: Vector3 = mi.transform * verts[i]
				if p.y < 1.6:
					continue
				if Vector2(p.x, p.z).distance_to(at) > radius:
					continue
				out.append(colors[i])
	return out


func _near_white(colors: Array[Color]) -> int:
	var n := 0
	for c in colors:
		if c.r > 0.9 and c.g > 0.85 and c.b > 0.75:
			n += 1
	return n


func _mode(colors: Array[Color]) -> Color:
	var best := Color.BLACK
	var hits := {}
	var top := 0
	for c in colors:
		var key := "%d,%d,%d" % [roundi(c.r * 80), roundi(c.g * 80), roundi(c.b * 80)]
		hits[key] = int(hits.get(key, 0)) + 1
		if hits[key] > top:
			top = hits[key]
			best = c
	return best


func _near(colors: Array[Color], wall: Color) -> int:
	var n := 0
	for c in colors:
		if absf(c.r - wall.r) < 0.04 and absf(c.g - wall.g) < 0.04 and absf(c.b - wall.b) < 0.04:
			n += 1
	return n


func _same(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		print("GAGAL ", label, ": ", got, " bukan ", want)
		errors += 1
