extends SceneTree
## Kaki depan saat lompat mengikuti kaki yang sedang mengayun, termasuk
## tumpuan jalan. Lompat beruntun memakai fase setelah menapak.
## Jalankan: godot --headless --path dev/godot --script tools/test_gait.gd

const HeroScript := preload("res://hero.gd")
var errors := 0


func _initialize() -> void:
	var hero = HeroScript.new()
	_check_walk(hero)
	_check_run(hero)
	_check_chain(hero)
	hero.free()
	if errors:
		print("gait: %d gagal" % errors)
		quit(1)
	else:
		print("gait: ok")
		quit(0)


func _check_walk(hero) -> void:
	hero._run = 0.0
	# Jalan, tumpuan 50%: fase 0.3 kaki kanan yang mengayun.
	hero._phase = 0.3
	hero.launch(hero.WALK_SPEED)
	_expect(not hero._lead_left, "jalan fase 0.3 harus kaki kanan di depan")
	# Fase 0.8 kaki kiri yang mengayun.
	hero._phase = 0.8
	hero.launch(hero.WALK_SPEED)
	_expect(hero._lead_left, "jalan fase 0.8 harus kaki kiri di depan")
	hero._phase = 0.1
	hero.launch(hero.WALK_SPEED)
	_expect(not hero._lead_left, "jalan fase 0.1 harus kaki kanan di depan")
	hero._phase = 0.6
	hero.launch(hero.WALK_SPEED)
	_expect(hero._lead_left, "jalan fase 0.6 harus kaki kiri di depan")


func _check_run(hero) -> void:
	hero._run = 1.0
	hero._phase = 0.1
	hero.launch(hero.RUN_SPEED)
	_expect(not hero._lead_left, "lari fase 0.1 harus kaki kanan di depan")
	# Lari, tumpuan 25%: fase 0.3 kedua kaki di udara, kiri baru terangkat.
	hero._phase = 0.3
	hero.launch(hero.RUN_SPEED)
	_expect(hero._lead_left, "lari fase 0.3 harus kaki kiri di depan")
	hero._phase = 0.6
	hero.launch(hero.RUN_SPEED)
	_expect(hero._lead_left, "lari fase 0.6 harus kaki kiri di depan")
	hero._phase = 0.8
	hero.launch(hero.RUN_SPEED)
	_expect(not hero._lead_left, "lari fase 0.8 harus kaki kanan di depan")


func _check_chain(hero) -> void:
	hero._run = 0.0
	hero._phase = 0.3
	hero.launch(hero.WALK_SPEED)
	_expect(not hero._lead_left, "lompat pertama jalan fase 0.3 kaki kanan")
	hero.plant()
	_expect(is_equal_approx(hero._phase, 0.5), "setelah menapak kaki kanan, fase mulai 0.5")
	hero.launch(hero.WALK_SPEED)
	_expect(hero._lead_left, "lompat kedua setelah menapak kaki kanan harus kaki kiri")


func _expect(ok: bool, msg: String) -> void:
	if ok:
		return
	errors += 1
	push_error(msg)
	print("gait: ", msg)
