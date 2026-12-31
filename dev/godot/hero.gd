extends Node3D
## Tokoh pemain: jalan, lari, dan lompat dihitung per tulang.
## Semua gerak ditulis sebagai sasaran telapak kaki, lalu lutut dicari dengan
## IK. Jadi jalan, lari, dan lompat bisa dicampur tanpa kaki menembus tanah.

const THIGH := 0.425
const SHIN := 0.231
const LEG := THIGH + SHIN
const SIZE := 1.19
## Jarak tempuh satu siklus dua langkah pada laju penuh.
const WALK_CYCLE := 1.36
const RUN_CYCLE := 2.7
const WALK_SPEED := 2.65
const RUN_SPEED := 5.0
## Tapak: [maju, angkat, jari kaki, lengan, siku] untuk 8 fase langkah.
## Kolom maju hanya acuan bentuk; nilainya dihitung di _tread().
const WALK := [
	[0.276, 0.012, -0.16, 0.42, 0.14], [0.144, 0.0, 0.0, 0.31, 0.13],
	[0.0, 0.0, 0.0, 0.0, 0.18], [-0.142, 0.012, 0.09, -0.33, 0.3],
	[-0.276, 0.061, 0.38, -0.43, 0.39], [-0.20, 0.166, 0.56, -0.28, 0.43],
	[0.01, 0.134, 0.29, 0.0, 0.34], [0.226, 0.061, -0.07, 0.28, 0.21],
]
## Lari: menapak hanya di fase 0 sampai 2, sisanya melayang.
const RUN := [
	[0.28, 0.0, -0.05, 0.72, 1.2], [0.0, 0.0, 0.05, 0.3, 1.3],
	[-0.28, 0.02, 0.5, -0.4, 1.5], [-0.38, 0.21, 0.85, -0.85, 1.65],
	[-0.2, 0.36, 0.7, -0.75, 1.65], [0.12, 0.34, 0.35, -0.2, 1.5],
	[0.36, 0.22, 0.05, 0.4, 1.3], [0.38, 0.08, -0.12, 0.72, 1.2],
]
## Lompat: [turun panggul, badan, rentang lengan ke samping,
##   kaki depan: maju, angkat, jari, lengan, siku, kaki belakang: sama].
## Kunci: diam, jongkok, lepas, naik, puncak, turun, mendarat, redam, tegak.
const HOP := [
	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.13, 0.0, 0.0, 0.0, 0.0, 0.13],
	[0.16, 0.36, 0.2, 0.01, 0.0, 0.0, 0.62, 0.3, -0.01, 0.0, 0.0, 0.52, 0.35],
	[0.0, 0.1, 0.5, -0.03, 0.02, 0.5, 0.12, 0.5, -0.05, 0.02, 0.55, 0.2, 0.45],
	[0.0, 0.02, 0.88, 0.02, 0.07, 0.55, -0.42, 0.6, -0.06, 0.04, 0.6, -0.24, 0.55],
	[0.0, 0.07, 0.9, 0.1, 0.17, 0.34, -0.2, 0.42, -0.03, 0.12, 0.45, -0.02, 0.38],
	[0.0, 0.06, 0.92, 0.07, 0.07, 0.14, 0.0, 0.36, 0.0, 0.05, 0.2, 0.1, 0.34],
	[0.03, 0.1, 0.68, 0.03, 0.0, 0.0, 0.02, 0.4, -0.02, 0.0, 0.0, 0.12, 0.4],
	[0.14, 0.3, 0.36, 0.02, 0.0, 0.0, 0.18, 0.42, -0.02, 0.0, 0.0, 0.24, 0.38],
	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.13, 0.0, 0.0, 0.0, 0.0, 0.13],
]
const LEAP := [
	[0.06, 0.18, -0.06, 0.05, 0.2, 0.2, 0.3, 1.3, -0.05, 0.0, 0.0, -0.3, 1.3],
	[0.09, 0.22, 0.1, 0.2, 0.26, 0.05, 0.5, 1.15, -0.2, 0.0, 0.3, -0.6, 1.3],
	[0.0, 0.12, 0.4, 0.34, 0.3, 0.0, 0.62, 0.9, -0.32, 0.03, 0.7, -0.85, 1.15],
	[0.0, 0.08, 0.75, 0.39, 0.26, 0.05, 0.58, 0.55, -0.38, 0.13, 0.85, -0.78, 0.9],
	[0.0, 0.1, 0.95, 0.4, 0.19, 0.05, 0.42, 0.4, -0.37, 0.22, 0.85, -0.5, 0.65],
	[0.0, 0.14, 0.98, 0.36, 0.08, -0.05, 0.34, 0.45, -0.28, 0.28, 0.8, -0.34, 0.6],
	[0.06, 0.2, 0.65, 0.27, 0.0, -0.05, 0.42, 0.8, -0.2, 0.32, 0.75, -0.42, 0.95],
	[0.13, 0.27, 0.22, 0.05, 0.0, 0.0, 0.28, 1.15, 0.04, 0.34, 0.5, -0.3, 1.3],
	[0.07, 0.2, -0.05, -0.25, 0.02, 0.4, -0.3, 1.4, 0.3, 0.24, 0.1, 0.4, 1.3],
]

