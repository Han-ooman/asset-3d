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
	_same("sungai tanpa tinggi dinding", portal.barrier_rise(mid, 1.2), 0.0)
	var low_fence := Vector2(26.68, 57.3)
	_same("pagar Sabo rendah", portal.barrier_rise(low_fence, 1.27) < 1.8, true)
	# Jalur tepi dan rumput di baliknya harus tersambung. Pagar tidak memotong jalan.
	var tepi := Vector2(24.56, 40.0)
	_same("jalan tepi Sabo bisa dilalui", is_finite(portal.height(tepi)), true)
	_same("jalan tepi Sabo nyambung ke rumput", is_finite(portal.height(Vector2(26.96, 40.0))), true)
	var langkah := tepi
	var lantai: float = portal.height(langkah)
	var nyambung := true
	while langkah.x < 26.9:
		var maju := langkah + Vector2(0.2, 0)
		var level: float = portal.height(maju, lantai, 0.0, langkah)
		if not is_finite(level):
			nyambung = false
			break
		langkah = maju
		lantai = level
	_same("langkah dari jalur tepi ke rumput", nyambung, true)
	_same("sisi air jalur tepi tetap tertahan", is_finite(portal.height(Vector2(21.4, 38.0))), false)
	_same("samping dermaga tetap air", is_finite(portal.height(Vector2(22.26, 48.0))), false)
	var tall_house := Vector2(-91.0, 21.0)
	_same("rumah Sabo tinggi", portal.barrier_rise(tall_house, 1.2) >= 1.8, true)
	_same("rumah Sabo tetap menahan saat lompat", is_finite(portal.height(tall_house, 1.2, 0.95)), false)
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
