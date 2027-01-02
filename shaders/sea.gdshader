shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_always;
// The sea: waves, a soft sky shine and white lines that wander.
uniform vec3 deep : source_color = vec3(0.05, 0.42, 0.68);
uniform vec3 shine : source_color = vec3(0.45, 0.88, 0.95);
uniform float clock = 0.0;
uniform float rough = 1.0;
varying vec2 at;
float wave(vec2 p) { return sin(p.x * 0.9 + clock * 1.1) * 0.5 + sin(p.y * 1.2 - clock * 0.9 + p.x * 0.4) * 0.35 + sin((p.x + p.y) * 2.3 + clock * 1.7) * 0.15; }
float cell(vec2 p) {
	p += vec2(sin(p.y * 1.7 + clock * 0.6), cos(p.x * 1.5 - clock * 0.5)) * 0.3;
	vec2 q = abs(fract(p) - 0.5);
	vec2 r = abs(fract(p * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) + 0.3) - 0.5);
	return 1.0 - min(min(q.x, q.y), min(r.x, r.y)) * 2.0;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w.xz;
	VERTEX.y += wave(at) * 0.07 * rough;
	float e = 0.15;
	NORMAL = normalize(vec3(-(wave(at + vec2(e, 0.0)) - wave(at)) * 0.22 * rough / e, 1.0, -(wave(at + vec2(0.0, e)) - wave(at)) * 0.22 * rough / e));
}
void fragment() {
	float up = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float net = smoothstep(0.86, 0.98, cell(at * 0.8)) * 0.035;
	ALBEDO = mix(deep, shine, clamp(up + net + (wave(at) * 0.5 + 0.2) * 0.14, 0.0, 1.0));
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
	ALPHA = clamp(0.74 + up * 0.3 + net, 0.0, 1.0);
}