## Detik sejak tombol ditekan: telapak lepas, puncak, mendarat, selesai.
var lift_off := 0.0
var apex := 0.0
var touch_down := 0.0
var duration := 0.0

var _anim: AnimationPlayer
var _skel: Skeleton3D
var _hip := -1
var _hip_rest := Vector3.ZERO
var _base := {}
var _phase := 0.0
var _time := 0.0
var _blend := 0.0
var _run := 0.0
var _pace := 0.0
var _push := 0.0
var _bank := 0.0
var _sway := 0.0
var _yaw := 0.0
var _height := 0.0
var _dash := 0.0
var _lead_left := true
var _landed := true
var _model: Node3D
var _bump := 0.0
var _bump_time := 0.0
var _bump_hard := false
var _keys := PackedFloat32Array()
## Id di `pemain.gd`. Bawaan male.
var gender := "male"
const Pemain := preload("res://pemain.gd")


func _init() -> void:
	launch(0.0)


func _ready() -> void:
	scale = Vector3.ONE * SIZE
	_pasang()


## Ganti model. Id asing kembali ke male.
func pakai(id: String) -> void:
	var next := Pemain.id(id)
	if next == gender and _model:
		return
	gender = next
	if is_node_ready():
		_pasang()


func model_path() -> String:
	return Pemain.baked(gender)


func _pasang() -> void:
	if _model:
		_model.free()
		_model = null
	_base.clear()
	var model: Node3D = load(model_path()).instantiate()
	add_child(model)
	_model = model
	_anim = model.find_child("AnimationPlayer", true, false)
	_skel = model.find_children("*", "Skeleton3D", true, false)[0]
	_hip = _skel.find_bone("Hips")
	_hip_rest = _skel.get_bone_pose_position(_hip)
	_anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.play("Idle")


## Mulai lompat. Makin cepat pemain, makin jauh dan makin sedikit jongkoknya.
func launch(speed: float) -> void:
	_dash = smoothstep(0.8, 4.4, speed)
	_height = lerpf(0.78, 0.95, _dash)
	lift_off = lerpf(0.1, 0.05, _dash)
	apex = lift_off + lerpf(0.25, 0.28, _dash)
	touch_down = apex + lerpf(0.21, 0.24, _dash)
	duration = touch_down + lerpf(0.22, 0.16, _dash)
	_keys = [0.0, lift_off * 0.65, lift_off, (lift_off + apex) / 2.0, apex,
		lerpf(apex, touch_down, 0.6), touch_down, lerpf(touch_down, duration, 0.35), duration]
	# Kaki yang sedang mengayun jadi kaki depan. Tumpuan jalan 50%, lari 25%.
	_pick_lead()
	_landed = false


## Kaki depan menapak. Langkah berikutnya mulai dari kaki itu.
func plant() -> void:
	if _landed:
		return
	_landed = true
	_phase = 0.0 if _lead_left else 0.5


func _pick_lead() -> void:
	var stance := lerpf(0.5, 0.25, _run)
	var left_u := _phase
	var right_u := fmod(_phase + 0.5, 1.0)
	var left_swing := left_u >= stance
	var right_swing := right_u >= stance
	if left_swing != right_swing:
		_lead_left = left_swing
	elif left_swing:
		# Kedua kaki di udara: yang baru terangkat jadi kaki depan.
		var span := 1.0 - stance
		_lead_left = (left_u - stance) / span <= (right_u - stance) / span


## Terbentur. `strength` 0..1. `hard` = saat berlari.
func bump(strength: float, hard := true) -> void:
	_bump = clampf(strength, 0.0, 1.0)
	_bump_hard = hard
	_bump_time = 0.0


## Naik melambat, turun lebih cepat: badan terasa punya berat.
func altitude(t: float) -> float:
	if t <= lift_off or t >= touch_down:
		return 0.0
	var u := (apex - t) / (apex - lift_off) if t < apex else (t - apex) / (touch_down - apex)
	return _height * (1.0 - u * u)


