extends SceneTree
## Portal Geratak Sabo: peta termuat, gerbang bisa dipijak, sungai menahan.
## godot --headless --path dev/godot --script tools/test_sabo.gd

const Portal := preload("res://portal.gd")
var errors := 0


func _init() -> void:
	var path := "res://maps/sambas/map-geratak-sabo.scn"
	if not ResourceLoader.exists(path):
		print("GAGAL peta Sabo tidak ada")
		quit(1)
		return
	var scene: PackedScene = load(path)
	var node: Node3D = scene.instantiate()
	if not node.has_meta("sabo"):
		print("GAGAL meta sabo hilang")
		quit(1)
		return
	var portal := Portal.new()
	portal.data = node.get_meta("sabo")
	portal.tujuan = node
	portal.index_map()
	_same("gerbang", portal.balik, Vector2(-66, 25))
	var spawn := portal.balik + Vector2(0, -4)
	var height := portal.height(spawn)
	_same("titik datang bisa dipijak", is_finite(height), true)
	_same("langkah dari gerbang", is_finite(portal.height(spawn + Vector2(0.4, 0), height)), true)
	var river: Dictionary = portal.data.sungai
	# y=0 adalah jembatan. Air diuji di y=-20, di antara kedua tepi.
	var mid := Vector2(
		(portal._bank_x(river.tepi_barat, -20.0) + portal._bank_x(river.tepi_timur, -20.0)) * 0.5,
		-20.0)
	_same("sungai tidak dipijak", is_finite(portal.height(mid)), false)
	_same("di luar batas", is_finite(portal.height(Vector2(200, 0))), false)
	var keraton: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://maps/sambas/map.json"))
	var terrain = preload("res://terrain.gd").new(keraton)
	terrain.load_map(load("res://maps/sambas/map.scn").instantiate())
	var gate := Portal.BARAT + Vector2(4, 0)
	_same("portal Keraton bisa dipijak", terrain.walkable(gate.x, gate.y, terrain.ground(gate, 0.6)), true)
	node.free()
	portal.free()
	print("errors=", errors)
	quit(errors)


func _same(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		print("BEDA ", label, " dapat ", got, " harus ", want)
		errors += 1
