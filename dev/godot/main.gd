extends Node3D
## Bejanjang Lok: jelajah kota. Angka mengikuti dev/game/src/world/main.js.
## Koordinat game (x, y) = 3D (x, tinggi, -y).

const Boot := preload("res://boot.gd")
const Hero := preload("res://hero.gd")
const Hud := preload("res://hud.gd")
const Online := preload("res://online.gd")

const THETA := deg_to_rad(-145.0)
const SPAN := 27.0
const ZOOM_MIN := 0.7
const ZOOM_MAX := 1.9
const SPEED := 2.65
## Radian per detik. Balik badan penuh sekitar seperempat detik.
const TURN_MAX := 16.0
const CROWD_LEG := 0.7
const FOLK_LEG := 0.76
const FOLK_SIZE := 0.745
const RUN_SPEED := 5.0
## Tekan lompat sesaat sebelum mendarat tetap dihitung.
const JUMP_EARLY := 0.16
const SETTINGS := "user://bejanjang_lok.cfg"
const BIRDS := 4
const INK := 0x192237
const BROWN := 0x693528
const SKIN := 0xf1b779
## Isi kota dari kota/<id>/kota.json (ikut paket unduhan, bukan kode).
## Penjual (`sells`) diam di lapaknya, warga lain mondar-mandir.
var _data := Boot.city()
var _city_id := Boot.city_id()
## Posisi terakhir disimpan per kota.
var _place := "tempat-" + _city_id
var _north: Array = _data.north
var _south: Array = _data.south
var _canal: Array = _data.canal
var _bridges: Array = _data.bridges
var _balai_x: Array = _data.balai_x
var _balai_y: float = _data.balai_y
var _lamps: Array = _data.lamps
var _walls: Array = _data.walls
var _trails: Array = _data.trails
var _people: Array = _data.people
var _walkers := int(_data.walkers)
var _blocks: Array[MeshInstance3D] = []
var _solids: Array[TriangleMesh] = []
var _city := ShaderMaterial.new()
var _city_cut := ShaderMaterial.new()
var _cut := 0.0
var _cam := Camera3D.new()
var _back := Vector3.BACK
## Sudut dan zoom kamera: nilai sekarang mengejar tujuan (`_goal`) secara halus.
var _theta := THETA
var _theta_goal := THETA
var _zoom := 1.0
var _grass := preload("res://rumput/taman.gd").new()
var _zoom_goal := 1.0
var _crowd: MultiMesh
var _crowd_at := PackedVector2Array()
var _crowd_turn := PackedFloat32Array()
var _crowd_phase := PackedFloat32Array()
var _folk: MultiMesh
var _folk_at := PackedVector2Array()
var _folk_turn := PackedFloat32Array()
var _folk_time := PackedFloat32Array()
var _folk_phase := PackedFloat32Array()
var _birds := MultiMesh.new()
var _hero := Hero.new()
var _ring := MeshInstance3D.new()
var _cfg := ConfigFile.new()
var _hud := Hud.new()
var _online := Online.new()
var _music := AudioStreamPlayer.new()
var _chirp := AudioStreamPlayer.new()
var _pos := Vector2(_data.start[0], _data.start[1])
var _vel := Vector2.ZERO
var _spin := 0.0
var _follow := _pos
var _visual_floor := 0.15
var _floor := 0.15
var _surfaces := {}
var _takeoff := 0.0
const STEP := 0.41
const SOLE := 0.035
var _jump := -1.0
var _jump_again := false
var _time := 0.0
var _frames := 0
var _window := 0.0
var _worst := 0.0


const Portal = preload("res://portal.gd")
var _portal: Portal
var _sabo := false
var _local_nodes: Array[Node3D] = []

func _ready() -> void:
	# Sama di Android (layar 60 Hz) dan iPhone 120 Hz.
	Engine.max_fps = 60
	_setup_light()
	_setup_map()
	_grass.position = Vector3(PLAZA_CENTER.x,0.452,-PLAZA_CENTER.y)
	add_child(_grass)
	_cfg.load(SETTINGS)
	_restore()
	_visual_floor = _floor
	_setup_crowd()
	_setup_folk()
	_setup_birds()
	add_child(_hero)
	_setup_ring()
	add_child(_online)
	_online.start(self)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.1
	_cam.far = 170.0
	add_child(_cam)
	var layer := CanvasLayer.new()
	layer.add_child(_hud)
	add_child(layer)
	_hud.jump_pressed.connect(_start_jump)
	_hud.sound_pressed.connect(func(): _set_sound(not _hud.sound_on, true))
	_hud.exit_pressed.connect(func():
		_save_place()
		Boot.leave(get_tree()))
	for id: String in _hud.hints:
		_hud.hints[id] = not _cfg.get_value("petunjuk", id, false)
	_hud.hint_done.connect(func(id: String):
		_cfg.set_value("petunjuk", id, true)
		_cfg.save(SETTINGS))
	_hud.view_pressed.connect(func(): _theta_goal += PI / 2)
	_hud.zoomed.connect(func(f: float): _zoom_goal = clampf(_zoom_goal * f, ZOOM_MIN, ZOOM_MAX))
	_hud.chat_submitted.connect(_online.send_chat)
	_online.chat_received.connect(_on_chat)
	_setup_self_tag()
	_setup_audio()
	if _city_id == "sambas":
		_portal = Portal.new()
		add_child(_portal)
	_show_logo()


