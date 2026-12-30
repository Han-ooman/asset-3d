extends VBoxContainer
## Form laporan masalah di tab Bantuan.

signal submitted(text: String)

const Ui := preload("res://ui.gd")
const Report := preload("res://report.gd")
const ERRORS := {
	offline = "Laporan belum terkirim. Cek koneksi kamu, lalu coba lagi.",
	limit = "Kamu sudah mengirim beberapa laporan. Coba lagi nanti.",
	failed = "Laporan belum terkirim. Coba lagi sebentar lagi.",
}

var input := TextEdit.new()
var _send := Ui.button("Kirim", Vector2(96, 36))
var _status := Ui.label("", 13, Ui.MUTED)
var _count := Ui.label("", 12, Ui.MUTED)
var _sending := false


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(Ui.texts("Laporkan masalah", "Info perangkat dan pengaturan game ikut terkirim."))
	input.placeholder_text = "Contoh: game tersendat saat aku masuk ke area pasar."
	input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	input.custom_minimum_size.y = 104
	input.add_theme_font_size_override("font_size", 14)
	input.add_theme_color_override("font_color", Ui.CREAM)
	input.add_theme_color_override("font_placeholder_color", Color(Ui.CREAM, 0.4))
	input.add_theme_color_override("caret_color", Ui.GOLD)
	input.add_theme_color_override("selection_color", Color(Ui.GOLD, 0.3))
	for state in ["normal", "focus", "read_only"]:
		var edge: Color = Ui.GOLD if state == "focus" else Ui.LINE
		input.add_theme_stylebox_override(state, Ui.outlined(Color(0, 0, 0, 0.25), 10, 8, edge))
	input.text_changed.connect(_refresh)
	add_child(input)
	var row := Ui.hbox(10)
	add_child(row)
	_status.size_flags_horizontal = SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(_status)
	_count.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(_count)
	Ui.choice(_send, true)
	_send.pressed.connect(_submit)
	row.add_child(_send)
	_refresh()


## Dipanggil setelah laporan selesai dikirim. Kosong = berhasil.
func done(error: String) -> void:
	_sending = false
	input.editable = true
	_send.text = "Kirim"
	if error.is_empty():
		input.clear()
	_refresh()
	if error.is_empty():
		_say("Laporan terkirim. Makasih, ya.", Ui.GOLD)
	else:
		_say(ERRORS.get(error, ERRORS.failed), Color(1.0, 0.62, 0.55))


func _refresh() -> void:
	if input.text.length() > Report.MAX_LENGTH:
		input.text = input.text.left(Report.MAX_LENGTH)
		input.set_caret_line(input.get_line_count() - 1)
		input.set_caret_column(input.get_line(input.get_caret_line()).length())
	var n := input.text.strip_edges().length()
	_count.text = "%d/%d" % [input.text.length(), Report.MAX_LENGTH]
	_send.disabled = _sending or n < Report.MIN_LENGTH
	if not _sending and n > 0:
		_say("Tulis minimal %d karakter." % Report.MIN_LENGTH if n < Report.MIN_LENGTH else "", Ui.MUTED)


func _submit() -> void:
	input.release_focus()
	_sending = true
	input.editable = false
	_send.disabled = true
	_send.text = "Mengirim..."
	_say("", Ui.MUTED)
	submitted.emit(input.text.strip_edges())


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
