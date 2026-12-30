extends CanvasLayer
## Portal Keraton <-> Geratak Sabo. Peta Sabo ikut paket kota, bukan kode.

const BARAT := Vector2(-105, 1)
const Boot := preload("res://boot.gd")
var tujuan: Node3D
var lingkungan := preload("res://lingkungan.gd").new()
var data: Dictionary
var aktif := false
var terkunci := false
var sibuk := false
var tanda := Node3D.new()
var panel := PanelContainer.new()
var judul := Label.new()
var ya := Button.new()
var batal := Button.new()
var tirai := ColorRect.new()
var balik := Vector2.ZERO
var radius := 2.4
var game
var grid := {}
var jalur := {}


func _ready() -> void:
	game = get_parent()
	layer = 12
	game.add_child.call_deferred(tanda)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.10
	torus.outer_radius = 1.25
	torus.rings = 32
	torus.ring_segments = 6
	ring.mesh = torus
	var emas := StandardMaterial3D.new()
	emas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emas.albedo_color = Color("ffcf54")
	ring.material_override = emas
	tanda.add_child(ring)
	var tag := Label3D.new()
	tag.name = "Nama"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 46
	tag.pixel_size = 0.012
	tag.position.y = 2.55
	tag.modulate = Color("fff1ae")
	tag.outline_modulate = Color("103d38")
	tag.outline_size = 14
	tag.no_depth_test = true
	tanda.add_child(tag)
	_marker()
	add_child(panel)
	panel.add_theme_stylebox_override("panel", _style("103e3bf8"))
	var box := VBoxContainer.new()
	panel.add_child(box)
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_size_override("font_size", 18)
	box.add_child(judul)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for btn in [batal, ya]:
		row.add_child(btn)
		btn.custom_minimum_size = Vector2(112, 46)
		btn.add_theme_stylebox_override("normal", _style("ffd16b" if btn == ya else "24645c"))
		btn.add_theme_color_override("font_color", Color("123b36") if btn == ya else Color.WHITE)
		btn.focus_mode = Control.FOCUS_NONE
	batal.text = "Batal"
	ya.text = "Pindah"
	batal.pressed.connect(_cancel)
	ya.pressed.connect(_switch)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(0, 12)])
	tail.color = Color("103e3bf8")
	panel.add_child(tail)
	panel.resized.connect(func(): tail.position = Vector2(panel.size.x / 2, panel.size.y - 1))
	panel.hide()
	add_child(tirai)
	tirai.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tirai.color = Color("0a2c2c")
	tirai.hide()


func _style(hex: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(hex)
	s.set_corner_radius_all(16)
	s.set_content_margin_all(12)
	return s


func _marker() -> void:
	var p := balik if aktif else BARAT
	tanda.position = Vector3(p.x, 1.39 if aktif else 0.20, -p.y)
	tanda.get_node("Nama").text = "◆  Keraton" if aktif else "◆  Geratak Sabo'"


func terbuka() -> bool:
	return sibuk or panel.visible


## Tutup panel. `false` = tidak ada yang terbuka.
func back() -> bool:
	if not panel.visible:
		return false
	_cancel()
	return true


func _process(_dt: float) -> void:
	if aktif and not sibuk:
		lingkungan.tick(_dt, game._player.hero.global_position, game._cam.back, game._cam.zoom)
	if sibuk:
		return
	var dist: float = game._player.pos.distance_to(balik if aktif else BARAT)
	if dist > radius + 0.8:
		terkunci = false
		panel.hide()
	if dist < radius and not terkunci and not game._hud.typing() and not game._hud.input_locked:
		judul.text = "Kembali ke Keraton?" if aktif else "Pindah ke Geratak Sabo'?"
		ya.show()
		panel.show()
	if panel.visible:
		var screen := get_viewport().get_visible_rect().size
		var pt: Vector2 = game._cam.unproject_position(game._player.hero.position + Vector3.UP * 2.2)
		panel.position = (pt - Vector2(panel.size.x / 2, panel.size.y + 14)).clamp(Vector2(8, 8), screen - panel.size - Vector2(8, 8))


func _cancel() -> void:
	terkunci = true
	panel.hide()


func _input(e: InputEvent) -> void:
	if not panel.visible:
		return
	if e is InputEventScreenTouch and e.pressed and panel.get_global_rect().has_point(e.position):
		if ya.visible and ya.get_global_rect().has_point(e.position):
			_switch()
		elif batal.get_global_rect().has_point(e.position):
			_cancel()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and not game._hud.typing():
		if e.keycode == KEY_ESCAPE:
			_cancel()
		elif e.keycode == KEY_ENTER and ya.visible:
			_switch()
		else:
			return
		get_viewport().set_input_as_handled()


func _switch() -> void:
	if sibuk:
		return
	sibuk = true
	panel.hide()
	game._hud.input_locked = true
	game._hud._release(game._hud._finger)
	game._hud.direction = Vector2.ZERO
	tirai.show()
	tirai.modulate.a = 0
	await create_tween().tween_property(tirai, "modulate:a", 1.0, 0.2).finished
	if tujuan == null:
		var path := Boot.map_file("map-geratak-sabo.scn")
		if ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path)
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await get_tree().process_frame
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
				var scene: PackedScene = ResourceLoader.load_threaded_get(path)
				tujuan = scene.instantiate()
				data = tujuan.get_meta("sabo")
				index_map()
				_apply_river()
				game.add_child(tujuan)
				lingkungan.setup(tujuan, self)
	if tujuan != null:
		aktif = not aktif
		game.pindah_area(aktif)
		tujuan.visible = aktif
		_marker()
		terkunci = false
	else:
		judul.text = "Peta belum tersedia"
		ya.hide()
		panel.show()
		terkunci = true
	await create_tween().tween_property(tirai, "modulate:a", 0.0, 0.24).finished
	tirai.hide()
	game._hud.input_locked = false
	sibuk = false


