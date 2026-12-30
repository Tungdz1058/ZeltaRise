shader_type spatial;
// Zombie nổ: thân phồng lên, mụn mủ và gân sáng dần trước khi nổ.
uniform sampler2D c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D m : filter_linear_mipmap_anisotropic;
instance uniform float swell = 0.0;
void vertex() {
	float s = smoothstep(26.0, 46.0, VERTEX.z) * smoothstep(66.0, 56.0, VERTEX.z);
	VERTEX += NORMAL * swell * s * (3.4 + 0.7 * sin(TIME * 34.0));
}
void fragment() {
	vec3 o = texture(m, UV).rgb;
	vec3 a = texture(c, UV).rgb;
	ALBEDO = mix(a, a * vec3(1.35, 0.95, 0.75), swell);
	ROUGHNESS = o.g; SPECULAR = 0.55; AO = o.r;
	NORMAL_MAP = texture(n, UV).rgb; NORMAL_MAP_DEPTH = 1.3;
	EMISSION = vec3(0.95, 0.62, 0.08) * o.b * o.b * (0.05 + swell * swell * 2.6);
}
