extends Node
## Kota online. Kosongkan relay atau tiket = diam, game tetap jalan sendiri.
## Relay mengirim paling banyak 10 pemain terdekat. Chat publik ke seluruh kota.
## Nama datang dari server.

const Boot := preload("res://boot.gd")
const Hero := preload("res://hero.gd")

const SEND_EVERY := 0.1
const CHAT_MAX := 120
const BUBBLE_SEC := 4.0
## Lebih jauh dari ini dianggap pindah tempat, bukan berjalan.
const JUMP_CUT := 6.0

signal chat_received(id: String, name: String, text: String)

var _ws := WebSocketPeer.new()
var _hello := false
var _send_acc := 0.0
var _peers := {}
var _moves := {}
var _root: Node3D
var _self_id := ""
var _bubbles := {}
## Mati = chat pemain lain tidak ditampilkan.
var chat_on := true


## Boleh dipanggil lagi saat game dibuka ulang: sambungan lama diganti.
func start(root: Node3D) -> void:
	_root = root
	_ws.close()
	_ws = WebSocketPeer.new()
	_clear()
	var relay := Boot.relay_url()
	var ticket := Boot.ticket()
	if relay.is_empty() or ticket.is_empty():
		return
	var url := relay.trim_suffix("/") + "/ws"
	var err := _ws.connect_to_url(url)
	if err != OK:
		print("BJL online gagal sambung")
		_ws.close()


func stop() -> void:
	_ws.close()
	_clear()


func live() -> bool:
	return _hello and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func self_id() -> String:
	return _self_id


func bubble(id: String) -> String:
	var row: Variant = _bubbles.get(id)
	if row is Dictionary and float(row.until) > Time.get_ticks_msec() / 1000.0:
		return str(row.text)
	return ""


func send_chat(raw: String) -> void:
	if not live():
		return
	var text := raw.strip_edges()
	if text.is_empty():
		return
	if text.length() > CHAT_MAX:
		text = text.substr(0, CHAT_MAX)
	_ws.send_text(JSON.stringify({"t": "chat", "text": text}))


func tick(dt: float, pos: Vector2, height: float, yaw: float, jump: bool) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not _hello:
		_ws.send_text(JSON.stringify({"t": "hello", "ticket": Boot.ticket(), "city": Boot.map_id()}))
		_hello = true
	_glide(dt)
	if state != WebSocketPeer.STATE_OPEN:
		return
	while _ws.get_available_packet_count() > 0:
		_read(_ws.get_packet().get_string_from_utf8())
	_send_acc += dt
	if _send_acc < SEND_EVERY:
		return
	_send_acc = 0.0
	_ws.send_text(JSON.stringify({
		"t": "pose",
		"x": pos.x,
		"y": pos.y,
		"h": height,
		"yaw": yaw,
		"jump": jump,
	}))


func _read(raw: String) -> void:
	var data: Variant = JSON.parse_string(raw)
	if not data is Dictionary:
		return
	var msg: Dictionary = data
	var kind := str(msg.get("t", ""))
	if kind == "full" or kind == "bad":
		print("BJL online ", kind)
		_ws.close()
		_clear()
		return
	if kind == "welcome":
		_self_id = str(msg.get("id", ""))
		print("BJL online ", msg.get("name", ""))
		return
	if kind == "chat":
		_hear(msg)
		return
	if kind != "near":
		return
	var seen := {}
	for peer in msg.get("peers", []):
		if not peer is Dictionary:
			continue
		var id := str(peer.get("id", ""))
		if id.is_empty():
			continue
		seen[id] = true
		_show(id, peer)
	for id in _peers.keys():
		if not seen.has(id):
			_peers[id].queue_free()
			_peers.erase(id)
			_moves.erase(id)


func _hear(msg: Dictionary) -> void:
	var id := str(msg.get("id", ""))
	var nama := str(msg.get("name", ""))
	var text := str(msg.get("text", "")).strip_edges()
	if not chat_on or id.is_empty() or text.is_empty():
		return
	_bubbles[id] = {"text": text, "until": Time.get_ticks_msec() / 1000.0 + BUBBLE_SEC}
	chat_received.emit(id, nama, text)
	if _peers.has(id):
		_paint_bubble(id, nama)


func set_chat(on: bool) -> void:
	chat_on = on
	if not on:
		_bubbles.clear()
		for id: String in _peers:
			_paint_bubble(id)


## Label di atas kepala pemain, untuk nama dan balon chat.
static func name_tag() -> Label3D:
	var tag := Label3D.new()
	tag.name = "Nama"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 28
	tag.pixel_size = 0.012
	tag.position = Vector3(0, 1.7, 0)
	tag.modulate = Color.hex(0x192237ff)
	return tag


func _show(id: String, peer: Dictionary) -> void:
	var node: Node3D = _peers.get(id)
	if node == null:
		node = Node3D.new()
		var hero := Hero.new()
		hero.name = "Hero"
		node.add_child(hero)
		node.add_child(name_tag())
		_root.add_child(node)
		_peers[id] = node
		_moves[id] = {"from": Vector3.INF, "to": Vector3.INF, "yaw": 0.0, "t": 0.0, "span": SEND_EVERY, "jump": false, "air": -1.0}
	var x := float(peer.get("x", 0.0))
	var y := float(peer.get("y", 0.0))
	var h := float(peer.get("h", 0.0))
	var move: Dictionary = _moves[id]
	var to := Vector3(x, h, -y)
	move.yaw = float(peer.get("yaw", 0.0))
	if not move.to.is_finite() or node.position.distance_to(to) > JUMP_CUT:
		node.position = to
		node.rotation.y = move.yaw
	move.from = node.position
	move.to = to
	# Jarak antar kabar diukur, jadi gerak tetap rata walau jaringan naik turun.
	move.span = clampf(lerpf(move.span, maxf(move.t, 0.03), 0.3), 0.05, 0.3)
	move.t = 0.0
	move.jump = bool(peer.get("jump", false))
	_paint_bubble(id, str(peer.get("name", "")))


## Isi jeda antar kabar relay supaya pemain lain melangkah, bukan meluncur.
func _glide(dt: float) -> void:
	for id: String in _peers:
		var node: Node3D = _peers[id]
		var move: Dictionary = _moves[id]
		var hero: Node3D = node.get_node("Hero")
		var was := node.position
		move.t += dt
		# Sedikit lebih lambat dari jeda kabar: kabar yang telat tidak membuatnya tersendat.
		node.position = move.from.lerp(move.to, minf(1.0, move.t / (move.span * 1.4)))
		node.rotation.y = lerp_angle(node.rotation.y, move.yaw, 1.0 - exp(-14.0 * dt))
		var speed := Vector2(node.position.x - was.x, node.position.z - was.z).length() / maxf(dt, 0.001)
		if move.air >= 0.0:
			move.air += dt
			if move.air >= hero.duration:
				hero.plant()
				move.air = -1.0
		elif move.jump:
			hero.launch(speed)
			move.air = 0.0
		hero.animate(dt, speed, move.air)


func _paint_bubble(id: String, nama := "") -> void:
	if not _peers.has(id):
		return
	var tag: Label3D = _peers[id].get_node("Nama")
	if nama.is_empty():
		nama = tag.text.split("\n")[0]
	var line := bubble(id)
	tag.text = nama if line.is_empty() else "%s\n%s" % [nama, line]


func _clear() -> void:
	for id in _peers.keys():
		_peers[id].queue_free()
	_peers.clear()
	_moves.clear()
	_bubbles.clear()
	_self_id = ""
	_hello = false
