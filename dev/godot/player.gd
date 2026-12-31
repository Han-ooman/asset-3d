extends Node3D
## Pemain lokal: gerak, lompat, dan penandanya di kota.

## Efek gerak: step, jump, land, bump, atau tap.
signal acted(kind: String, strength: float)

const Hero := preload("res://hero.gd")
const Terrain := preload("res://terrain.gd")
const Townsfolk := preload("res://townsfolk.gd")
const Online := preload("res://online.gd")
const Palette := preload("res://palette.gd")

## Radian per detik. Balik badan penuh sekitar seperempat detik.
const TURN_MAX := 16.0
## Tekan lompat sesaat sebelum mendarat tetap dihitung.
const JUMP_EARLY := 0.16

var hero := Hero.new()
## Koordinat game (x, y) = 3D (x, tinggi, -y).
var pos: Vector2
var floor_y := 0.15
var visual_floor := 0.15
var takeoff := 0.0
## Detik sejak tombol lompat ditekan, atau -1.
var jump := -1.0
var vibrate := true
var _terrain: Terrain
var _townsfolk: Townsfolk
var _ring := MeshInstance3D.new()
var _tag := Online.name_tag()
var _vel := Vector2.ZERO
var _spin := 0.0
var _jump_again := false
var _touching := false
var _bump_wait := 0.0
var _stride := 0.0
## Portal Geratak Sabo. Null = masih di Keraton.
var _sabo = null
var _ring_road: TriangleMesh
var _ring_prev := Vector3(INF, INF, INF)
var _ring_wide := -1.0
var _ring_grid := PackedFloat32Array()


func _init(start: Vector2, terrain: Terrain, townsfolk: Townsfolk) -> void:
	pos = start
	_terrain = terrain
	_townsfolk = townsfolk
	hero.add_child(_tag)
	add_child(hero)
	add_child(_ring)


func _ready() -> void:
	visual_floor = floor_y
	# Penanda pemain. Membesar saat kamera menjauh supaya tetap terlihat.
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 1.7)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ring.gdshader")
	mat.set_shader_parameter("core", Palette.GOLD)
	mat.set_shader_parameter("edge", Color.hex(0x0b3a40ff))
	_ring.mesh = plane
	_ring.material_override = mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.extra_cull_margin = 0.7
	_ring_grid.resize(81)
	mat.set_shader_parameter("contour", _ring_grid)


## Lanjut dari tempat terakhir bila titik itu masih bisa dipijak.
func restore(at: Variant, saved: float) -> void:
	if at is Vector2 and at.is_finite():
		at = _terrain.unstick(at)
		floor_y = _terrain.ground(at, saved + Terrain.STEP)
		if walkable(at.x, at.y, 0.0):
			pos = at
	floor_y = _terrain.ground(pos, floor_y + Terrain.STEP)


func start_jump() -> void:
	if jump < 0.0:
		takeoff = floor_y
		jump = 0.0
		hero.launch(_vel.length())
		acted.emit("jump", 1.0)
		if vibrate:
			Input.vibrate_handheld(18)
	elif jump > hero.touch_down - JUMP_EARLY:
		_jump_again = true


func walkable(x: float, y: float, air: float) -> bool:
	if _sabo:
		return is_finite(_sabo.height(Vector2(x, y), floor_y, air, pos))
	# Di tanah badan warga menahan. Kaki sudah naik: boleh lewat.
	if air <= 0.0 and _townsfolk.blocks(pos, Vector2(x, y)):
		return false
	if _terrain.walkable(x, y, floor_y, air):
		return true
	# Mendarat di atas pagar: boleh melangkah keluar.
	return air <= 0.0 and _terrain.fence_blocked(pos.x, pos.y, 0.32) and not _terrain.fence_blocked(x, y, 0.32) and _terrain.walkable(x, y, floor_y, Terrain.FENCE_RISE)