func _setup_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.hex(0xb6e7eeff)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.hex(0xe6e6e8ff)
	env.ambient_light_energy = 0.62
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color.hex(0xfff3deff)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 170.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-55, 90, 28), Vector3.ZERO)


func _setup_map() -> void:
	var map: Node3D = load(Boot.city_file("map.scn")).instantiate()
	_walls.append_array(map.get_meta("walls"))
	_prepare_surfaces(map)
	_city.shader = load("res://shaders/city.gdshader")
	_city_cut.shader = load("res://shaders/city_cut.gdshader")
	var river := ShaderMaterial.new()
	river.shader = load("res://shaders/river.gdshader")
	river.set_shader_parameter("bank_map", _shoreline())
	for mi: MeshInstance3D in map.get_children():
		mi.material_override = river if mi.name == "Sungai" else _city
		if String(mi.name).begins_with("Blok"):
			_blocks.append(mi)
			_solids.append(mi.mesh.generate_triangle_mesh())
	_local_nodes.append(map)
	add_child(map)


func _setup_audio() -> void:
	for pair in [[_music, "musik", 0.48], [_chirp, "burung", 0.65]]:
		var player: AudioStreamPlayer = pair[0]
		var stream: AudioStreamMP3 = load("res://baked/%s.mp3" % pair[1])
		stream.loop = true
		player.stream = stream
		player.volume_db = linear_to_db(pair[2])
		add_child(player)
	_set_sound(_cfg.get_value("suara", "aktif", true), false)


func _set_sound(on: bool, save: bool) -> void:
	_hud.sound_on = on
	for player: AudioStreamPlayer in [_music, _chirp]:
		if not player.playing:
			player.play()
		player.stream_paused = not on
	if save:
		_cfg.set_value("suara", "aktif", on)
		_cfg.save(SETTINGS)


## Lanjut dari tempat terakhir. Dipanggil sebelum warga ada, jadi hanya
## peta yang menentukan apakah titik itu masih bisa dipijak.
func _restore() -> void:
	var at: Variant = _cfg.get_value(_place, "posisi", false)
	if at is Vector2 and at.is_finite():
		# Geser posisi lama yang tersimpan di balik pintu ke ujung tangga.
		if _mosque_blocked(at.x, at.y):
			var offset: Vector2 = at - Vector2(29,-4)
			if absf(offset.x) < 2.5 and absf(offset.y) > 10.9:
				at.y = -4 + signf(offset.y)*15.16
			elif absf(offset.y) < 2.5 and absf(offset.x) > 13.5:
				at.x = 29 + signf(offset.x)*17.16
		if _cannon_blocked(at,0.32):
			at.y = -6.15
		var saved := float(_cfg.get_value(_place, "tinggi", 1.55))
		_floor = _ground(at, saved + STEP)
		if _walkable(at.x, at.y, 0.0):
			_pos = at
			_follow = at
	_floor = _ground(_pos, _floor + STEP)
	_zoom_goal = clampf(float(_cfg.get_value(_place, "zoom", 1.0)), ZOOM_MIN, ZOOM_MAX)
	_zoom = _zoom_goal
	_theta_goal = THETA + posmod(int(_cfg.get_value(_place, "sudut", 0)), 4) * PI / 2
	_theta = _theta_goal


func _save_place() -> void:
	if _sabo: return
	_cfg.set_value(_place, "posisi", _pos)
	_cfg.set_value(_place, "tinggi", _floor)
	_cfg.set_value(_place, "zoom", _zoom_goal)
	_cfg.set_value(_place, "sudut", posmod(roundi((_theta_goal - THETA) / (PI / 2)), 4))
	_cfg.save(SETTINGS)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready():
		_save_place()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready() and Boot.reopened():
		if Boot.city_id() == _city_id:
			if not _sabo: _online.start(self)
		else:
			get_tree().change_scene_to_file.call_deferred(Boot.SCENE)


## Penanda pemain. Membesar saat kamera menjauh supaya tetap terlihat.
var _ring_prev := Vector3(INF, INF, INF)
var _ring_wide := -1.0
var _ring_area := false
var _ring_road: TriangleMesh
var _ring_grid := PackedFloat32Array()

