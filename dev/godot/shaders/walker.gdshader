shader_type spatial;
render_mode specular_disabled;
// Satu mesh untuk semua warga dan NPC.
// UV.x: arah ayun (0 = diam). UV2.x: tinggi sendi.
// UV.y: 1 = warna baju per orang, 2 = kopiah (krem tiap orang ketiga).
// INSTANCE_CUSTOM: x = sudut ayun kaki (dihitung dari jarak tempuh), yzw = warna baju.

varying vec3 tint;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	float swing = INSTANCE_CUSTOM.x * UV.x;
	float s = sin(swing);
	float k = cos(swing);
	float y = VERTEX.y - UV2.x;
	VERTEX = vec3(VERTEX.x, UV2.x + y * k - VERTEX.z * s, y * s + VERTEX.z * k);
	NORMAL = vec3(NORMAL.x, NORMAL.y * k - NORMAL.z * s, NORMAL.y * s + NORMAL.z * k);
	vec3 c = COLOR.rgb;
	if (UV.y > 1.5) {
		c = INSTANCE_ID % 3 == 0 ? vec3(1.0, 0.929, 0.737) : c;
	} else if (UV.y > 0.5) {
		c = INSTANCE_CUSTOM.yzw;
	}
	tint = to_linear(c);
}

void fragment() {
	ALBEDO = tint;
}
