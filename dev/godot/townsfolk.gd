extends Node3D
## Warga dan burung yang menghidupkan kota.

const Terrain := preload("res://terrain.gd")

const CROWD_LEG := 0.7
const FOLK_LEG := 0.76
const FOLK_SIZE := 0.745
const BIRDS := 4
## Jarak aman antar warga dan dari pemain.
const SPACING := 1.4
const PLAYER_GAP := 1.8
## Seberapa jauh warga boleh menyimpang dari jalurnya.
const ROAM := 2.0
const CELL := 0.5
## Jarak pemain ke warga bernama supaya bisa diajak bicara.
const TALK_RANGE := 3.0
const INK := 0x192237
const BROWN := 0x693528
const SKIN := 0xf1b779

var _data: Dictionary
var _terrain: Terrain
var _trails: Array
var _people: Array
var _walkers: int
var _crowd: MultiMesh
var _crowd_at := PackedVector2Array()
var _crowd_turn := PackedFloat32Array()
var _crowd_phase := PackedFloat32Array()
var _crowd_goal := PackedVector2Array()
var _crowd_vel := PackedVector2Array()
var _crowd_pace := PackedFloat32Array()
var _crowd_wait := PackedFloat32Array()
var _crowd_look := PackedFloat32Array()
var _crowd_trip := PackedFloat32Array()
var _crowd_gait := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
## Petak yang boleh dipijak warga, dihitung sekali saat dibutuhkan.
var _open := {}
var _folk: MultiMesh
var _folk_at := PackedVector2Array()
var _folk_turn := PackedFloat32Array()
var _folk_time := PackedFloat32Array()
var _folk_phase := PackedFloat32Array()
var _birds := MultiMesh.new()
var _pos := Vector2.ZERO
## Warga yang sedang diajak bicara, atau -1.
var _talking := -1
var _time := 0.0


func _init(data: Dictionary, terrain: Terrain) -> void:
	_data = data
	_terrain = terrain
	_trails = data.trails
	_people = data.people
	_walkers = int(data.walkers)


func _ready() -> void:
	_setup_crowd()
	_setup_folk()
	_setup_birds()


func tick(dt: float, time: float, player: Vector2) -> void:
	_time = time
	_pos = player
	if _talking >= 0 and _folk_at[_talking].distance_to(player) >= TALK_RANGE:
		_talking = -1
	_live_crowd(dt)
	_live_folk(dt)
	_live_birds()


## Hanya menahan langkah yang mendekat, supaya pemain tidak terkunci.
func blocks(from: Vector2, to: Vector2) -> bool:
	# Warga biasa lebih kecil dari jarak menghindar PLAYER_GAP, supaya
	# mereka menyingkir dan pelari tidak berhenti mendadak.
	return _near(_folk_at, 0.79, from, to) or _near(_crowd_at, 0.6, from, to)


func _near(spots: PackedVector2Array, gap: float, from: Vector2, to: Vector2) -> bool:
	for p in spots:
		var d := to.distance_to(p)
		if d < gap and d < from.distance_to(p):
			return true
	return false


## Warga bernama di sekitar pemain: [{at: Vector3, name, line}].
func nearby(player: Vector2) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for j in _people.size():
		var spot := _folk_at[j]
		var away := spot.distance_to(player)
		if away > 17.0:
			continue
		found.append({
			at = Vector3(spot.x, 1.97 + _terrain.npc_ground(spot), -spot.y),
			name = _people[j].name,
			line = _people[j].line if j == _talking else "",
		})
	return found


## Nama warga terdekat yang bisa diajak bicara, atau kosong.
func listener() -> String:
	var j := _nearest()
	return _people[j].name if j >= 0 else ""


## Buka percakapan dengan warga terdekat, atau tutup bila sedang terbuka.
func talk() -> void:
	_talking = -1 if _talking >= 0 else _nearest()


func talking() -> bool:
	return _talking >= 0


func _nearest() -> int:
	var best := -1
	var reach := TALK_RANGE
	for j in _folk_at.size():
		var away := _folk_at[j].distance_to(_pos)
		if away < reach:
			best = j
			reach = away
	return best


