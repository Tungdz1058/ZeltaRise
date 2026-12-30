shader_type spatial;
// Đất đầm lầy: chỗ khô, bùn ướt bóng, đáy nước. COLOR.r: bùn, COLOR.g: sâu dưới nước.
uniform sampler2D a_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D c_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D c_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D c_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float hard = 0.5;        // chỗ khô là nền xây (1) hay đất (0)
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = wp.xz;
	vec3 n0 = texture(noise, u * 0.031).rgb;
	vec3 n1 = texture(noise, u * 0.13 + 0.37).rgb;
	float mix_ab = smoothstep(0.40, 0.60, n0.r * 0.7 + n1.g * 0.4 + (0.5 - hard) * 0.5);
	vec2 ua = u * 0.34, ub = u * 0.27 + 0.4, uc = u * 0.31;
	vec3 c = mix(texture(a_c, ua).rgb, texture(b_c, ub).rgb, mix_ab) * vec3(0.78, 0.82, 0.70);
	vec3 m = mix(texture(a_m, ua).rgb, texture(b_m, ub).rgb, mix_ab);
	vec3 n = mix(texture(a_n, ua).rgb, texture(b_n, ub).rgb, mix_ab);
	float mud = smoothstep(0.25, 0.75, COLOR.r + (n1.r - 0.5) * 0.7);
	vec3 mc = texture(c_c, uc).rgb * vec3(0.42, 0.40, 0.28);
	vec3 mm = texture(c_m, uc).rgb;
	c = mix(c, mc, mud); m = mix(m, mm, mud); n = mix(n, texture(c_n, uc).rgb, mud);
	float w = n0.g * 0.6 + n1.b * 0.4 + mud * 0.25;
	float pud = smoothstep(0.62, 0.70, w) * (1.0 - smoothstep(0.1, 0.5, COLOR.g));
	c *= mix(1.0, 0.55, max(mud * 0.5, pud));
	c = mix(c, c * vec3(0.35, 0.55, 0.30), COLOR.g * 0.8);
	c *= 0.62 + 0.38 * smoothstep(0.1, 0.6, n1.b);
	ALBEDO = c;
	ROUGHNESS = mix(mix(clamp(m.g, 0.45, 1.0), 0.32, mud * 0.85), 0.06, pud);
	SPECULAR = 0.45;
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), pud * 0.95);
	NORMAL_MAP_DEPTH = 1.3;
	AO = m.r;
}
