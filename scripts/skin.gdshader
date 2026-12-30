shader_type spatial;
render_mode cull_disabled;
// Da và áo zombie: máu tươi và nước làm bóng từng mảng, da mỏng hơi xuyên sáng.
uniform sampler2D c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D m : filter_linear_mipmap_anisotropic;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wet = 0.5;
uniform float bright = 1.0;
instance uniform float seed = 0.0;
instance uniform float gore = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec3 a = texture(c, UV).rgb * tint * bright;
	vec3 o = texture(m, UV).rgb;
	vec3 q = texture(noise, op.xy * vec2(0.9, 0.7) + vec2(seed * 0.37, op.z * 0.6 + seed)).rgb;
	float red = smoothstep(0.04, 0.22, a.r - max(a.g, a.b));
	vec3 f = texture(noise, op.xy * vec2(3.1, 2.3) + vec2(op.z * 2.0, seed)).rgb;      // mép loang mềm, lốm đốm nhỏ
	float bk = q.r * 0.62 + q.g * 0.30 + f.g * 0.20;
	float bl = smoothstep(0.84 - gore * 0.42, 1.04 - gore * 0.42, bk);
	a = mix(a, vec3(0.115, 0.007, 0.005) * (0.6 + q.b), bl * 0.85);
	float gl = max(red * 0.75, bl) * wet + smoothstep(0.55, 0.8, q.g) * wet * 0.35;
	ALBEDO = a;
	ROUGHNESS = clamp(mix(o.g, 0.17, clamp(gl, 0.0, 1.0)), 0.12, 1.0);
	SPECULAR = 0.5;
	NORMAL_MAP = texture(n, UV).rgb; NORMAL_MAP_DEPTH = 1.35;
	AO = o.r; AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = a * vec3(0.10, 0.03, 0.02);
}