func advance(delta: Vector2, air: float) -> bool:
	var count := maxi(1, ceili(delta.length() / 0.14))
	for i in count:
		var next := pos + delta / count
		if _sabo:
			var level: float = _sabo.height(next, floor_y, air, pos)
			if not is_finite(level) or absf(level - floor_y) > _sabo.data.beda_langkah:
				return false
			pos = next
			floor_y = level
			continue
		if not walkable(next.x, next.y, air):
			return false
		var reach := maxf(floor_y + Terrain.STEP, takeoff + air if air > 0 else floor_y)
		var h := _terrain.ground(next, reach)
		if h > reach + 0.001 or floor_y - h > 0.60:
			return false
		pos = next
		floor_y = h
	return true


## Pindah area: posisi baru, kecepatan dan lompatan direset.
func place(at: Vector2, height: float, sabo = null) -> void:
	_sabo = sabo
	pos = at
	floor_y = height
	visual_floor = height
	_vel = Vector2.ZERO
	jump = -1.0
	_jump_again = false
	_ring_road = null
	_ring_prev = Vector3(INF, INF, INF)
	hero.position = Vector3(at.x, height, -at.y)


## `heading` = arah di koordinat game, panjang 0..1.
func move(dt: float, heading: Vector2, running: bool, zoom: float) -> void:
	var want := heading * (Hero.RUN_SPEED if running else Hero.WALK_SPEED)
	if jump >= 0.0:
		var before := jump
		jump += dt
		if before < hero.touch_down and jump >= hero.touch_down:
			acted.emit("land", 1.0)
		if jump >= hero.duration or (_jump_again and jump >= hero.touch_down):
			jump = -1.0
			# Lompat beruntun memakai fase setelah menapak, bukan fase lama.
			hero.plant()
			if _jump_again:
				_jump_again = false
				start_jump()
	var air := hero.altitude(jump)
	# Lari butuh ancang-ancang; jalan dan berhenti tetap sigap.
	var grip := 9.0 if running else 16.0
	if air > 0.0:
		grip = 3.1 if want != Vector2.ZERO else 0.65
	_vel = _vel.lerp(want, 1.0 - exp(-grip * dt))
	var from := pos
	var impact := 0.0
	var speed_in := _vel.length()
	var rise := 0.0
	# Serong dulu. Kalau tertahan, mundur lalu geser per sumbu.
	var floor_from := floor_y
	if not advance(Vector2(_vel.x * dt, _vel.y * dt), air):
		pos = from
		floor_y = floor_from
		if not advance(Vector2(_vel.x * dt, 0), air):
			impact = absf(_vel.x)
			rise = maxf(rise, _blocked_rise(Vector2(_vel.x * dt, 0), air))
			_vel.x = 0.0
		if not advance(Vector2(0, _vel.y * dt), air):
			impact = maxf(impact, absf(_vel.y))
			rise = maxf(rise, _blocked_rise(Vector2(0, _vel.y * dt), air))
			_vel.y = 0.0
	_collide(dt, impact, speed_in, rise)
	if _vel.length() > 0.1:
		# Putaran dibatasi supaya badan berbalik, bukan berpindah arah sekejap.
		var off := angle_difference(hero.rotation.y, atan2(_vel.x, -_vel.y))
		_spin = lerpf(_spin, clampf(off * 16.0, -TURN_MAX, TURN_MAX), 1.0 - exp(-40.0 * dt))
	else:
		_spin = lerpf(_spin, 0.0, 1.0 - exp(-20.0 * dt))
	hero.rotation.y = wrapf(hero.rotation.y + _spin * dt, -PI, PI)
	if air > 0.0:
		air = maxf(0.0, takeoff + air - floor_y)
	# Turun dengan lembut. Saat naik jangan pernah berada di bawah pijakan.
	var stance := floor_y if _sabo or floor_y > 2.5 else maxf(floor_y, _terrain.plaza_stance(pos, 0.3))
	visual_floor = maxf(stance, lerpf(visual_floor, stance, 1.0 - exp(-32.0 * dt)))
	hero.position = Vector3(pos.x, maxf(visual_floor, floor_y + air), -pos.y)
	var wide := maxf(1.0, 1.0 / zoom)
	var under := floor_y if _sabo or floor_y > 2.5 else maxf(floor_y, _terrain.plaza_stance(pos, 0.85 * wide))
	_ring.position = Vector3(pos.x, under + 0.03, -pos.y)
	_ring.scale = Vector3(wide, 1.0, wide)
	_update_ring(wide)
	var moved := from.distance_to(pos)
	var speed := moved / dt if dt > 0.0 else 0.0
	if jump >= 0.0 or speed <= 0.35:
		_stride = 0.0
	else:
		# Jalan dan lari: satu bunyi tiap setengah siklus langkah.
		var pace := Hero.RUN_SPEED if speed > 3.2 else Hero.WALK_SPEED
		var half := (Hero.RUN_CYCLE if speed > 3.2 else Hero.WALK_CYCLE) / 2.0
		_stride += moved
		if _stride >= half:
			_stride = 0.0
			acted.emit("step", speed / pace)
	hero.animate(dt, speed, jump)


