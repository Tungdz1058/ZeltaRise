shader_type canvas_item;
// Bùn và nước. Kênh đỏ của ảnh là bùn, kênh xanh lá là lòng hồ; lấy mẫu mịn rồi cắt ngưỡng nên bờ cong tự nhiên.
// Vẽ theo lưới 3 điểm ảnh mỗi pixel thế giới, tô theo bậc màu như các hình khác.
uniform float flood = 0.0;
uniform vec2 area = vec2(1024.0, 704.0);
uniform float t = 0.0;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float bed(vec2 p) { return noise(p / 21.0) * 0.55 + noise(p / 7.0) * 0.28 + noise(p / 2.4) * 0.17; }
float sea(vec2 p) {
	vec2 w = vec2(noise(p / 40.0 + vec2(t * 0.12, 0.0)), noise(p / 34.0 - vec2(0.0, t * 0.10))) * 22.0;
	return noise(vec2(p.x / 30.0 + t * 0.30, p.y / 9.0) + w * 0.06) * 0.5 + noise(vec2(p.x / 12.0 - t * 0.42, p.y / 4.0) + w * 0.09) * 0.32 + noise(vec2(p.x / 5.0 + t * 0.6, p.y / 2.0)) * 0.18;
}
vec3 mudramp(float i) {
	if (i < 1.0) return vec3(0.055, 0.040, 0.034); if (i < 2.0) return vec3(0.105, 0.076, 0.055); if (i < 3.0) return vec3(0.165, 0.118, 0.082);
	if (i < 4.0) return vec3(0.235, 0.172, 0.116); if (i < 5.0) return vec3(0.325, 0.246, 0.166); return vec3(0.46, 0.36, 0.25);
}
vec3 searamp(float i) {
	if (i < 1.0) return vec3(0.016, 0.050, 0.046); if (i < 2.0) return vec3(0.028, 0.090, 0.078); if (i < 3.0) return vec3(0.048, 0.145, 0.112);
	if (i < 4.0) return vec3(0.084, 0.220, 0.150); if (i < 5.0) return vec3(0.160, 0.340, 0.205); return vec3(0.50, 0.72, 0.42);
}
void fragment() {
	vec2 p = floor(UV * area * 3.0) / 3.0;
	vec4 m = texture(TEXTURE, (p + 0.17) / area);
	float n = noise(p / 9.0) * 0.7 + noise(p / 3.0) * 0.3;
	float k = max(m.r, m.g) + (n - 0.5) * 0.40;
	if (k < 0.5) { discard; }
	vec2 q = floor(mod(p * 3.0, 4.0));
	float d = (mod(q.x * 2.0 + q.y * 3.0, 4.0) - 1.5) * 0.10;    // rải chấm
	float lake = step(m.r, m.g);
	float a = bed(p); float hx = a - bed(p + vec2(0.9, 0.0)); float hy = a - bed(p + vec2(0.0, 0.9));   // chiếu sáng từ trên trái
	float v = 2.6 + (a - 0.5) * 3.2 - (hx + hy) * 13.0;
	vec3 mud = mudramp(v + d);
	float pud = noise(p / 24.0 + vec2(3.0, 7.0)) * 0.8 + noise(p / 6.0) * 0.2;                  // vũng nước đọng phản sáng
	float puddle = step(0.63, pud + lake * 0.07);
	float s = sea(p);
	vec3 wet = searamp(1.2 + (s - 0.4) * 5.0 + d);
	if (puddle > 0.5) { mud = pud + lake * 0.07 < 0.645 ? mudramp(0.5) : mix(wet, mud, 0.18); }
	float rise = clamp(flood * 1.6 - (1.0 - k) * 0.9, 0.0, 1.0);
	vec3 deep = searamp(1.9 + (s - 0.46) * 9.0 + d);
	vec3 c = mix(mud * vec3(0.92, 1.0, 0.92), mix(mud * vec3(0.9, 1.05, 0.92), deep, step(0.5 + d, rise)), lake);
	float edge = k - 0.5;
	if (edge < 0.075) { c = lake * flood > 0.5 ? mix(vec3(0.42, 0.62, 0.42), deep, step(0.03, edge + 0.02 * sin(t * 2.0 + p.x * 0.3))) : mudramp(edge < 0.03 ? 0.0 : 1.0 + d); }
	COLOR = vec4(c * 1.55, 1.0);
}