# Gunakan geometri asli agar posisi mengikuti tikungan, marka dan trotoar.
func _road_mesh() -> TriangleMesh:
	var faces := PackedVector3Array()
	for node in _portal.tujuan.find_children("*","MeshInstance3D",true,false):
		var m := node as MeshInstance3D
		if String(m.name).begins_with("Raya") or m.name == "JembatanLantai":
			faces.append_array(m.transform * m.mesh.get_faces())
	var road := TriangleMesh.new()
	if not faces.is_empty():
		road.create_from_faces(faces)
	return road


func _ring_height(p: Vector2) -> float:
	if _sabo:
		var ray := Vector3(p.x, _floor + 0.32, -p.y)
		var hit := _ring_road.intersect_segment(ray, ray - Vector3.UP * 0.76)
		if not hit.is_empty():
			return hit.position.y
		var level := _portal.height(p, _floor)
		if is_finite(level) and absf(level-_floor) < 0.45:
			return level - SOLE
		return _floor - SOLE
	var ground := _ground(p, _floor + STEP)
	return clampf(ground - SOLE, _floor - 0.54, _floor + 0.42)


func _update_ring() -> void:
	var wide := maxf(1.0, 1.0 / _zoom)
	var center := Vector3(_pos.x, _floor, -_pos.y)
	_ring.position = center + Vector3.UP * 0.034
	_ring.scale = Vector3(wide, 1.0, wide)
	if _ring_area == _sabo and _ring_prev.is_equal_approx(center) and is_equal_approx(wide,_ring_wide):
		return
	_ring_area = _sabo
	_ring_prev = center
	_ring_wide = wide
	if _sabo and _ring_road == null:
		_ring_road = _road_mesh()
	_ring_grid.resize(81)
	for z in 9:
		for x in 9:
			var at := _pos + Vector2(x-4,4-z) * (1.7 * wide / 8.0)
			_ring_grid[z*9+x] = _ring_height(at) - _floor
	_ring.material_override.set_shader_parameter("contour",_ring_grid)


func _setup_ring() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 1.7)
	plane.subdivide_width = 7
	plane.subdivide_depth = 7
	_ring.extra_cull_margin = 0.7
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ring.gdshader")
	mat.set_shader_parameter("core", Hud.GOLD)
	mat.set_shader_parameter("edge", Color.hex(0x0b3a40ff))
	_ring.mesh = plane
	_ring.material_override = mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## Logo menutupi patah-patah saat GPU menyiapkan shader pertama kali.
func _show_logo() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	_hud.input_locked = true
	var bg := ColorRect.new()
	bg.color = Color.hex(0xc0e8e6ff)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := TextureRect.new()
	logo.texture = load("res://baked/logo.png")
	logo.mouse_filter = Control.MOUSE_FILTER_STOP
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 90)
	bg.add_child(logo)
	layer.add_child(bg)
	add_child(layer)
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(bg, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		_hud.input_locked = false
		layer.queue_free()
	)


func _bank(p: Array, x: float) -> float:
	var i := 1
	while i < p.size() - 1 and x > p[i][0]:
		i += 1
	var a: Array = p[i - 1]
	var b: Array = p[i]
	return a[1] + (x - a[0]) * float(b[1] - a[1]) / float(b[0] - a[0])


func _shoreline() -> ImageTexture:
	const N := 256
	var img := Image.create_empty(N, N, false, Image.FORMAT_RG8)
	for i in N:
		var x := (i + 0.5) * 224.0 / N - 112.0
		var left := -_bank(_north, x)
		var right := -_bank(_south, x)
		var canal := -_bank(_canal, x)
		for j in N:
			var z := (j + 0.5) * 224.0 / N - 112.0
			var river := minf(z - left, right - z)
			var fork := minf(minf(x - 22 - (z - 86) * 0.48, 40 + (z - 71) * 0.3 - x), z - 74 + (x - 22) * 5.0 / 6.0)
			var d := maxf(maxf(river, fork), 3 - absf(z - canal + 3))
			img.set_pixel(i, j, Color(clampf(d / 10.0, 0, 1), smoothstep(-3.0, 5.0, fork - river), 0))
	return ImageTexture.create_from_image(img)


func _setup_crowd() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1, 1]:
		_part(st, _box(0.16, 0.7, 0.22), Vector3(0.14 * side, 0.35, 0), INK, side, CROWD_LEG)
	_part(st, _cylinder(0.24, 0.29, 0.73, 7), Vector3(0, 1.05, 0), 0xffffff, 0, 0, 1)
	_part(st, _ball(0.243), Vector3(0, 1.59, 0), 0xe8a570)
	_part(st, _cylinder(0.238, 0.24, 0.19, 8), Vector3(0, 1.75, 0), INK, 0, 0, 2)
	_crowd = _people_mesh(st, _walkers)
	_crowd_at.resize(_walkers)
	_crowd_turn.resize(_walkers)
	_crowd_phase.resize(_walkers)


