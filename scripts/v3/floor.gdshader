shader_type spatial;
// Sàn bê tông cũ: hai lớp vật liệu, vạch sơn mòn, chỗ ẩm và vũng nước.
uniform sampler2D a_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float lines = 1.0;
uniform float damp_k = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = wp.xz;
	vec3 n0 = texture(noise, u * 0.031).rgb;
	vec3 n1 = texture(noise, u * 0.13 + 0.37).rgb;
	float k = smoothstep(0.42, 0.62, n0.r * 0.75 + n1.g * 0.35);
	vec2 ua = u * 0.36; vec2 ub = u * 0.29 + 0.4;
	vec3 c = mix(texture(a_c, ua).rgb * vec3(0.80, 0.84, 0.90), texture(b_c, ub).rgb * 1.25, k);
	vec3 m = mix(texture(a_m, ua).rgb, texture(b_m, ub).rgb, k);
	vec3 n = mix(texture(a_n, ua).rgb, texture(b_n, ub).rgb, k);
	// vạch sơn vàng hai bên lối đi
	float q = mod(u.y - 4.66, 5.0);
	float ln = (1.0 - smoothstep(0.045, 0.055, abs(q))) + (1.0 - smoothstep(0.045, 0.055, abs(q - 2.68)));
	ln *= lines * step(5.5, u.x) * step(u.x, 54.5) * step(3.0, u.y) * smoothstep(0.38, 0.6, n1.g + m.r * 0.15);
	c = mix(c, vec3(0.50, 0.36, 0.07) * (0.55 + 0.45 * m.r), ln * 0.75);
	// ẩm và vũng nước, nước đọng ở chỗ trũng
	float w = n0.r * 0.62 + n1.r * 0.30 + (1.0 - m.r) * 0.10 - 0.10 * (1.0 - damp_k);
	float damp = smoothstep(0.50, 0.66, w);
	float pud = smoothstep(0.665, 0.70, w + (1.0 - m.g) * 0.03);
	c *= mix(1.0, 0.50, damp); c = mix(c, c * 0.55, pud);
	c *= 0.62 + 0.38 * smoothstep(0.1, 0.6, n1.b);
	ALBEDO = c;
	ROUGHNESS = mix(mix(clamp(m.g * 1.05, 0.45, 1.0), 0.30, damp), 0.035, pud);
	SPECULAR = mix(0.4, 0.55, pud);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), pud * 0.985);
	NORMAL_MAP_DEPTH = 1.25;
	AO = m.r;
}
