shader_type spatial;
// Mặt băng chuyền trôi theo chiều đang chạy.
uniform sampler2D a_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float run = 0.0;                // đã trôi bao nhiêu mét
instance uniform float dir = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(wp.x - run * dir, wp.z);
	float s = fract(u.x * 1.25);
	float gap = smoothstep(0.03, 0.0, min(s, 1.0 - s));
	vec3 c = texture(a_c, u * 0.8).rgb * vec3(0.30, 0.30, 0.32);
	vec3 n1 = texture(noise, u * 0.17).rgb;
	float y = fract(wp.z * 0.5);
	float ch = abs(fract(u.x * 0.5 - abs(y - 0.5) * 0.5 * dir) - 0.5);        // mũi tên sơn vàng chỉ chiều chạy
	float ar = smoothstep(0.42, 0.44, ch) * step(0.22, y) * step(y, 0.78) * smoothstep(0.25, 0.5, n1.g);
	c = mix(c, vec3(0.45, 0.31, 0.05), ar * 0.7);
	c *= 1.0 - gap * 0.85;
	ALBEDO = c * (0.6 + 0.5 * n1.b);
	NORMAL_MAP = texture(a_n, u * 0.8).rgb;
	ROUGHNESS = clamp(texture(a_m, u * 0.8).g * 0.9, 0.3, 1.0);
	METALLIC = 0.35;
	SPECULAR = 0.5;
}