## NPC bernama: port dari `person` di main.js.
func _setup_folk() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1, 1]:
		_part(st, _box(0.28, 0.58, 0.3), Vector3(0.14 * side, 0.47, 0), INK, side, FOLK_LEG)
		_part(st, _box(0.3, 0.17, 0.42), Vector3(0.14 * side, 0.15, 0.05), BROWN, side, FOLK_LEG)
		_part(st, _box(0.23, 0.53, 0.37), Vector3(0.357 * side, 1.19, 0), 0xffffff, -side, 1.43, 1)
		_part(st, _box(0.2, 0.2, 0.29), Vector3(0.357 * side, 0.85, 0), SKIN, -side, 1.43)
		_part(st, _box(0.061, 0.076, 0.035), Vector3(0.128 * side, 1.91, 0.304), INK)
	_part(st, _cylinder(0.326, 0.37, 0.78, 8), Vector3(0, 1.17, 0), 0xffffff, 0, 0, 1)
	_part(st, _cylinder(0.39, 0.416, 0.37, 8), Vector3(0, 0.85, 0), 0x962234)
	for y in [0.704, 1.01]:
		_part(st, _cylinder(0.42, 0.42, 0.042, 8), Vector3(0, y, 0), 0xffc448)
	_part(st, _ball(0.342), Vector3(0, 1.88, 0), SKIN)
	_part(st, _cylinder(0.285, 0.339, 0.143, 8), Vector3(0, 2.066, 0), INK)
	_part(st, _cylinder(0.311, 0.338, 0.278, 8), Vector3(0, 2.25, 0), INK)
	_folk = _people_mesh(st, _people.size())
	for p in _people:
		_folk_at.append(Vector2(p.x, p.y))
		_folk_turn.append(-0.55)
		_folk_time.append(0.0)
		_folk_phase.append(0.0)


func _people_mesh(st: SurfaceTool, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = count
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/walker.gdshader")
	_add_multimesh(mm, mat, 6.0)
	return mm


func _setup_birds() -> void:
	_birds.transform_format = MultiMesh.TRANSFORM_3D
	_birds.mesh = _box(0.19, 0.105, 0.79)
	_birds.instance_count = BIRDS * 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.hex((INK << 8) | 0xff)
	_add_multimesh(_birds, mat, 50.0)


func _add_multimesh(mm: MultiMesh, mat: Material, height: float) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-70, -1, -60), Vector3(140, height, 120))
	_local_nodes.append(node)
	add_child(node)


func _custom(swing: float, shirt: String) -> Color:
	var c := Color.html(shirt)
	return Color(swing, c.r, c.g, c.b)


## Sudut ayun kaki warga. Fase maju menurut jarak tempuh, jadi kaki tidak
## meluncur dan berhenti saat orangnya berhenti.
func _swing(phases: PackedFloat32Array, j: int, speed: float, leg: float, dt: float) -> float:
	var wide := 0.42 * clampf(speed / 0.7, 0.0, 1.0)
	if wide > 0.02:
		phases[j] = fmod(phases[j] + dt * speed / (leg * wide), TAU)
	return wide * sin(phases[j] + j)


func _box(w: float, h: float, d: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(w, h, d)
	return m


func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	return m


func _ball(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 7
	m.rings = 3
	return m


## Arti `swing`, `pivot`, dan `role` ada di shaders/walker.gdshader.
func _part(st: SurfaceTool, mesh: PrimitiveMesh, at: Vector3, color: int, swing := 0.0, pivot := 0.0, role := 0) -> void:
	var a := mesh.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, idx.size(), 3):
		var flat := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]]).normalized()
		for k in 3:
			st.set_normal(flat)
			st.set_color(Color.hex((color << 8) | 0xff))
			st.set_uv(Vector2(swing, role))
			st.set_uv2(Vector2(pivot, 0))
			st.add_vertex(v[idx[t + k]] + at)


func _start_jump() -> void:
	if _portal and (_portal.sibuk or _portal.panel.visible): return
	if _jump < 0.0:
		_takeoff = _floor
		_jump = 0.0
		_hero.launch(_vel.length())
		Input.vibrate_handheld(18)
	elif _jump > _hero.touch_down - JUMP_EARLY:
		_jump_again = true


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		_start_jump()


## Pagar, taman, lampu, dan balai: port dari `garden` di systems/physics.js.
func _garden(x: float, y: float, r: float, _air: float) -> bool:
	var a := absf(x + 9)
	if a > 3.12 - r and a < 31.7 + r and absf(y - 10.95) < r + 0.23:
		return true
	if a > 3.53 - r and a < 21.65 + r and absf(y + 26) < r + 0.25:
		return true
	if absf(a - 3.65) < 0.94 + r and (absf(y - 13) < 2 + r or absf(y + 29) < 2 + r):
		return true
	if absf(a - 3.35) < 0.25 + r and _lamps.any(func(b): return absf(y - b) < 0.25 + r):
		return true
	for c in _balai_x:
		var u := absf(x - c)
		var v := absf(y - _balai_y)
		if absf(u - 3.8) < r + 0.1 and v < 2.9 + r:
			return true
		if absf(v - 2.8) < r + 0.1 and u > 1.78 - r and u < 3.8 + r:
			return true
	return _cannon_blocked(Vector2(x,y),r)


