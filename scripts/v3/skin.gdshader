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
uniform vec3 glow : source_color = vec3(0.95, 0.75, 0.30);
uniform float glow_k = 1.6;
uniform sampler2D mud_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float mud = 0.0;          // The Mireborn: rễ và bùn mọc kín da
instance uniform vec4 state = vec4(0.0);   // cháy, điện giật, nổi điên, nhầy
instance uniform float seed = 0.0;
instance uniform float gore = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; VERTEX += NORMAL * state.w * 0.02 * (1.0 + 0.6 * sin(VERTEX.y * 19.0 + TIME * 2.0 + seed * 7.0)); }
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
	a = mix(a, a * 0.15 + vec3(0.02, 0.008, 0.004), state.x * smoothstep(0.35, 0.65, q.g));
	float sl = state.w * smoothstep(0.30, 0.52, f.g * 0.6 + q.r * 0.5);       // lớp nhầy xanh bọc ngoài
	a = mix(a, vec3(0.10, 0.34, 0.16) * (0.6 + f.r * 0.8), sl * 0.8 * (1.0 - mud * 0.85));
	if (mud > 0.0) {
		vec3 r1 = texture(mud_c, UV * 7.0).rgb, r2 = texture(mud_c, UV * 23.0 + 0.3).rgb;
		float lu = dot(r1 * 0.65 + r2 * 0.35, vec3(0.33));
		vec3 g = texture(noise, UV * 3.0).rgb;
		vec3 mc = mix(vec3(0.16, 0.13, 0.085), vec3(0.19, 0.055, 0.040), smoothstep(0.45, 0.62, g.r)) * (0.10 + lu * 2.6);
		mc = mix(mc, vec3(0.045, 0.075, 0.035) * (0.4 + lu * 1.6), smoothstep(0.50, 0.66, g.g) * 0.8);
		a = mix(a, mc, mud);
		NORMAL_MAP = mix(NORMAL_MAP, texture(mud_n, UV * 7.0).rgb * 0.6 + texture(mud_n, UV * 23.0 + 0.3).rgb * 0.4, mud);
		NORMAL_MAP_DEPTH = 2.0;
		ROUGHNESS = mix(0.62, 0.20, smoothstep(0.45, 0.7, g.b));
	}
	ALBEDO = a; ROUGHNESS = mix(ROUGHNESS, 0.08, sl);
	vec3 e = glow * o.b * o.b * glow_k;
	e += vec3(1.0, 0.25, 0.04) * state.x * smoothstep(0.55, 0.8, q.g) * 1.2;
	e += vec3(0.25, 0.6, 1.0) * state.y * smoothstep(0.62, 0.7, texture(noise, op.xy * 1.7 + vec2(TIME * 1.9, op.z)).r) * 2.2;
	e += vec3(0.6, 0.02, 0.01) * state.z * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = e;
	BACKLIGHT = a * vec3(0.10, 0.03, 0.02);
}
