extends Node
## Kirim laporan masalah lewat API kritik dan saran SambasKu.
## ponytail: sekarang anonim. Saat profil login tersedia, tambahkan header
## Authorization di `_headers()`.

const PATH := "/api/v1/bug-reports"
const MIN_LENGTH := 10
const MAX_LENGTH := 1500

var _http := HTTPRequest.new()


func _ready() -> void:
	_http.timeout = 15.0
	add_child(_http)


## Hasil: "" kalau terkirim, selain itu kode galat untuk ditampilkan panel.
func send(base: String, text: String, context: String) -> String:
	if base.is_empty():
		return "offline"
	var body := { description = "[Bejanjang Lok] %s\n\n%s" % [context, text.strip_edges()] }
	var os_name := OS.get_name().to_lower()
	if os_name in ["android", "ios"]:
		body.platform = os_name
	var err := _http.request(base.trim_suffix("/") + PATH, _headers(), HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		return "offline"
	var res: Array = await _http.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS:
		return "offline"
	return outcome(res[1])


func _headers() -> PackedStringArray:
	return ["Content-Type: application/json"]


static func outcome(status: int) -> String:
	if status >= 200 and status < 300:
		return ""
	return "limit" if status == 429 else "failed"