const PLAZA_CENTER := Vector2(-9,-1)


# Dua cakram 48 sisi pada mesh Tiang dan meriam. Ikuti sisi datar di tepi.
func _plaza_height(at: Vector2) -> float:
	var q := at - PLAZA_CENTER
	if q.length_squared() > 43.57:
		return 0.0
	var angle := fposmod(q.angle(), TAU / 48.0) - PI / 48.0
	var radius := q.length() * cos(angle) / cos(PI / 48.0)
	if radius <= 6.37:
		return 0.45
	return 0.35 if radius <= 6.6 else 0.0


func _cannon_blocked(at: Vector2, r: float) -> bool:
	var q := (at - PLAZA_CENTER).abs()
	if q.x > 4.1 or q.y > 4.63+r:
		return false
	# Penopang miring dari tiang ke empat sudut taman.
	var brace := Geometry2D.get_closest_point_to_segment(q, Vector2(2.52,2.52), Vector2(3.3,3.3))
	if q.distance_squared_to(brace) < (0.16+r)*(0.16+r):
		return true
	var z := PLAZA_CENTER.y - at.y
	var dx := minf(absf(q.x-1.0),absf(q.x-3.0))
	if dx < 0.36+r and absf(z-3.0) < 0.5+r:
		return true
	# Laras lebih panjang dari dudukan. Sisakan jalan di antara meriam.
	var dz := z - clampf(z,1.96,4.33)
	return dx*dx + dz*dz < (0.29+r)*(0.29+r)


func _npc_ground(at: Vector2) -> float:
	return maxf(0.13, _plaza_height(at) + SOLE)


# Pintu tertutup menonjol 0.125 dari serambi. Tambahkan ruang untuk avatar.
func _mosque_blocked(x: float, y: float) -> bool:
	var dx := absf(x - 29.0)
	var dy := absf(y + 4.0)
	return (dx < 5.84 and dy < 15.06) or (dy < 5.84 and dx < 17.06)


func _walkable(x: float, y: float, air: float) -> bool:
	var at := Vector2(x, y)
	if _floor < 5.7 and _mosque_blocked(x, y):
		return false
	if air < 1.75:
		# Hanya menahan langkah yang mendekat, supaya pemain tidak terkunci.
		for p in _folk_at:
			var d := at.distance_to(p)
			if d < 0.79 and d < _pos.distance_to(p):
				return false
		for p in _crowd_at:
			var d := at.distance_to(p)
			# Lebih kecil dari jarak dorong 0.75 di _live_crowd, supaya warga
			# menyingkir dan pelari tidak berhenti mendadak.
			if d < 0.6 and d < _pos.distance_to(p):
				return false
	if absf(x) > 106 or y > 113 or y < -109:
		return false
	if x >= 22 + (-86 - y) * 0.48 and x <= 40 + (-71 - y) * 0.3 and y >= -111 and y <= -86 + (x - 22) * 5.0 / 6.0 + 12:
		return false
	if y < _bank(_north, x) + 0.42 and y > _bank(_south, x) - 0.42:
		return absf(x + 9) < 1.86 and y >= -37.85 and y <= -30.5
	if _garden(x, y, 0.32, air):
		return false
	var q := y - _bank(_canal, x)
	if q > -0.3 and q < 6.3 and not _bridges.any(func(u): return absf(x - u) < 2.05):
		return false
	# Dinding lama mencakup teras. Buka hanya tapak pijakan asli.
	for w in _walls:
		if absf(x - w[0]) < w[2] + 0.02 and absf(y - w[1]) < w[3] + 0.02:
			if not _surfaces.is_empty():
				if w[0] == -9 and w[1] == 37 and y < 25.65 and _hit("Istana", at, 1.35) > 1.26:
					continue
				if w[0] == 29 and w[1] == -4 and _hit("Serambi", at, 1.53) > 0.0:
					if absf(x - 29) > 13.55 or absf(y + 4) > 10.95:
						continue
				if is_equal_approx(w[2], 3.7) and _hit("Rumah", at, 1.29) > 0.0:
					if maxf(absf(x-w[0]), absf(y-w[1])) > 3.21:
						continue
				if _floor > 2.0 and _upper(at, _floor + STEP) >= _floor - STEP:
					continue
			return false
	return true


func _prepare_surfaces(map: Node3D) -> void:
	var data: Dictionary = map.get_meta("surfaces", {})
	for key in data:
		var mesh := TriangleMesh.new()
		if mesh.create_from_faces(data[key]):
			_surfaces[key] = mesh
	if _surfaces.is_empty():
		push_warning("Bake ulang peta dengan tools/bake.gd untuk mengaktifkan pijakan.")


