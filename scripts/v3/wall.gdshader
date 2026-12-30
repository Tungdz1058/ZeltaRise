shader_type spatial;
// Tường: nửa dưới sơn xanh bong tróc, nửa trên bê tông, vệt nước chảy, chân tường ẩm.
uniform sampler2D a_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D leak : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float paint = 1.0;   // nửa dưới có sơn không
uniform float band = 1.75;
uniform float roof = 8.0;
uniform float moss = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(wp.x + wp.z * 1.37, -wp.y);
	vec3 n0 = texture(noise, u * 0.045).rgb; vec3 n1 = texture(noise, u * 0.21).rgb;
	float hgt = band + (n1.g - 0.5) * 0.05;
	float lo = smoothstep(hgt + 0.012, hgt - 0.012, wp.y);
	if (paint < 0.01) lo = smoothstep(0.35, 0.65, n0.r * 0.7 + n1.g * 0.4 + (band - wp.y) * 0.10);
	vec2 ua = u * 0.42; vec2 ub = u * 0.33;
	vec3 ca = texture(a_c, ua).rgb; float g = dot(ca, vec3(0.3, 0.6, 0.1));
	ca = mix(ca, mix(vec3(g), ca, 0.55) * vec3(0.86, 0.94, 0.98), paint);
	vec3 c = mix(texture(b_c, ub).rgb * vec3(0.72, 0.73, 0.75), ca, lo);
	vec3 m = mix(texture(b_m, ub).rgb, texture(a_m, ua).rgb, lo);
	vec3 n = mix(texture(b_n, ub).rgb, texture(a_n, ua).rgb, lo);
	float stripe = smoothstep(0.05, 0.04, abs(wp.y - hgt - 0.04)) * smoothstep(0.35, 0.6, n1.g + 0.12);
	c = mix(c, vec3(0.13, 0.05, 0.035), stripe * 0.8 * paint);
	float lk = texture(leak, vec2(u.x * 0.17, clamp((roof - wp.y) / (roof * 0.82), 0.0, 0.99))).r * smoothstep(0.35, 0.7, n0.r + 0.1);
	c = mix(c, c * vec3(0.22, 0.20, 0.17), clamp(lk * 1.1, 0.0, 0.85));
	float base = smoothstep(0.9, 0.0, wp.y + (n1.r - 0.5) * 1.1);
	c *= mix(1.0, 0.42, base); c *= 0.6 + 0.4 * smoothstep(0.05, 0.6, n0.b);
	c = mix(c, c * vec3(0.55, 0.78, 0.38) + vec3(0.006, 0.012, 0.0), moss * smoothstep(0.35, 0.75, n1.g * 0.6 + n0.b * 0.6 + max(0.0, 0.5 - wp.y * 0.25)));
	float gy = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, mix(vec3(gy), c, 0.45) * vec3(0.80, 0.82, 0.74), step(0.01, moss));
	ALBEDO = c;
	ROUGHNESS = clamp(m.g * mix(1.0, 0.62, max(base, lk)), 0.25, 1.0);
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.35; AO = m.r; SPECULAR = 0.45;
}