func _setup_crowd() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := 0xe8a570
	for side in [-1, 1]:
		_part(st, _box(0.17, 0.6, 0.21), Vector3(0.12 * side, 0.4, 0), INK, side, CROWD_LEG)
		_part(st, _box(0.19, 0.11, 0.3), Vector3(0.12 * side, 0.055, 0.04), BROWN, side, CROWD_LEG)
		# Lengan mengayun berlawanan dengan kaki di sisi yang sama.
		_part(st, _box(0.14, 0.38, 0.2), Vector3(0.3 * side, 1.14, 0), 0xffffff, -side, 1.34, 1)
		_part(st, _box(0.12, 0.14, 0.16), Vector3(0.3 * side, 0.89, 0), skin, -side, 1.34)
		_part(st, _box(0.04, 0.055, 0.06), Vector3(0.075 * side, 1.6, 0.205), INK)
	_part(st, _cylinder(0.25, 0.24, 0.62, 8), Vector3(0, 1.06, 0), 0xffffff, 0, 0, 1)
	_part(st, _cylinder(0.25, 0.27, 0.16, 8), Vector3(0, 0.74, 0), 0x6b3a2a)
	_part(st, _cylinder(0.08, 0.09, 0.1, 6), Vector3(0, 1.4, 0), skin)
	var head := _ball(0.24)
	head.radial_segments = 10
	head.rings = 5
	_part(st, head, Vector3(0, 1.6, 0), skin)
	_part(st, _cylinder(0.22, 0.19, 0.18, 8), Vector3(0, 1.65, -0.07), INK)
	_part(st, _cylinder(0.19, 0.25, 0.16, 8), Vector3(0, 1.78, -0.02), INK, 0, 0, 2)
	_crowd = _people_mesh(st, _walkers)
	_crowd_at.resize(_walkers)
	_crowd_turn.resize(_walkers)
	_crowd_phase.resize(_walkers)
	_crowd_goal.resize(_walkers)
	_crowd_vel.resize(_walkers)
	_crowd_pace.resize(_walkers)
	_crowd_wait.resize(_walkers)
	_crowd_look.resize(_walkers)
	_crowd_trip.resize(_walkers)
	_crowd_gait.resize(_walkers)
	_rng.seed = 1945
	for j in _walkers:
		_crowd_at[j] = _spot(j)
		for attempt in 8:
			if not _crowded(_crowd_at[j], j):
				break
			_crowd_at[j] = _spot(j)
		_crowd_goal[j] = _crowd_at[j]
		_crowd_pace[j] = _rng.randf_range(0.8, 1.4)
		_crowd_wait[j] = _rng.randf_range(0.0, 2.0)
		_crowd_turn[j] = _rng.randf() * TAU
		_crowd_look[j] = _crowd_turn[j]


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


## Apakah warga boleh berdiri di titik ini.
func _free(at: Vector2) -> bool:
	var cell := Vector2i((at / CELL).floor())
	if not _open.has(cell):
		var c := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
		_open[cell] = _terrain.walkable(c.x, c.y, 0.13) and _terrain.npc_ground(c) <= 0.13 \
			and _terrain.walkable(c.x + 0.25, c.y + 0.25, 0.13) and _terrain.walkable(c.x - 0.25, c.y - 0.25, 0.13)
	return _open[cell]


func _clear_line(from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / (CELL * 0.5))
	for i in range(1, n + 1):
		if not _free(from.lerp(to, float(i) / n)):
			return false
	return true


func _crowded(at: Vector2, count: int) -> bool:
	for k in count:
		if _crowd_at[k].distance_to(at) < SPACING:
			return true
	return false


## Titik acak di sekitar jalur warga ke-j.
func _spot(j: int) -> Vector2:
	var r: Array = _trails[j % _trails.size()]
	var a := Vector2(r[0], r[1])
	var b := Vector2(r[2], r[3])
	for attempt in 12:
		var at := a.lerp(b, _rng.randf()) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * ROAM
		if _free(at):
			return at
	return a.lerp(b, 0.5)


func _next_goal(j: int) -> void:
	var at := _crowd_at[j]
	for attempt in 6:
		var goal := _spot(j)
		if goal.distance_to(at) > 2.0 and _clear_line(at, goal):
			_crowd_goal[j] = goal
			_crowd_trip[j] = goal.distance_to(at) / _crowd_pace[j] + 3.0
			return
	_crowd_goal[j] = at
	_crowd_wait[j] = 1.0


