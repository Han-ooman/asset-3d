extends Camera3D
## Kamera isometrik yang mengikuti pemain. Sudut dan zoom sekarang mengejar
## tujuannya secara halus.

const THETA := deg_to_rad(-145.0)
const SPAN := 27.0
const ZOOM_MIN := 0.7
const ZOOM_MAX := 1.9

var zoom := 1.0
var zoom_goal := 1.0
## Arah dari sasaran ke kamera.
var back := Vector3.BACK
var _theta := THETA
var _theta_goal := THETA
var _follow := Vector2.ZERO


func _init() -> void:
	projection = PROJECTION_ORTHOGONAL
	near = 0.1
	far = 170.0


## `angle` = putaran dalam radian dari sudut bawaan.
func restore(at: Vector2, level: float, angle: float) -> void:
	_follow = at
	zoom_goal = clampf(level, ZOOM_MIN, ZOOM_MAX)
	zoom = zoom_goal
	_theta_goal = THETA + wrapf(angle, -PI, PI)
	_theta = _theta_goal


func angle() -> float:
	return wrapf(_theta_goal - THETA, -PI, PI)


## Putaran kamera yang sedang tampil, untuk jarum kompas.
func spin() -> float:
	return _theta - THETA


## Ke sudut seperempat lingkaran berikutnya.
func turn() -> void:
	var step := floorf((_theta_goal - THETA) / (PI / 2) + 0.01) + 1.0
	_theta_goal = THETA + step * PI / 2


func orbit(by: float) -> void:
	_theta_goal += by


func zoom_by(factor: float) -> void:
	zoom_goal = clampf(zoom_goal * factor, ZOOM_MIN, ZOOM_MAX)


func smooth(dt: float) -> void:
	_theta = lerpf(_theta, _theta_goal, 1.0 - exp(-12.0 * dt))
	zoom = lerpf(zoom, zoom_goal, 1.0 - exp(-18.0 * dt))
	back = Vector3(-260 * sin(_theta), 183.85, 260 * cos(_theta)).normalized()
	size = SPAN / zoom


## Arah di layar ke arah di koordinat game.
func heading(d: Vector2) -> Vector2:
	return Vector2(d.x * cos(_theta) - d.y * sin(_theta), -d.x * sin(_theta) - d.y * cos(_theta))


func snap(at: Vector2) -> void:
	_follow = at


func follow(dt: float, at: Vector2, height: float) -> void:
	_follow = _follow.lerp(at, 1.0 - exp(-15.0 * dt))
	# Ortho: jarak kamera tidak mengubah gambar. Dekat = bayangan lebih tajam.
	var target := Vector3(_follow.x, 1.0 + height, -_follow.y)
	look_at_from_position(target + back * 85.0, target)