func _hit(key: String, at: Vector2, top: float) -> float:
	var mesh: TriangleMesh = _surfaces.get(key)
	if mesh == null:
		return -INF
	var hit := mesh.intersect_segment(Vector3(at.x, top, -at.y), Vector3(at.x, -32.0, -at.y))
	return hit.position.y if not hit.is_empty() else -INF


func _upper(at: Vector2, top: float) -> float:
	return maxf(_hit("Atap", at, top), _hit("Lantai", at, top))


func _ground(at: Vector2, top: float) -> float:
	var plaza := _plaza_height(at)
	if plaza > 0.0 and top < 2.5:
		return plaza + SOLE
	if _surfaces.is_empty():
		return _legacy_floor(at)
	var dock := _hit("Dermaga", at, 0.3)
	if dock > -INF:
		return dock + SOLE
	if absf(at.x + 9) <= 2.3 and at.y <= -30.57 and at.y >= -38.22:
		# Celah sempit antar papan.
		return lerpf(0.16, -0.20, clampf((-at.y-30.8)/7.2, 0, 1)) + SOLE
	var h := _hit("Daratan", at, top)
	for key in ["Istana", "Serambi", "Rumah", "Masjid", "Jembatan", "Balai"]:
		var limit := 1.54 if key == "Serambi" else 1.32
		h = maxf(h, _hit(key, at, limit))
	for key in ["Tangga", "Atap", "Lantai"]:
		h = maxf(h, _hit(key, at, top))
	return (h if h > -INF else 0.11) + SOLE


func _advance(delta: Vector2, air: float) -> bool:
	var count := maxi(1, ceili(delta.length() / 0.14))
	for i in count:
		var next := _pos + delta / count
		if _sabo:
			var level := _portal.height(next, _floor)
			if not is_finite(level) or absf(level-_floor)>_portal.data.beda_langkah: return false
			_floor = level
			_pos = next
			continue
		if not _walkable(next.x, next.y, air):
			return false
		var reach := maxf(_floor + STEP, _takeoff + air if air > 0 else _floor)
		var h := _ground(next, reach)
		if h > reach + 0.001 or _floor - h > 0.60:
			return false
		_pos = next
		_floor = h
	return true


func _legacy_floor(at: Vector2) -> float:
	if absf(at.y - _bank(_canal, at.x) - 3) < 5 and _bridges.any(func(u): return absf(at.x - u) < 2.35):
		return 0.48
	if absf(at.y - _balai_y) < 3 and _balai_x.any(func(c): return absf(at.x - c) < 4):
		return 0.52
	return 0.15


func _process(dt: float) -> void:
	var step := minf(dt, 0.083)
	_time += step
	if not _sabo:
		_live_crowd(step)
		_live_folk(step)
		_live_birds()
	_theta = lerpf(_theta, _theta_goal, 1.0 - exp(-12.0 * step))
	_zoom = lerpf(_zoom, _zoom_goal, 1.0 - exp(-18.0 * step))
	_back = Vector3(-260 * sin(_theta), 183.85, 260 * cos(_theta)).normalized()
	_cam.size = SPAN / _zoom
	_move(step)
	_follow = _follow.lerp(_pos, 1.0 - exp(-15.0 * step))
	# Ortho: jarak kamera tidak mengubah gambar. Dekat = bayangan lebih tajam.
	var target := Vector3(_follow.x, 1.0 + _visual_floor, -_follow.y)
	_cam.look_at_from_position(target + _back * 85.0, target)
	if not _sabo: _reveal(step)
	# Bar chat tampil selama sesi online diminta. Kirim tetap menunggu soket hidup.
	_hud.set_chat_enabled(not _sabo and not Boot.relay_url().is_empty())
	if not _sabo: _tag_people()
	_tag_self()
	if OS.has_feature("uji") or OS.has_feature("editor") or OS.has_environment("BEJANJANG_LOK_UJI"):
		_report(dt)