func _live_crowd(dt: float) -> void:
	for j in _walkers:
		var at := _crowd_at[j]
		var want := Vector2.ZERO
		if _crowd_wait[j] > 0.0:
			_crowd_wait[j] -= dt
			if _crowd_wait[j] <= 0.0:
				_next_goal(j)
		else:
			var to := _crowd_goal[j] - at
			_crowd_trip[j] -= dt
			if to.length() < 0.3 or _crowd_trip[j] <= 0.0:
				_crowd_wait[j] = _rng.randf_range(1.5, 5.0)
				_crowd_look[j] = _crowd_turn[j] + _rng.randf_range(-1.2, 1.2)
			else:
				want = to.normalized() * _crowd_pace[j]
		var push := _avoid(j, at)
		if push != Vector2.ZERO:
			# Kurangi dorongan ke arah orang di depan secara bertahap.
			var away := push.normalized()
			var into := want.dot(away)
			if into < 0.0:
				want -= away * into * minf(1.0, push.length() * 2.0)
			want += push * 1.6
		want = want.limit_length(maxf(_crowd_pace[j], 1.6))
		_crowd_vel[j] = _crowd_vel[j].move_toward(want, 3.0 * dt)
		var step := _slide(j, at, _crowd_vel[j] * dt)
		var next := at + step
		if not _free(next):
			if _free(at + Vector2(step.x, 0)):
				next = at + Vector2(step.x, 0)
			elif _free(at + Vector2(0, step.y)):
				next = at + Vector2(0, step.y)
			else:
				next = at
				_crowd_vel[j] = Vector2.ZERO
				if _crowd_wait[j] <= 0.0:
					_crowd_wait[j] = 0.6
		_crowd_at[j] = next
		var speed := at.distance_to(next) / maxf(dt, 0.001)
		var face := _crowd_look[j]
		if _crowd_vel[j].length() > 0.25:
			var dir := _crowd_vel[j]
			face = atan2(dir.x, -dir.y)
			_crowd_look[j] = face
		elif next.distance_to(_pos) < 2.5:
			var gap := _pos - next
			face = atan2(gap.x, -gap.y)
		_crowd_turn[j] = lerp_angle(_crowd_turn[j], face, 1.0 - exp(-4.0 * dt))
		_crowd_gait[j] = lerpf(_crowd_gait[j], speed, 1.0 - exp(-8.0 * dt))
		speed = _crowd_gait[j]
		var swing := _swing(_crowd_phase, j, speed, CROWD_LEG, dt)
		_crowd.set_instance_custom_data(j, _custom(swing, _data.shirts[j % _data.shirts.size()]))
		# Badan turun saat kaki terbuka, jadi telapak tetap di tanah.
		_crowd.set_instance_transform(j, Transform3D(Basis(Vector3.UP, _crowd_turn[j]),
			Vector3(next.x, _terrain.npc_ground(next) - CROWD_LEG * (1.0 - cos(swing)), -next.y)))


## Arah menjauh dari warga lain, NPC bernama, dan pemain.
func _avoid(j: int, at: Vector2) -> Vector2:
	var push := Vector2.ZERO
	for k in _walkers:
		if k != j and at.distance_squared_to(_crowd_at[k]) < SPACING * SPACING:
			push += _apart(at - _crowd_at[k], SPACING, j)
	for spot in _folk_at:
		push += _apart(at - spot, SPACING + 0.2, j)
	return push + _apart(at - _pos, PLAYER_GAP, j) * 1.5


## Langkah yang terlalu mendekati orang lain dibelokkan mengitarinya.
func _slide(j: int, from: Vector2, step: Vector2) -> Vector2:
	for k in _walkers:
		if k != j and from.distance_squared_to(_crowd_at[k]) < 1.0:
			step = _around(from, step, _crowd_at[k], 0.6)
	for spot in _folk_at:
		step = _around(from, step, spot, 0.7)
	return step


func _around(from: Vector2, step: Vector2, other: Vector2, gap: float) -> Vector2:
	var to := from + step
	if to.distance_squared_to(other) >= gap * gap:
		return step
	var away := (from - other).normalized()
	var into := step.dot(away)
	return step - away * into if into < 0.0 else step


func _apart(gap: Vector2, limit: float, j: int) -> Vector2:
	var d := gap.length()
	if d >= limit:
		return Vector2.ZERO
	var away := gap / d if d > 0.001 else Vector2.from_angle(j)
	# Sedikit menyamping supaya dua warga yang berhadapan saling melewati.
	return (away + away.orthogonal() * 0.6) * smoothstep(limit, limit * 0.4, d)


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
			if not _terrain.cannon_blocked(next,0.30):
				_folk_at[j] = next
			_folk_turn[j] = lerp_angle(_folk_turn[j], atan2(2.05 * cos(t), 0.47 * sin(t)), 1.0 - exp(-10.0 * dt))
		elif not p.sells:
			var gap := _pos - _folk_at[j]
			_folk_turn[j] = lerp_angle(_folk_turn[j], atan2(gap.x, -gap.y), 1.0 - exp(-10.0 * dt))
		var swing := _swing(_folk_phase, j, was.distance_to(_folk_at[j]) / maxf(dt, 0.001), FOLK_LEG * FOLK_SIZE, dt)
		_folk.set_instance_custom_data(j, _custom(swing, p.shirt))
		_folk.set_instance_transform(j, Transform3D(
			Basis(Vector3.UP, _folk_turn[j]).scaled(Vector3.ONE * FOLK_SIZE),
			Vector3(_folk_at[j].x, _terrain.npc_ground(_folk_at[j]) - FOLK_LEG * FOLK_SIZE * (1.0 - cos(swing)), -_folk_at[j].y)))


func _live_birds() -> void:
	for i in BIRDS:
		var x := 40 * sin(_time * 0.15 + i * 0.23) - 10
		var y := 24 * cos(_time * 0.17) + i * 2
		var h := 17 + sin(_time + i) + 18 * smoothstep(-5.0, 11.0, x)
		for k in 2:
			var side := k * 2 - 1
			_birds.set_instance_transform(i * 2 + k, Transform3D(
				Basis(Vector3.RIGHT, side * sin(_time * 7 + i) * 0.63), Vector3(x, h, -y - side * 0.34)))
