extends Node
## Scene pembuka. Kode dan shader ikut aplikasi; isi kota (hasil unduhan)
## dimuat dari sini dan tidak boleh menimpa berkas aplikasi.
## Argumen: `-- --pack=/path/ke/kota.pck --api=https://... --relay=wss://... --ticket=...`.
## Tanpa argumen paket: pakai isi proyek. Tanpa argumen server: jalan offline.

const MAIN := "res://main.tscn"
const CITY := "res://data/kota.json"
## Naikkan bersama `format` di kota.json saat kode butuh bentuk data baru.
const FORMAT := 1

var _started := false
static var _api := ""
static var _relay := ""
static var _ticket := ""


func _ready() -> void:
	_start()


## Di iOS mesin tetap hidup setelah gagal; coba lagi saat game dibuka ulang.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		_start()


func _start() -> void:
	if _started:
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pack="):
			var path := arg.trim_prefix("--pack=")
			print("BJL paket=", path, " dimuat=", ProjectSettings.load_resource_pack(path, false))
		elif arg.begins_with("--api="):
			var api := arg.trim_prefix("--api=")
			if api.begins_with("https://"):
				_api = api
		elif arg.begins_with("--relay="):
			var relay := arg.trim_prefix("--relay=")
			if relay.begins_with("wss://") or relay.begins_with("ws://127.0.0.1") or relay.begins_with("ws://localhost"):
				_relay = relay
		elif arg.begins_with("--ticket="):
			_ticket = arg.trim_prefix("--ticket=")
	print("BJL api=", _api if _api else "offline", " relay=", _relay if _relay else "offline")
	if city().get("format") != FORMAT:
		printerr("BJL paket kota tidak ada atau formatnya tidak cocok")
		leave(get_tree(), 1)
		return
	_started = true
	get_tree().change_scene_to_file.call_deferred(MAIN)


## Host API publik. Kosong = offline. Diisi SambasKu lewat `--api=`.
static func api_base() -> String:
	return _api


## Relay kota. Kosong = offline. Diisi SambasKu lewat `--relay=`.
static func relay_url() -> String:
	return _relay


## Tiket game dari API. Kosong = tidak masuk kota online.
static func ticket() -> String:
	return _ticket


static func city() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CITY)) if FileAccess.file_exists(CITY) else null
	return data if data is Dictionary else {}


## Di iOS mesin tidak bisa dimatikan sendiri; jembatan ios/BejanjangLok.mm
## membaca tanda ini lalu menjeda dan menyembunyikan game.
static func leave(tree: SceneTree, code := 0) -> void:
	if OS.has_feature("ios"):
		OS.set_environment("BEJANJANG_LOK_KELUAR", "1")
	else:
		tree.quit(code)
