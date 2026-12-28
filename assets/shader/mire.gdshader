shader_type canvas_item;
// Bùn và nước. Kênh đỏ của ảnh là bùn, kênh xanh lá là lòng hồ; lấy mẫu mịn rồi cắt ngưỡng nên bờ cong tự nhiên.
uniform float flood = 0.0;
uniform vec2 area = vec2(1024.0, 704.0);
uniform float t = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.55); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(UV * area);
	vec4 m = texture(TEXTURE, (p + 0.5) / area);
	float n = noise(p / 9.0);
	float k = max(m.r, m.g) + (n - 0.5) * 0.36;
	if (k < 0.5) { discard; }
	float lake = step(m.r, m.g);
	float v = noise(p / 17.0) * 0.6 + noise(p / 5.0) * 0.4;
	vec3 mud = mix(vec3(0.17, 0.13, 0.09), vec3(0.33, 0.25, 0.16), floor(v * 5.0) / 5.0);
	float pud = noise(p / 22.0 + vec2(3.0, 7.0));                          // vũng nước đọng
	if (pud > 0.76) { mud = mix(vec3(0.17, 0.19, 0.11), vec3(0.25, 0.31, 0.16), step(0.84, pud + 0.05 * sin(t * 1.5 + p.x * 0.2))); }
	vec3 bed = mix(vec3(0.15, 0.17, 0.12), vec3(0.27, 0.29, 0.19), floor(v * 5.0) / 5.0);
	if (pud > 0.62) { bed = mix(vec3(0.12, 0.23, 0.17), vec3(0.20, 0.37, 0.24), step(0.72, pud + 0.04 * sin(t * 1.7 + p.y * 0.2))); }
	float w = noise(vec2(p.x / 26.0 + t * 0.35, p.y / 7.0 + sin(t * 0.7 + p.x * 0.03))) * 0.65 + noise(vec2(p.x / 11.0 - t * 0.5, p.y / 4.0)) * 0.35;
	vec3 sea = mix(vec3(0.08, 0.24, 0.20), vec3(0.20, 0.44, 0.28), floor(w * 5.0) / 5.0);
	if (w > 0.72) { sea = vec3(0.52, 0.78, 0.42); }
	vec3 lakec = mix(bed, sea, smoothstep(0.0, 1.0, clamp(flood * 1.6 - (1.0 - k) * 0.9, 0.0, 1.0)));
	vec3 c = mix(mud, lakec, lake);
	if (k < 0.57) { c *= lake * flood > 0.5 ? 1.7 : 0.62; }
	COLOR = vec4(c * 1.25, 1.0);
}
