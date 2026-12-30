shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

// Penanda pemain: inti emas diapit tepi gelap, jadi selalu ada satu
// warna yang kontras di lantai krem, rumput, maupun bayangan.
uniform vec3 core : source_color;
uniform vec3 edge : source_color;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float px = fwidth(r) * 0.6;
	float band = abs(r - 0.78);
	ALBEDO = mix(core, edge, smoothstep(-px, px, band - 0.08));
	ALPHA = 0.55 * (1.0 - smoothstep(-px, px, band - 0.21));
}
