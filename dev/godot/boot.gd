extends Node
## Scene pembuka. Kode dan shader ikut aplikasi; isi paket (hasil unduhan)
## dimuat dari sini dan tidak boleh menimpa berkas aplikasi.
## Argumen: `-- --id=sambas --pack=/path/ke/maps-sambas.pck --api=https://... --relay=wss://... --ticket=...`.
## `--city=` masih dibaca selama migrasi. Tanpa argumen paket: pakai isi proyek.
## Tanpa argumen server: jalan offline.
## Isi tiap id di folder sendiri, `res://maps/<id>/`, supaya beberapa paket
## bisa dimuat bersama. Pindah id = game dibuka lagi dengan argumen baru.

const MAIN := "res://main.tscn"
const SCENE := "res://boot.tscn"
const DEFAULT_ID := "sambas"
## Naikkan bersama `format` di map.json saat kode butuh bentuk data baru.
const FORMAT := 3
## Format paket lama (`kota/<id>/kota.json`) masih dibaca selama migrasi.
const FORMAT_LEGACY := 2
## Di iOS mesin tidak pernah mati, jadi baris perintah tidak bisa dipakai lagi.
## ios/BejanjangLok.mm menaruh argumen di sini setiap game dibuka.
const OPEN_ARGS := "BEJANJANG_LOK_BUKA"

var _started := false
static var _id := DEFAULT_ID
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
	var fmt: Variant = meta().get("format")
	if fmt != FORMAT and fmt != FORMAT_LEGACY:
		printerr("BJL paket peta tidak ada atau formatnya tidak cocok")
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
		if arg.begins_with("--id="):
			_id = arg.trim_prefix("--id=")
		elif arg.begins_with("--city="):
			_id = arg.trim_prefix("--city=")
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
	print("BJL id=", _id, " api=", _api if _api else "offline", " relay=", _relay if _relay else "offline")


## Game dibuka lagi tanpa mesin dimatikan (iOS)? Kalau ya, argumen barunya
## langsung berlaku: id, paket, dan tiket.
static func reopened() -> bool:
	if not OS.has_environment(OPEN_ARGS):
		return false
	_read_args()
	return true


static func map_id() -> String:
	return _id


static func _exists(path: String) -> bool:
	return FileAccess.file_exists(path) or ResourceLoader.exists(path)


static func _legacy_name(name: String) -> String:
	if name == "map.json":
		return "kota.json"
	if name == "map-geratak-sabo.scn":
		return "geratak-sabo.scn"
	return name


## Berkas milik id paket yang sedang dibuka. Coba layout baru, lalu layout lama.
static func map_file(name: String) -> String:
	var modern := "res://maps/%s/%s" % [_id, name]
	if _exists(modern):
		return modern
	return "res://kota/%s/%s" % [_id, _legacy_name(name)]


## Host API publik. Kosong = offline. Diisi SambasKu lewat `--api=`.
static func api_base() -> String:
	return _api


## Relay sesi online. Kosong = offline. Diisi SambasKu lewat `--relay=`.
static func relay_url() -> String:
	return _relay


## Tiket game dari API. Kosong = tidak masuk sesi online.
static func ticket() -> String:
	return _ticket


static func meta() -> Dictionary:
	var path := map_file("map.json")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}


## Di iOS mesin tidak bisa dimatikan sendiri; jembatan ios/BejanjangLok.mm
## membaca tanda ini lalu menjeda dan menyembunyikan game.
static func leave(tree: SceneTree, code := 0) -> void:
	if OS.has_feature("ios"):
		OS.set_environment("BEJANJANG_LOK_KELUAR", "1")
	else:
		tree.quit(code)