## `jump` = detik sejak tombol lompat ditekan, atau -1.
func animate(dt: float, speed: float, jump: float) -> void:
	for bone: int in _base:
		_skel.set_bone_pose_rotation(bone, _base[bone])
	_skel.set_bone_pose_position(_hip, _hip_rest)
	_anim.advance(dt)
	_time += dt
	var leaping := jump >= 0.0 and jump < duration
	var flying := leaping and jump > lift_off and jump < touch_down
	_blend = lerpf(_blend, minf(1.0, speed / 1.6), 1.0 - exp(-14.0 * dt))
	_run = lerpf(_run, smoothstep(2.9, 4.6, speed), 1.0 - exp(-9.0 * dt))
	# Condong saat mempercepat, menahan ke belakang saat mengerem.
	var gain := clampf((speed - _pace) * 0.11, -0.2, 0.2)
	_push = lerpf(_push, gain, 1.0 - exp(-12.0 * dt))
	_pace = lerpf(_pace, speed, 1.0 - exp(-11.0 * dt))
	if leaping and jump >= touch_down:
		plant()
	if not flying:
		# Saat berhenti, langkah terakhir dituntaskan supaya kaki tidak terseret.
		_phase = fmod(_phase + dt * clampf(speed / maxf(0.3, _cycle()), 1.4 * _blend, 2.65), 1.0)
	var rate := angle_difference(_yaw, rotation.y) / dt if dt > 0.0 else 0.0
	_yaw = rotation.y
	_bank = lerpf(_bank, clampf(rate * speed * 0.008, -0.17, 0.17), 1.0 - exp(-8.0 * dt))

	var pose := _stride()
	if leaping:
		var enter := smoothstep(0.0, lerpf(lift_off * 0.8, 0.13, _dash), jump)
		var leave := smoothstep(lerpf(_keys[7], touch_down, _dash), duration, jump)
		pose = _mix(pose, _air(jump), enter * (1.0 - leave))
	# Putaran bahu mereda, bukan putus, supaya lengan tidak tersentak saat lepas.
	_sway = lerpf(_sway, 0.0 if flying else _blend, 1.0 - exp(-12.0 * dt))
	_bump_time += dt
	var hit := _recoil(_bump_time)
	if hit > 0.0:
		# Lari: terpental ke belakang, satu kaki mundur menahan, tangan menahan di depan.
		# Jalan: berhenti ringan dan satu tangan menyentuh penghalang.
		var brace := [0.08, -0.26, 0.18, 0.05, 0.0, -0.08, -0.5, 1.25, -0.14, 0.02, 0.2, -0.35, 1.35] if _bump_hard \
			else [0.02, -0.08, 0.05, 0.0, 0.0, 0.0, 0.0, 0.2, 0.0, 0.0, 0.0, -0.7, 0.6]
		pose = _mix(pose, brace, hit)
	_model.position.z = (-0.12 if _bump_hard else -0.03) * hit
	_apply(pose, _sway * (1.0 - hit), hit)


## Satu hentakan cepat lalu kembali pelan, tanpa berayun.
func _recoil(t: float) -> float:
	var span := 0.6 if _bump_hard else 0.4
	if _bump <= 0.0 or t <= 0.0 or t > span:
		return 0.0
	return _bump * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.12, span, t))


func _cycle() -> float:
	return lerpf(WALK_CYCLE * sqrt(_pace / WALK_SPEED), RUN_CYCLE * sqrt(_pace / RUN_SPEED), _run)


## Letak telapak depan-belakang. Selama menapak ia mundur persis secepat badan
## maju, jadi diam di tanah. Saat mengayun, kecepatannya disambung mulus.
func _tread(u: float) -> float:
	var stance := lerpf(0.5, 0.25, _run)
	var slope := _cycle() / SIZE
	var front := slope * stance * 0.5
	if u < stance:
		return front - slope * u
	var s := (u - stance) / (1.0 - stance)
	var v := -slope * (1.0 - stance)
	return front * (s * s * (3.0 - 2.0 * s) * 2.0 - 1.0) + v * s * (1.0 - s) * (1.0 - 2.0 * s)


## Pose langkah saat ini: [turun, badan, rentang, kiri x5, kanan x5].
func _stride() -> Array:
	var bob := sin(2.0 * TAU * _phase)
	var dip := cos(2.0 * TAU * _phase)
	var out := [
		_blend * lerpf(0.046 + 0.018 * dip, 0.066 + 0.034 * bob, _run),
		_blend * lerpf(0.074, 0.21, _run),
		-_blend * lerpf(0.018, 0.1, _run),
	]
	for shift in [0.0, 0.5]:
		var u := fmod(_phase + shift, 1.0) * 8.0
		var i := int(u)
		out.append(_tread(u / 8.0))
		for c in range(1, 5):
			var v := []
			for table: Array in [WALK, RUN]:
				v.append(cubic_interpolate(table[i % 8][c], table[(i + 1) % 8][c],
					table[(i + 7) % 8][c], table[(i + 2) % 8][c], u - i))
			out.append(_blend * lerpf(v[0], v[1], _run))
	return out


