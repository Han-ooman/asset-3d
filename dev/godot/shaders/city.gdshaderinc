// Seluruh kota: warna di vertex, motif bahan dari alpha vertex.
// Port dari dev/game/src/world/finish.js. CUT = varian berlubang di sekitar
// pemain, hanya dipasang pada petak yang menutupinya (lihat main.gd).

#ifdef CUT
uniform vec3 hero;
uniform float cut = 0.0;
#endif
varying vec3 world;
varying vec3 tint;
varying flat int kind;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = to_linear(COLOR.rgb);
	kind = int(round(COLOR.a * 255.0 / 32.0));
}

void fragment() {
#ifdef CUT
	if (!IN_SHADOW_PASS) {
		vec3 h = (VIEW_MATRIX * vec4(hero, 1.0)).xyz;
		float near = length((VERTEX.xy - h.xy) * vec2(1.0, 0.85));
		float noise = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		// Dibatasi 0.8 supaya sebagian piksel pohon atau bangunan tetap tersisa.
		float hole = cut * 0.8 * (1.0 - smoothstep(1.9, 3.1, near));
		// Semak yang mengelilingi badan ikut dibuka, lantai di bawah kaki tidak.
		bool around = near < 1.3 && world.y > hero.y - 0.75 && VERTEX.z > h.z - 0.3;
		bool front = world.y > 0.5 && VERTEX.z > h.z + 0.7;
		if ((front || around) && hole > 0.06 + 0.88 * noise) {
			discard;
		}
	}
#endif
	vec3 c = tint;
	vec3 p = world;
	if (kind == 1) {
		float row = p.y * 3.8;
		float along = (p.x + p.z) * 1.95 + 0.5 * floor(row);
		float aa = 1.0 - smoothstep(0.24, 0.68, fwidth(row));
		float seam = smoothstep(0.78, 1.0, fract(row)) + 0.45 * smoothstep(0.88, 1.0, fract(along));
		c *= 1.0 + aa * (0.105 - 0.26 * seam - 0.1 * fract(row));
	} else if (kind == 2) {
		float grain = sin(28.0 * p.y + 1.8 * sin(2.0 * p.x + p.z) + 0.95 * sin(6.0 * p.z));
		c *= 1.0 + 0.084 * grain * (1.0 - smoothstep(0.05, 0.21, fwidth(p.y)));
	} else if (kind == 3) {
		float band = smoothstep(0.24, 0.8, fract(0.33 * p.y + 0.2 * (p.x + p.z)));
		c = mix(c, vec3(0.27, 0.51, 0.54), 0.12 + 0.19 * band);
	} else if (kind == 4) {
		c *= 1.05 + 0.095 * sin(p.y * 5.0 + p.x);
	} else if (kind == 5) {
		c *= 0.975 + 0.045 * sin(p.x * 0.81 + sin(p.z)) + 0.044 * cos(0.35 * p.z + 0.3 * p.x);
	} else if (kind == 6) {
		vec2 grid = p.xz * 0.57;
		grid.x += 0.5 * floor(grid.y);
		float edge = max(fract(grid.x), fract(grid.y));
		c *= 1.0 - 0.13 * smoothstep(0.95, 1.0, edge) * (1.0 - smoothstep(0.04, 0.17, fwidth(p.z)));
	}
	if (kind == 3 || kind == 4) {
		float shine = pow(max(dot(NORMAL, normalize(VIEW + vec3(-0.38, 0.72, 0.55))), 0.0), 20.0);
		EMISSION = c * (0.12 + 0.64 * shine);
	}
	ALBEDO = c;
}