func _move(dt: float) -> void:
	if _portal and _portal.sibuk: return
	var d := _hud.direction
	if d == Vector2.ZERO and not _hud.typing():
		d = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var want := Vector2(d.x * cos(_theta) - d.y * sin(_theta), -d.x * sin(_theta) - d.y * cos(_theta))
	var running := _hud.running or Input.is_key_pressed(KEY_SHIFT)
	want *= RUN_SPEED if running else SPEED
	if _jump >= 0.0:
		_jump += dt
		if _jump >= _hero.duration or (_jump_again and _jump >= _hero.touch_down):
			_jump = -1.0
			if _jump_again:
				_jump_again = false
				_start_jump()
	var air := _hero.altitude(_jump)
	# Lari butuh ancang-ancang; jalan dan berhenti tetap sigap.
	var grip := 9.0 if running else 16.0
	if air > 0.0:
		grip = 3.1 if want != Vector2.ZERO else 0.65
	_vel = _vel.lerp(want, 1.0 - exp(-grip * dt))
	var from := _pos
	if not _advance(Vector2(_vel.x * dt, 0), air):
		_vel.x = 0.0
	if not _advance(Vector2(0, _vel.y * dt), air):
		_vel.y = 0.0
	if _vel.length() > 0.1:
		# Putaran dibatasi supaya badan berbalik, bukan berpindah arah sekejap.
		var off := angle_difference(_hero.rotation.y, atan2(_vel.x, -_vel.y))
		_spin = lerpf(_spin, clampf(off * 16.0, -TURN_MAX, TURN_MAX), 1.0 - exp(-40.0 * dt))
	else:
		_spin = lerpf(_spin, 0.0, 1.0 - exp(-20.0 * dt))
	_hero.rotation.y = wrapf(_hero.rotation.y + _spin * dt, -PI, PI)
	if air > 0.0:
		air = maxf(0.0, _takeoff + air - _floor)
	# Turun dengan lembut. Saat naik jangan pernah berada di bawah pijakan.
	_visual_floor = maxf(_floor, lerpf(_visual_floor, _floor, 1.0 - exp(-32.0 * dt)))
	var feet := maxf(_visual_floor, _floor + air)
	_hero.position = Vector3(_pos.x, feet, -_pos.y)
	if not _sabo: _grass.ikuti(_hero.position,_zoom)
	_update_ring()
	_hero.animate(dt, from.distance_to(_pos) / dt if dt > 0.0 else 0.0, _jump)
	if not _sabo: _online.tick(dt, _pos, feet, _hero.rotation.y, _jump >= 0.0)


func _live_crowd(dt := 0.0) -> void:
	for j in _walkers:
		var r: Array = _trails[j % _trails.size()]
		var pace := 0.12 + 0.02 * (j % 4)
		var f := 0.5 + 0.49 * sin(_time * pace + j * 2.34)
		# Laju bertanda di sepanjang jalur: negatif = sedang berjalan pulang.
		var rate := 0.49 * pace * cos(_time * pace + j * 2.34)
		var course := Vector2(r[2] - r[0], r[3] - r[1])
		var speed := absf(rate) * course.length()
		var at := Vector2(r[0] + (r[2] - r[0]) * f + (j % 3) * 0.39, r[1] + (r[3] - r[1]) * f)
		var gap := at - _pos
		if gap.length() < 0.75:
			at = _pos + (gap.normalized() if gap != Vector2.ZERO else Vector2.RIGHT) * 0.75
		if _cannon_blocked(at,0.30):
			at = _crowd_at[j]
		_crowd_at[j] = at
		course *= signf(rate)
		var face := atan2(course.x, -course.y)
		_crowd_turn[j] = lerp_angle(_crowd_turn[j], face, 1.0 - exp(-5.0 * dt)) if dt > 0.0 else face
		var swing := _swing(_crowd_phase, j, speed, CROWD_LEG, dt)
		_crowd.set_instance_custom_data(j, _custom(swing, _data.shirts[j % _data.shirts.size()]))
		# Badan turun saat kaki terbuka, jadi telapak tetap di tanah.
		_crowd.set_instance_transform(j, Transform3D(Basis(Vector3.UP, _crowd_turn[j]),
			Vector3(at.x, _npc_ground(at) - CROWD_LEG * (1.0 - cos(swing)), -at.y)))


func _live_folk(dt: float) -> void:
	for j in _people.size():
		var p: Dictionary = _people[j]
		var was := _folk_at[j]
		var walking: bool = not p.sells and _folk_at[j].distance_to(_pos) >= 3.6
		if walking:
			_folk_time[j] += dt * 0.53
			var t := _folk_time[j] + j * 0.5
			var goal := Vector2(p.x + 2.05 * sin(t), p.y + 0.47 * cos(t))
			var next := _folk_at[j].lerp(goal, 1.0 - exp(-4.0 * dt))
			if not _cannon_blocked(next,0.30):
				_folk_at[j] = next
			_folk_turn[j] = lerp_angle(_folk_turn[j], atan2(2.05 * cos(t), 0.47 * sin(t)), 1.0 - exp(-10.0 * dt))
		elif not p.sells:
			var gap := _pos - _folk_at[j]
			_folk_turn[j] = lerp_angle(_folk_turn[j], atan2(gap.x, -gap.y), 1.0 - exp(-10.0 * dt))
		var swing := _swing(_folk_phase, j, was.distance_to(_folk_at[j]) / maxf(dt, 0.001), FOLK_LEG * FOLK_SIZE, dt)
		_folk.set_instance_custom_data(j, _custom(swing, p.shirt))
		_folk.set_instance_transform(j, Transform3D(
			Basis(Vector3.UP, _folk_turn[j]).scaled(Vector3.ONE * FOLK_SIZE),
			Vector3(_folk_at[j].x, _npc_ground(_folk_at[j]) - FOLK_LEG * FOLK_SIZE * (1.0 - cos(swing)), -_folk_at[j].y)))


