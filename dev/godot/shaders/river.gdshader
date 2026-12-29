shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Port dari dev/game/src/systems/river.js, tanpa hujan dan jejak perahu.

uniform sampler2D bank_map : filter_linear, repeat_disable;
varying vec3 river_pos;

void vertex() {
	river_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = river_pos.xz;
	vec2 coast = texture(bank_map, clamp(q / 224.0 + 0.5, 0.0, 1.0)).rg;
	vec2 p = mix(vec2(q.x, q.y + 0.14 * q.x), vec2(q.y, -q.x + 0.39 * q.y), coast.y);
	float t = TIME;
	float drift = p.x - t * 1.12;
	float a = sin(0.85 * drift + sin(0.45 * p.y + t * 0.27));
	float b = sin(2.95 * p.y + 0.73 * a + 0.31 * drift - t * 0.46);
	float c = sin(6.7 * p.y + 1.75 * a + 0.85 * drift + t * 0.57);
	float fine = 1.0 - smoothstep(0.15, 0.8, fwidth(p.y));
	float ripple = 0.47 * b + 0.33 * a + 0.2 * c * fine;
	float shallow = 1.0 - smoothstep(0.02, 0.86, coast.x + 0.04 * ripple);
	float rim = 1.0 - smoothstep(0.0, 0.073, coast.x + 0.023 * b);
	vec3 water = mix(vec3(0.021, 0.255, 0.315), vec3(0.137, 0.576, 0.51), shallow);
	water *= 1.0 + 0.14 * ripple + 0.05 * sin(0.56 * p.y + 0.32 * a);
	float fleck = smoothstep(0.65, 0.94, ripple) * fine;
	water = mix(water, vec3(0.73, 0.97, 0.94), clamp(0.27 * rim + 0.46 * fleck, 0.0, 0.94));
	float lace = sin(3.7 * p.x + 0.9 * b + t * 0.63) + cos(4.2 * p.y + 1.3 * a - t * 0.74);
	float web = max(0.0, 1.0 - abs(lace) * 0.98);
	float caustic = fine * web * web * web * web * web;
	vec3 bed = mix(vec3(0.009, 0.19, 0.22), vec3(0.27, 0.53, 0.38), shallow);
	bed += vec3(0.09, 0.17, 0.12) * caustic * (0.25 + 0.75 * shallow);
	// Versi web menumpuk dua lapis transparan; di sini satu lapis solid.
	float cover = clamp(0.32 + 0.19 * coast.x + 0.37 * fleck, 0.2, 1.0);
	ALBEDO = mix(bed, water, cover);
	EMISSION = vec3(0.36, 0.52, 0.53) * fleck * cover * 0.5;
}
