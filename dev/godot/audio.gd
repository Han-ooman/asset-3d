extends Node
## Musik latar, suara sekitar, dan efek gerak pemain.

const MUSIC := 0.48
const AMBIENT := 0.65
const RATE := 22050
## Efek: [lama detik, nada awal, nada akhir, porsi desis, kekerasan]
## Nada tidak dibuat terlalu rendah supaya tetap terdengar di speaker HP.
const EFFECTS := {
	step = [0.06, 220.0, 170.0, 0.9, 0.03],
	jump = [0.18, 300.0, 620.0, 0.35, 0.13],
	land = [0.08, 340.0, 260.0, 0.85, 0.08],
	bump = [0.1, 200.0, 160.0, 0.85, 0.1],
	tap = [0.06, 240.0, 200.0, 0.9, 0.06],
}

var on := true
var music := AudioStreamPlayer.new()
var chirp := AudioStreamPlayer.new()
var _effects := {}
var _level := 1.0


func _init() -> void:
	add_child(music)
	add_child(chirp)


func _ready() -> void:
	for pair in [[music, "musik", MUSIC], [chirp, "burung", AMBIENT]]:
		var player: AudioStreamPlayer = pair[0]
		var stream: AudioStreamMP3 = load("res://baked/%s.mp3" % pair[1])
		stream.loop = true
		player.stream = stream
		player.volume_db = linear_to_db(pair[2])
	for id: String in EFFECTS:
		var fx := AudioStreamPlayer.new()
		fx.stream = _synth(EFFECTS[id])
		fx.max_polyphony = 3
		add_child(fx)
		_effects[id] = fx


func set_on(value: bool) -> void:
	on = value
	for player: AudioStreamPlayer in [music, chirp]:
		if not player.playing:
			player.play()
		player.stream_paused = not value
	if not value:
		for fx: AudioStreamPlayer in _effects.values():
			fx.stop()


## `key`: musik atau sekitar. `level` 0..1.
func set_volume(key: String, level: float) -> void:
	if key == "musik":
		music.volume_db = linear_to_db(MUSIC * level)
	else:
		chirp.volume_db = linear_to_db(AMBIENT * level)
		_level = level


## Putar efek gerak. Ikut volume suara sekitar.
func play(id: String, strength := 1.0) -> void:
	if not on or _level <= 0.0:
		return
	var fx: AudioStreamPlayer = _effects[id]
	fx.volume_db = linear_to_db(EFFECTS[id][4] * _level * clampf(strength, 0.2, 1.0))
	fx.pitch_scale = randf_range(0.92, 1.08)
	fx.play()


## ponytail: suara disintesis dari nada dan desis. Ganti rekaman bila perlu lebih nyata.
func _synth(spec: Array) -> AudioStreamWAV:
	var count := int(spec[0] * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = count
	var phase := 0.0
	var noise := 0.0
	for i in count:
		var u := float(i) / count
		phase += TAU * lerpf(spec[1], spec[2], u) / RATE
		noise = lerpf(noise, rng.randf_range(-1.0, 1.0), 0.35)
		var env := minf(1.0, i / 60.0) * pow(1.0 - u, 2.0)
		var tone := sin(phase) * 0.7 + sin(phase * 2.0) * 0.3
		var s := lerpf(tone, noise * 1.8, spec[3]) * env
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