func _air(t: float) -> Array:
	var i := 1
	while i < _keys.size() - 1 and _keys[i] < t:
		i += 1
	var a := i - 1
	var pre := maxi(0, a - 1)
	var post := mini(_keys.size() - 1, i + 1)
	var span := _keys[i] - _keys[a]
	var out := []
	for c in 13:
		var k := [pre, a, i, post].map(func(n: int) -> float: return lerpf(HOP[n][c], LEAP[n][c], _dash))
		# Kurva mulus lewat semua kunci: tidak berhenti sesaat di tiap pose.
		out.append(cubic_interpolate_in_time(k[1], k[2], k[0], k[3], (t - _keys[a]) / span, span,
			_keys[pre] - _keys[a] if pre < a else -span, _keys[post] - _keys[a] if post > i else span * 2.0))
	return out if _lead_left else out.slice(0, 3) + out.slice(8, 13) + out.slice(3, 8)


func _apply(p: Array, sway_by: float, hit := 0.0) -> void:
	var a := _phase * TAU
	var sway := cos(a) * sway_by
	var drop := maxf(0.0, p[0])
	var twist := lerpf(0.19, 0.27, _run) * sway
	_skel.set_bone_pose_position(_hip, _skel.get_bone_pose_position(_hip)
		+ Vector3(0.028 * sway_by * (1.0 - 0.6 * _run) * sin(a), -drop, 0))
	_turn("Hips", 0.35 * _push, -0.1 * sway, 0.034 * sway - _bank * 0.4)
	_turn("Chest", p[1] + 0.65 * _push * (1.0 - hit) + 0.025 * sin(_time * 2.1) * (1.0 - _blend), twist, -0.03 * sway - _bank)
	# Kepala tetap menghadap depan walau badan condong dan berputar.
	_turn("Head", -0.6 * p[1] * (1.0 - hit) - (0.22 if _bump_hard else 0.06) * _recoil(_bump_time - 0.05) - 0.8 * _push * (1.0 - hit) + 0.022 * sin(_time * 1.7) * (1.0 - _blend), -0.7 * twist, _bank * 0.7)
	for side in ["L", "R"]:
		var o := 3 if side == "L" else 8
		_step(side, p[o], maxf(0.0, p[o + 1]), p[o + 2])
		# Dibuka ke samping dulu baru diayun, jadi tangan tidak menyilang perut.
		_turn("UpperArm." + side, p[o + 3], 0.0, 0.0, (1.0 if side == "L" else -1.0) * p[2])
		_turn("Forearm." + side, -p[o + 4])


## Telapak dipasang di ruang badan, bukan di ruang pinggul. Jadi goyangan
## pinggul tidak ikut menggeser kaki yang sedang menapak.
func _step(side: String, ahead: float, lift: float, toe: float) -> void:
	var ids := ["Thigh.", "Shin.", "Foot."].map(func(n: String) -> int: return _skel.find_bone(n + side))
	var q := ids.map(func(b: int) -> Quaternion: return _skel.get_bone_pose_rotation(b))
	var hips := _skel.get_bone_global_pose(_hip)
	var joint := hips * _skel.get_bone_rest(ids[0]).origin
	var home := _skel.get_bone_global_rest(ids[2]).origin
	var rest := home - _skel.get_bone_global_rest(ids[0]).origin
	var to := home + Vector3(0, lift, ahead) - joint
	var reach := minf(LEG, to.length())
	var knee := acos(clampf((reach * reach - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var bend := atan2(SHIN * sin(knee), THIGH + SHIN * cos(knee))
	var turn := hips.basis.get_rotation_quaternion()
	var thigh: Quaternion = turn.inverse() * Quaternion(rest.normalized(), to.normalized()) * Quaternion(Vector3.RIGHT, -bend) * q[0]
	var shin: Quaternion = Quaternion(Vector3.RIGHT, knee) * q[1]
	var flat: Quaternion = Quaternion(Vector3.RIGHT, toe) * q[0] * q[1] * q[2]
	var pose := [thigh, shin, (turn * thigh * shin).inverse() * flat]
	for k in 3:
		_base[ids[k]] = q[k]
		_skel.set_bone_pose_rotation(ids[k], pose[k].normalized())


func _turn(bone_name: String, pitch: float, yaw := 0.0, roll := 0.0, open := 0.0) -> void:
	var bone := _skel.find_bone(bone_name)
	var q := _skel.get_bone_pose_rotation(bone)
	_base[bone] = q
	_skel.set_bone_pose_rotation(bone,
		Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, open) * q * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, roll))


func _mix(a: Array, b: Array, f: float) -> Array:
	var out := []
	for k in a.size():
		out.append(lerpf(a[k], b[k], f))
	return out