func _live_birds() -> void:
	for i in BIRDS:
		var x := 40 * sin(_time * 0.15 + i * 0.23) - 10
		var y := 24 * cos(_time * 0.17) + i * 2
		var h := 17 + sin(_time + i) + 18 * smoothstep(-5.0, 11.0, x)
		for k in 2:
			var side := k * 2 - 1
			_birds.set_instance_transform(i * 2 + k, Transform3D(
				Basis(Vector3.RIGHT, side * sin(_time * 7 + i) * 0.63), Vector3(x, h, -y - side * 0.34)))


## Lubangi bangunan yang menutupi pemain, hanya pada petak yang terlibat.
func _reveal(dt: float) -> void:
	var chest := _hero.position + Vector3(0, 0.95, 0)
	var eye := chest + _back * 80.0
	var hidden := false
	var near: Array[bool] = []
	for i in _blocks.size():
		var box := _blocks[i].get_aabb()
		near.append(box.grow(3.0).intersects_segment(chest, eye) != null)
		if near[i] and not hidden and box.intersects_segment(chest, eye) != null:
			hidden = not _solids[i].intersect_segment(chest, eye).is_empty()
	_cut = move_toward(_cut, 1.0 if hidden else 0.0, dt * 5.0)
	_city_cut.set_shader_parameter("hero", chest)
	_city_cut.set_shader_parameter("cut", _cut)
	# Selama logo tampil semua petak memakai varian lubang, supaya shader-nya
	# sudah siap dan tidak patah saat pertama kali dipakai.
	var warming := _time < 0.5
	for i in _blocks.size():
		var mat := _city_cut if warming or (_cut > 0.0 and near[i]) else _city
		if _blocks[i].material_override != mat:
			_blocks[i].material_override = mat


var _self_tag := Label3D.new()


func _setup_self_tag() -> void:
	_self_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_self_tag.font_size = 28
	_self_tag.pixel_size = 0.012
	_self_tag.position = Vector3(0, 1.7, 0)
	_self_tag.modulate = Color.hex(0x192237ff)
	_hero.add_child(_self_tag)


func _on_chat(id: String, nama: String, text: String) -> void:
	_hud.add_chat_line(nama, text)
	if id == _online.self_id():
		_self_tag.text = text


func _tag_self() -> void:
	var line := _online.bubble(_online.self_id())
	_self_tag.text = line
	_self_tag.visible = not line.is_empty()


func _tag_people() -> void:
	_hud.tags.clear()
	var head := _cam.unproject_position(_hero.position + Vector3(0, 1.9, 0))
	var feet := _cam.unproject_position(_hero.position)
	_hud.hero_box = Rect2(head, feet - head).grow_individual(14, 4, 14, 4)
	for j in _people.size():
		var away := _folk_at[j].distance_to(_pos)
		if away > 17.0:
			continue
		var at := Vector3(_folk_at[j].x, 1.97 + _npc_ground(_folk_at[j]), -_folk_at[j].y)
		_hud.tags.append({
			at = _cam.unproject_position(at), name = _people[j].name,
			line = _people[j].line if away < 3.0 else "",
		})


func _report(dt: float) -> void:
	_frames += 1
	_window += dt
	_worst = maxf(_worst, dt)
	if _window < 1.0:
		return
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var line := "BJL %d fps  terburuk %.1f ms  cpu %.1f  gpu %.1f  lubang %.1f  draw %d  segitiga %dk" % [
		roundi(_frames / _window), _worst * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(view), _cut,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
	print(line)
	# iOS tidak meneruskan print ke konsol devicectl.
	if OS.has_feature("ios"):
		var file := FileAccess.open("user://fps.txt", FileAccess.READ_WRITE if _time > 2.0 else FileAccess.WRITE)
		if file:
			file.seek_end()
			file.store_line(line)
	_frames = 0
	_window = 0.0
	_worst = 0.0


func pindah_area(ke_sabo: bool) -> void:
	if ke_sabo:
		_save_place()
		_online._ws.close()
		_online._clear()
		_hud.tags.clear()
		_self_tag.hide()
	else:
		_online.start(self)
	_sabo = ke_sabo
	for child in _local_nodes:
		child.visible = not ke_sabo
	_grass.visible = not ke_sabo
	_pos = _portal.balik + Vector2(0,-4) if ke_sabo else Portal.BARAT + Vector2(4,0)
	_floor = _portal.height(_pos) if ke_sabo else _ground(_pos,0.6)
	_follow = _pos
	_visual_floor = _floor
	_vel = Vector2.ZERO
	_jump = -1.0
	_jump_again = false
	_hud._release(_hud._finger)
	_hud._held.clear()
	_hud._zoomers.clear()
	_hud.direction = Vector2.ZERO
	_hero.position = Vector3(_pos.x,_floor,-_pos.y)
	_update_ring()
