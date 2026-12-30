shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec4 warna : source_color = vec4(1.0);
uniform vec3 hero;
uniform float cut = 0.0;
void fragment(){
	if (!IN_SHADOW_PASS) {
		vec3 h = (VIEW_MATRIX * vec4(hero,1.0)).xyz;
		float r = length((VERTEX.xy-h.xy)*vec2(1.0,0.85));
		float noise = fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715))));
		// Dither tipis, sama seperti Keraton: rumah tetap utuh.
		float hole = cut*0.42*(1.0-smoothstep(1.45,2.45,r));
		if (VERTEX.z > h.z+0.7 && hole > 0.06+0.88*noise) discard;
	}
	ALBEDO = warna.rgb;
	ROUGHNESS = 1.0;
}