func index_map() -> void:
	var gate: Dictionary = data.gerbang[0]
	balik = Vector2(gate.pos[0], gate.pos[1])
	radius = gate.jari
	for w in data.halang:
		var c := Vector2(w[0], w[1])
		var r: Vector2 = Vector2(w[2], w[3]) + Vector2.ONE * data.jari_badan
		_index(grid, c - r, c + r, w)
	for road in data.lantai:
		var r: Vector2 = Vector2.ONE * road.setengah
		for i in range(1, road.titik.size()):
			var a: Array = road.titik[i - 1]
			var b: Array = road.titik[i]
			var u := Vector2(a[0], a[1])
			var v := Vector2(b[0], b[1])
			_index(jalur, u.min(v) - r, u.max(v) + r, [u, v, a[2], b[2], road.setengah, road.nama == "raya"])


func _index(table: Dictionary, a: Vector2, b: Vector2, item: Array) -> void:
	for x in range(floori(a.x / 6), floori(b.x / 6) + 1):
		for y in range(floori(a.y / 6), floori(b.y / 6) + 1):
			var key := Vector2i(x, y)
			if not table.has(key):
				table[key] = []
			table[key].append(item)


func height(p: Vector2, feet: float = INF) -> float:
	var b: Array = data.batas
	if p.x < b[0] or p.x > b[2] or p.y < b[1] or p.y > b[3]:
		return -INF
	var key := Vector2i((p / 6).floor())
	# Pilih segmen terdekat di setiap lapisan secara terpisah.
	var h := -INF
	var deck := -INF
	var nearest := INF
	var road_distance := INF
	for s in jalur.get(key, []):
		var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		var distance := p.distance_squared_to(q)
		if distance > s[4] * s[4]:
			continue
		var t := q.distance_to(s[0]) / maxf(0.001, s[0].distance_to(s[1]))
		var level := lerpf(s[2], s[3], t)
		if s[5]:
			if distance < road_distance:
				road_distance = distance
				deck = level
		elif distance < nearest:
			nearest = distance
			h = level
	# Jalur bawah melintas di x=-30 dan x=29.5. Jangan berpindah
	# lapisan selama kaki masih berada pada bidang yang sama.
	if is_finite(deck):
		var overhead: bool = is_finite(feet) and deck - feet > data.tinggi_badan
		if not overhead and (not is_finite(h) or deck - h > data.beda_langkah or road_distance <= nearest):
			h = deck
	if h == -INF:
		var river: Dictionary = data.sungai
		if p.x > _bank_x(river.tepi_barat, p.y) - 0.32 and p.x < _bank_x(river.tepi_timur, p.y) + 0.32:
			return -INF
		h = data.tinggi_tanah
	for w in grid.get(key, []):
		if h + 0.05 < w[5] and h + data.tinggi_badan > w[4] and absf(p.x - w[0]) < w[2] + data.jari_badan and absf(p.y - w[1]) < w[3] + data.jari_badan:
			# Pagar di tikungan memakai kotak sejajar sumbu. Bagian
			# sudut kotaknya menonjol sampai ke aspal yang seharusnya bebas.
			if h == deck and road_distance < 3.55 * 3.55 and w[0] > 43.0 and w[0] < 62.0 and w[2] >= 0.75 and w[2] <= 1.14 and w[3] <= 0.95 and w[4] >= 1.49 and w[5] - w[4] < 1.6:
				continue
			return -INF
	return h + 0.035


# Sama dengan Keraton: RG8 pada ruang dunia -112..112.
# Merah menyimpan kedalaman visual. Hijau memilih aliran sepanjang Z.
func _river_banks() -> Image:
	const N := 256
	var banks: Dictionary = data.sungai
	var pixels := PackedByteArray()
	pixels.resize(N * N * 2)
	for row in N:
		var y := clampf(112.0 - (row + 0.5) * 224.0 / N, -60.0, 60.0)
		var west := _bank_x(banks.tepi_barat, y)
		var east := _bank_x(banks.tepi_timur, y)
		for col in N:
			var x := (col + 0.5) * 224.0 / N - 112.0
			var offset := 2 * (row * N + col)
			pixels[offset] = roundi(clampf(minf(x - west, east - x) * 25.5, 0, 255))
			pixels[offset + 1] = 255
	return Image.create_from_data(N, N, false, Image.FORMAT_RG8, pixels)


func _bank_x(points: Array, y: float) -> float:
	var i := 1
	while i < points.size() - 1 and y > points[i][0]:
		i += 1
	var a: Array = points[i - 1]
	var b: Array = points[i]
	return lerpf(a[1], b[1], inverse_lerp(a[0], b[0], y))


func _apply_river() -> void:
	var water := tujuan.find_child("Sungai", true, false) as MeshInstance3D
	if water == null:
		push_warning("Mesh Sungai Geratak Sabo tidak ditemukan.")
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/river.gdshader")
	mat.set_shader_parameter("bank_map", ImageTexture.create_from_image(_river_banks()))
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
