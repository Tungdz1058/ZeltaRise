shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// Nước hồ độc: đục, có váng, gợn sóng, bọt quanh chỗ nông.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_t : hint_depth_texture, filter_linear;
uniform vec3 shallow : source_color = vec3(0.085, 0.115, 0.055);
uniform vec3 deep : source_color = vec3(0.015, 0.045, 0.03);
uniform vec3 scum : source_color = vec3(0.115, 0.135, 0.050);
uniform float wave = 0.045;
uniform vec3 swirl = vec3(0.0);         // xoáy: tâm x, z và độ mạnh
varying vec3 wp;
float hgt(vec2 p) {
	float t = TIME;
	return (sin(p.x * 0.9 + t * 1.3) * cos(p.y * 0.7 - t * 0.9) + 0.5 * sin(p.x * 2.3 - t * 1.9 + p.y * 1.7)) * wave;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += hgt(wp.xz);
}
void fragment() {
	vec2 p = wp.xz;
	if (swirl.z > 0.0) {
		vec2 d = p - swirl.xy; float r = length(d); float a = swirl.z * TIME * 0.6 * 14.0 / (r + 6.0);
		p = swirl.xy + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	}
	float t = TIME * 0.03;
	vec3 a = texture(noise, p * 0.11 + vec2(t, t * 0.6)).rgb;
	vec3 b = texture(noise, p * 0.31 - vec2(t * 1.4, -t)).rgb;
	vec3 c = texture(noise, p * 0.05 + a.rg * 0.06).rgb;
	vec2 g = (a.rg + b.gb - 1.0) * 0.55;
	float z = texture(depth_t, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float thick = clamp((VERTEX.z - v.z / v.w), 0.0, 30.0);
	float edge = smoothstep(0.42, 0.0, thick + (b.r - 0.5) * 0.35);
	float sc = smoothstep(0.58, 0.74, c.r * 0.65 + a.b * 0.40);
	vec3 col = mix(shallow, deep, smoothstep(0.0, 1.6, thick));
	col = mix(col, scum * (0.6 + b.g * 0.7), sc * 0.85);
	col = mix(col, vec3(0.26, 0.29, 0.20), edge * 0.55);
	ALBEDO = col;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x, 0.0, g.y, 0.0)).xyz * mix(0.45, 0.10, sc));
	ROUGHNESS = mix(0.07, 0.65, max(sc, edge * 0.6));
	SPECULAR = 0.5;
	ALPHA = clamp(smoothstep(0.0, 0.55, thick) * 0.94 + edge * 0.4, 0.0, 0.96);
}
