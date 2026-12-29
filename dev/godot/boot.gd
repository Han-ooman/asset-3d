extends Node
## Scene pembuka. Kode dan shader ikut aplikasi; isi kota (hasil unduhan)
## dimuat dari sini dan tidak boleh menimpa berkas aplikasi.
## Argumen: `-- --city=sambas --pack=/path/ke/kota-sambas.pck --api=https://... --relay=wss://... --ticket=...`.
## Tanpa argumen paket: pakai isi proyek. Tanpa argumen server: jalan offline.
## Isi tiap kota di folder sendiri, `res://kota/<id>/`, supaya beberapa paket
## bisa dimuat bersama. Pindah kota = game dibuka lagi dengan argumen baru.

const MAIN := "res://main.tscn"
const SCENE := "res://boot.tscn"
const DEFAULT_CITY := "sambas"
## Naikkan bersama `format` di kota.json saat kode butuh bentuk data baru.
const FORMAT := 2
## Di iOS mesin tidak pernah mati, jadi baris perintah tidak bisa dipakai lagi.
## ios/BejanjangLok.mm menaruh argumen di sini setiap game dibuka.
const OPEN_ARGS := "BEJANJANG_LOK_BUKA"

var _started := false
static var _city := DEFAULT_CITY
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
	_read_args()
	if city().get("format") != FORMAT:
		printerr("BJL paket kota tidak ada atau formatnya tidak cocok")
		leave(get_tree(), 1)
		return
	_started = true
	get_tree().change_scene_to_file.call_deferred(MAIN)


static func _read_args() -> void:
	var args := OS.get_cmdline_user_args()
	if OS.has_environment(OPEN_ARGS):
		args = OS.get_environment(OPEN_ARGS).split("\n", false)
		OS.unset_environment(OPEN_ARGS)
	for arg in args:
		if arg.begins_with("--city="):
			_city = arg.trim_prefix("--city=")
		elif arg.begins_with("--pack="):
			var path := arg.trim_prefix("--pack=")
			print("BJL paket=", path, " dimuat=", ProjectSettings.load_resource_pack(path, false))
		elif arg.begins_with("--api="):
			var api := arg.trim_prefix("--api=")
			_api = api if api.begins_with("https://") else ""
		elif arg.begins_with("--relay="):
			var relay := arg.trim_prefix("--relay=")
			var local := relay.begins_with("ws://127.0.0.1") or relay.begins_with("ws://localhost")
			_relay = relay if local or relay.begins_with("wss://") else ""
		elif arg.begins_with("--ticket="):
			_ticket = arg.trim_prefix("--ticket=")
	print("BJL kota=", _city, " api=", _api if _api else "offline", " relay=", _relay if _relay else "offline")


## Game dibuka lagi tanpa mesin dimatikan (iOS)? Kalau ya, argumen barunya
## langsung berlaku: kota, paket, dan tiket.
static func reopened() -> bool:
	if not OS.has_environment(OPEN_ARGS):
		return false
	_read_args()
	return true


static func city_id() -> String:
	return _city


## Berkas milik kota yang sedang dibuka.
static func city_file(name: String) -> String:
	return "res://kota/%s/%s" % [_city, name]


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
	var path := city_file("kota.json")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}


## Di iOS mesin tidak bisa dimatikan sendiri; jembatan ios/BejanjangLok.mm
## membaca tanda ini lalu menjeda dan menyembunyikan game.
static func leave(tree: SceneTree, code := 0) -> void:
	if OS.has_feature("ios"):
		OS.set_environment("BEJANJANG_LOK_KELUAR", "1")
	else:
		tree.quit(code)
