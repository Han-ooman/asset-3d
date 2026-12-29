shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
uniform vec3 kaki = vec3(500.0);
uniform float angin : hint_range(0.0, 2.0) = 1.0;
uniform vec3 pangkal : source_color = vec3(0.31,0.51,0.16);
uniform vec3 pucuk : source_color = vec3(0.81,0.90,0.36);
varying vec3 tint;

void vertex() {
    vec2 pos = MODEL_MATRIX[3].xz;
    vec2 d = pos - kaki.xz;
    float dekat = (1.0-smoothstep(0.015,0.32,dot(d,d))) * (1.0-smoothstep(0.1,0.64,abs(kaki.y-MODEL_MATRIX[3].y)));
    float gelombang = sin(dot(pos,vec2(1.27,0.68)) - TIME*2.15 + INSTANCE_CUSTOM.r*0.65);
    float t = UV.y;
    VERTEX *= 0.72 + 0.46*INSTANCE_CUSTOM.r;
    vec2 shift = vec2(0.052,0.021)*angin*(gelombang+0.25) + d*0.40*dekat;
    vec3 offset = vec3(shift.x,-0.102*dekat,shift.y)*t;
    VERTEX += transpose(mat3(MODEL_MATRIX))*offset;
    NORMAL = vec3(0.0,1.0,0.0);
    tint = mix(pangkal,pucuk,t*(0.64+0.36*INSTANCE_CUSTOM.g))*(0.78+0.28*INSTANCE_CUSTOM.b);
}
void fragment() {
    ALBEDO = tint;
    NORMAL = VIEW_MATRIX[1].xyz;
}
