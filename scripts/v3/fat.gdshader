shader_type spatial;
// Zombie nổ: thân phồng lên, mụn mủ và gân sáng dần trước khi nổ.
uniform sampler2D c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D m : filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 hot : source_color = vec3(0.95, 0.62, 0.08);
instance uniform float swell = 0.0;
instance uniform vec4 state = vec4(0.0);
void vertex() {
	float s = smoothstep(26.0, 46.0, VERTEX.z) * smoothstep(66.0, 56.0, VERTEX.z);
	VERTEX += NORMAL * swell * s * (3.4 + 0.7 * sin(TIME * 34.0));
}
void fragment() {
	vec3 o = texture(m, UV).rgb;
	vec3 a = texture(c, UV).rgb * tint;
	ALBEDO = mix(a, a * vec3(1.35, 0.95, 0.75), swell);
	ROUGHNESS = o.g; SPECULAR = 0.55; AO = o.r;
	NORMAL_MAP = texture(n, UV).rgb; NORMAL_MAP_DEPTH = 1.3;
	EMISSION = hot * o.b * o.b * (0.05 + swell * swell * 2.6) + vec3(0.2, 0.5, 1.0) * state.y * 0.5 + vec3(0.9, 0.25, 0.04) * state.x * 0.5;
}
