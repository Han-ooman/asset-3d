extends RefCounted
## Warna dan ikon yang dipakai bersama oleh HUD dan panel pengaturan.

const INK := Color(0.04, 0.11, 0.13)
const CREAM := Color(1.0, 0.976, 0.867)
const GOLD := Color(1.0, 0.77, 0.28)


## Ikon speaker selebar sekitar 30 satuan pada skala 1.
static func speaker(on: CanvasItem, at: Vector2, color: Color, k := 1.0, muted := false) -> void:
	on.draw_colored_polygon([at + Vector2(-14, -5) * k, at + Vector2(-8, -5) * k, at + Vector2(0, -12) * k,
		at + Vector2(0, 12) * k, at + Vector2(-8, 5) * k, at + Vector2(-14, 5) * k], color)
	if muted:
		on.draw_line(at + Vector2(5, -6) * k, at + Vector2(16, 6) * k, color, 3.0 * k, true)
		on.draw_line(at + Vector2(16, -6) * k, at + Vector2(5, 6) * k, color, 3.0 * k, true)
		return
	for r in [7.0, 13.0]:
		on.draw_arc(at + Vector2(1, 0) * k, r * k, -0.85, 0.85, 12, color, 3.0 * k, true)
