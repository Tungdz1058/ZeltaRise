shader_type spatial;
// Thịt, chất nhầy của ổ sinh sản và The Mireborn: ảnh phủ theo ba hướng, gân đập, mặt ướt bóng.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D skin_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base : source_color = vec3(0.34, 0.17, 0.13);
uniform vec3 vein : source_color = vec3(0.42, 0.62, 0.16);
uniform float slime = 0.4;         // lớp nhầy xanh
uniform float burnt = 0.0;
uniform float beat = 1.0;
uniform float hit = 0.0;
uniform float fury = 0.0;
uniform float k = 0.55;             // độ dày của hoa văn
uniform float fine = 0.0;           // thêm lớp hoa văn nhỏ cho vật to
uniform float swell = 0.05;
// Ống uốn cong: tay của The Mireborn. bend > 0 thì lưới là một ống dài 1 mét dọc trục z.
uniform float bend = 0.0;
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2;
uniform float r0 = 1.0; uniform float r1 = 0.6;
varying vec3 q; varying vec3 qn;
vec3 path(float t) { return mix(mix(p0, p1, t), mix(p1, p2, t), t); }
void vertex() {
	if (bend > 0.5) {
		float t = clamp(VERTEX.z, 0.0, 1.0);
		vec3 c = path(t), d = normalize(path(t + 0.01) - path(t - 0.01));
		vec3 x = normalize(cross(vec3(0.02, 1.0, 0.03), d)), y = cross(d, x);
		float len = length(p1 - p0) + length(p2 - p1);
		float r = mix(r0, r1, t) * (1.0 + 0.10 * sin(t * len * 2.6 + TIME * 1.7) + 0.07 * sin(t * len * 7.1));
		vec2 u = VERTEX.xy;
		q = vec3(u * r * 1.2, t * len);
		VERTEX = c + (x * u.x + y * u.y) * r;
		NORMAL = normalize(x * u.x + y * u.y); qn = vec3(u, 0.15);
	} else {
		q = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz + vec3(MODEL_MATRIX[3].x * 0.13); qn = abs(NORMAL);
	}
	float n = textureLod(noise, q.xz * 0.21 + q.y * 0.17, 0.0).r;
	VERTEX += NORMAL * ((n - 0.5) * swell * 2.4 + 0.012 * beat * sin(TIME * 4.0 + q.y * 2.0));
	TANGENT = normalize(cross(NORMAL, vec3(0.01, 1.0, 0.02)));
	BINORMAL = cross(NORMAL, TANGENT);
}
void fragment() {
	vec3 w = pow(abs(normalize(qn)), vec3(4.0)); w /= (w.x + w.y + w.z);
	vec2 a = q.zy * k, b = q.xz * k, c = q.xy * k;
	vec3 col = texture(skin_c, a).rgb * w.x + texture(skin_c, b).rgb * w.y + texture(skin_c, c).rgb * w.z;
	vec3 nm = texture(skin_n, a).rgb * w.x + texture(skin_n, b).rgb * w.y + texture(skin_n, c).rgb * w.z;
	if (fine > 0.0) {
		vec3 c2 = texture(skin_c, a * 4.3 + 0.2).rgb * w.x + texture(skin_c, b * 4.3 + 0.2).rgb * w.y + texture(skin_c, c * 4.3 + 0.2).rgb * w.z;
		vec3 n2_ = texture(skin_n, a * 4.3 + 0.2).rgb * w.x + texture(skin_n, b * 4.3 + 0.2).rgb * w.y + texture(skin_n, c * 4.3 + 0.2).rgb * w.z;
		col *= mix(vec3(1.0), c2 * 3.4, fine); nm = mix(nm, n2_, 0.45 * fine);
	}
	float lum = dot(col, vec3(0.3, 0.6, 0.1));
	float n1 = texture(noise, q.xy * 0.13 + q.z * 0.11).r, n2 = texture(noise, q.zy * 0.33 + q.x * 0.21).g, n3 = texture(noise, q.xz * 0.9 + q.y * 0.7).b;
	vec3 f = base * mix(0.45 + lum * 2.2, 0.12 + lum * 2.7, fine) * (0.6 + 0.8 * n1);
	float v = smoothstep(0.045, 0.0, abs(n1 * 0.6 + n2 * 0.4 - 0.5));
	f = mix(f, base * vec3(0.55, 0.15, 0.18), smoothstep(0.55, 0.72, n2) * 0.7);
	float s = slime * smoothstep(0.30, 0.56, n2 * 0.6 + n1 * 0.45 + slime * 0.12);
	f = mix(f, vec3(0.045, 0.095, 0.045) * (0.3 + n3 + lum * 1.2), s * 0.9);
	f = mix(f, vec3(0.012), burnt * smoothstep(0.2, 0.6, n1 + burnt * 0.6));
	f = mix(f, vec3(0.8, 0.75, 0.65), hit * 0.35);
	ALBEDO = f;
	ROUGHNESS = mix(mix(0.42, 0.10, s), 0.95, burnt);
	SPECULAR = 0.55;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 1.6;
	float live = (1.0 - burnt) * (0.55 + 0.45 * sin(TIME * 3.0 * beat + q.y * 3.0));
	EMISSION = vein * v * live * 0.55 * beat + vec3(1.0, 0.12, 0.03) * (fury * v * 1.8 + burnt * v * 1.4 * step(burnt, 0.95)) + f * hit * 0.8;
}
