extends RefCounted
## Aturan pijakan dan tabrakan kota. Koordinat game (x, y) = 3D (x, tinggi, -y).
## ponytail: isinya masih khusus Sambas. Saat kota kedua dibuat, pindahkan
## angka-angka ini ke maps/<id>/map.json.

const STEP := 0.41
const SOLE := 0.035

var _north: Array
var _south: Array
var _canal: Array
var _bridges: Array
var _balai_x: Array
var _balai_y: float
var _lamps: Array
var _walls: Array
var _surfaces := {}


func _init(data: Dictionary) -> void:
	_north = data.north
	_south = data.south
	_canal = data.canal
	_bridges = data.bridges
	_balai_x = data.balai_x
	_balai_y = data.balai_y
	_lamps = data.lamps
	_walls = data.walls.duplicate()


func bank(p: Array, x: float) -> float:
	var i := 1
	while i < p.size() - 1 and x > p[i][0]:
		i += 1
	var a: Array = p[i - 1]
	var b: Array = p[i]
	return a[1] + (x - a[0]) * float(b[1] - a[1]) / float(b[0] - a[0])


func shoreline() -> ImageTexture:
	const N := 256
	var img := Image.create_empty(N, N, false, Image.FORMAT_RG8)
	for i in N:
		var x := (i + 0.5) * 224.0 / N - 112.0
		var left := -bank(_north, x)
		var right := -bank(_south, x)
		var canal := -bank(_canal, x)
		for j in N:
			var z := (j + 0.5) * 224.0 / N - 112.0
			var river := minf(z - left, right - z)
			var fork := minf(minf(x - 22 - (z - 86) * 0.48, 40 + (z - 71) * 0.3 - x), z - 74 + (x - 22) * 5.0 / 6.0)
			var d := maxf(maxf(river, fork), 3 - absf(z - canal + 3))
			img.set_pixel(i, j, Color(clampf(d / 10.0, 0, 1), smoothstep(-3.0, 5.0, fork - river), 0))
	return ImageTexture.create_from_image(img)


## Lompat dianggap cukup tinggi untuk pagar taman setelah kaki naik segini.
const FENCE_RISE := 0.28


## Pagar taman saja. Tiang gerbang, lampu, dan balai tidak termasuk.
func fence_blocked(x: float, y: float, r: float) -> bool:
	var a := absf(x + 9)
	if a > 3.12 - r and a < 31.7 + r and absf(y - 10.95) < r + 0.23:
		return true
	return a > 3.53 - r and a < 21.65 + r and absf(y + 26) < r + 0.25


## Pagar, taman, lampu, dan balai: port dari `garden` di systems/physics.js.
func _garden(x: float, y: float, r: float) -> bool:
	var a := absf(x + 9)
	if fence_blocked(x, y, r):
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
	return cannon_blocked(Vector2(x,y),r)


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


## Tinggi pijakan taman di bawah telapak, supaya kaki tidak masuk ke undakan.
func plaza_stance(at: Vector2, reach: float) -> float:
	var q := at - PLAZA_CENTER
	if q.length_squared() > 64.0:
		return -INF
	var inner := PLAZA_CENTER + q.normalized() * maxf(0.0, q.length() - reach)
	var h := _plaza_height(inner)
	return h + SOLE if h > 0.0 else -INF


func cannon_blocked(at: Vector2, r: float) -> bool:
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


func npc_ground(at: Vector2) -> float:
	return maxf(0.13, plaza_stance(at, 0.3))


# Pintu tertutup menonjol 0.125 dari serambi. Tambahkan ruang untuk avatar.
func mosque_blocked(x: float, y: float) -> bool:
	var dx := absf(x - 29.0)
	var dy := absf(y + 4.0)
	return (dx < 5.84 and dy < 15.06) or (dy < 5.84 and dx < 17.06)


## Apakah titik ini boleh dipijak dari ketinggian `floor_y`.
## `air` = tinggi lompat. Pagar taman bisa dilewati saat kaki sudah di atasnya.
func walkable(x: float, y: float, floor_y: float, air := 0.0) -> bool:
	var at := Vector2(x, y)
	if floor_y < 5.7 and mosque_blocked(x, y):
		return false
	if absf(x) > 106 or y > 113 or y < -109:
		return false
	if x >= 22 + (-86 - y) * 0.48 and x <= 40 + (-71 - y) * 0.3 and y >= -111 and y <= -86 + (x - 22) * 5.0 / 6.0 + 12:
		return false
	if y < bank(_north, x) + 0.42 and y > bank(_south, x) - 0.42:
		return absf(x + 9) < 1.86 and y >= -37.85 and y <= -30.5
	if _garden(x, y, 0.32) and not (air >= FENCE_RISE and fence_blocked(x, y, 0.32)):
		return false
	var q := y - bank(_canal, x)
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
				if floor_y > 2.0 and _upper(at, floor_y + STEP) >= floor_y - STEP:
					continue
			return false
	return true


func load_map(map: Node3D) -> void:
	_walls.append_array(map.get_meta("walls"))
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


## Tinggi penghalang di atas kaki. Pagar, pohon, dan tepi jalan biasanya rendah.
func barrier_rise(at: Vector2, floor_y: float) -> float:
	var top := -INF
	for key in _surfaces:
		top = maxf(top, _hit(key, at, 16.0))
	var rise := 0.0 if top == -INF else top - floor_y
	# Sayap istana belum punya atap di bake. Kotak besar tetap dihitung dinding tinggi.
	for w in _walls:
		if absf(at.x - w[0]) < w[2] + 0.02 and absf(at.y - w[1]) < w[3] + 0.02 and minf(w[2], w[3]) >= 2.0:
			rise = maxf(rise, 3.0)
	return rise


func ground(at: Vector2, top: float) -> float:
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


func _legacy_floor(at: Vector2) -> float:
	if absf(at.y - bank(_canal, at.x) - 3) < 5 and _bridges.any(func(u): return absf(at.x - u) < 2.35):
		return 0.48
	if absf(at.y - _balai_y) < 3 and _balai_x.any(func(c): return absf(at.x - c) < 4):
		return 0.52
	return 0.15


## Geser posisi lama yang tersimpan di balik pintu atau meriam.
func unstick(at: Vector2) -> Vector2:
	if mosque_blocked(at.x, at.y):
		var offset: Vector2 = at - Vector2(29,-4)
		if absf(offset.x) < 2.5 and absf(offset.y) > 10.9:
			at.y = -4 + signf(offset.y)*15.16
		elif absf(offset.y) < 2.5 and absf(offset.x) > 13.5:
			at.x = 29 + signf(offset.x)*17.16
	if cannon_blocked(at,0.32):
		at.y = -6.15
	return at
