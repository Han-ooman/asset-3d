shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

// Penanda pemain: inti emas diapit tepi gelap, jadi selalu ada satu
// warna yang kontras di lantai krem, rumput, maupun bayangan.
uniform vec3 core : source_color;
uniform vec3 edge : source_color;

uniform float contour[81];

void vertex() {
	// PlaneMesh uses positive Z toward the bottom of the grid.
	ivec2 cell = ivec2(clamp(round((VERTEX.xz / 1.7 + 0.5) * 8.0), vec2(0.0), vec2(8.0)));
	VERTEX.y += contour[cell.y * 9 + cell.x];
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float px = fwidth(r) * 0.6;
	float band = abs(r - 0.78);
	ALBEDO = mix(core, edge, smoothstep(-px, px, band - 0.08));
	ALPHA = 1.0 - smoothstep(-px, px, band - 0.21);
}