## Orang dan pagar rendah tetap menahan langkah, tanpa efek tabrakan.
## Tabrakan kuat hanya di dinding tinggi saat berlari.
const TALL_WALL := 1.8


func _blocked_rise(delta: Vector2, air: float) -> float:
	var at := pos + delta
	if not _sabo and air <= 0.0 and _townsfolk.blocks(pos, at):
		return 0.0
	if _sabo:
		return _sabo.barrier_rise(at, floor_y)
	return _terrain.barrier_rise(at, floor_y)


## Efek terbentur hanya saat pertama kali menabrak dinding tinggi.
func _collide(dt: float, impact: float, speed_in := 0.0, rise := 0.0) -> void:
	_bump_wait -= dt
	var hit := impact > 0.0
	# Menyerempet dinding tidak dihitung terbentur.
	if hit and rise >= TALL_WALL and not _touching and impact > 1.2 and impact > speed_in * 0.6 and _bump_wait <= 0.0:
		var hard := maxf(impact, speed_in) > 3.2
		var strength := clampf(impact / Hero.RUN_SPEED + 0.3, 0.0, 1.0)
		hero.bump(strength, hard)
		acted.emit("bump" if hard else "tap", strength)
		_bump_wait = 0.4
		if vibrate:
			Input.vibrate_handheld(30 if hard else 12)
	_touching = hit


func _update_ring(wide: float) -> void:
	var center := Vector3(pos.x, floor_y, -pos.y)
	if _ring_prev.is_equal_approx(center) and is_equal_approx(wide, _ring_wide):
		return
	_ring_prev = center
	_ring_wide = wide
	if _sabo and _ring_road == null and _sabo.tujuan:
		_ring_road = _road_mesh()
	for z in 9:
		for x in 9:
			var at := pos + Vector2((x - 4) * 1.7 * wide / 8.0, (z - 4) * 1.7 * wide / 8.0)
			_ring_grid[z * 9 + x] = _ring_height(at) - floor_y
	_ring.material_override.set_shader_parameter("contour", _ring_grid)


func _ring_height(p: Vector2) -> float:
	if _sabo:
		var ray := Vector3(p.x, floor_y + 0.32, -p.y)
		if _ring_road:
			var hit := _ring_road.intersect_segment(ray, ray - Vector3.UP * 0.76)
			if not hit.is_empty():
				return hit.position.y
		var level: float = _sabo.height(p, floor_y)
		if is_finite(level) and absf(level - floor_y) < 0.45:
			return level - Terrain.SOLE
		return floor_y - Terrain.SOLE
	var ground := _terrain.ground(p, floor_y + Terrain.STEP)
	return clampf(ground - Terrain.SOLE, floor_y - 0.54, floor_y + 0.42)


func _road_mesh() -> TriangleMesh:
	var faces := PackedVector3Array()
	for node in _sabo.tujuan.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if String(m.name).begins_with("Raya") or m.name == "JembatanLantai":
			faces.append_array(m.transform * m.mesh.get_faces())
	var road := TriangleMesh.new()
	if not faces.is_empty():
		road.create_from_faces(faces)
	return road


func say(line: String) -> void:
	_tag.text = line
	_tag.visible = not line.is_empty()
