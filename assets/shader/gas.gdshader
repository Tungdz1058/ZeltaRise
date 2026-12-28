shader_type canvas_item;
render_mode unshaded;
// Khí độc và khói dày. gas: tâm, bán kính, độ đậm. clear: vòng không khí sạch.
uniform vec4 gas[14];
uniform int gas_n = 0;
uniform vec4 clear[12];
uniform int clear_n = 0;
uniform float base = 0.0;
uniform vec3 thin : source_color = vec3(0.42, 0.72, 0.18);
uniform vec3 thick : source_color = vec3(0.16, 0.34, 0.12);
uniform vec2 area = vec2(1024.0, 704.0);
uniform float t = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.55); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(UV * area * 1.5) / 1.5;
	vec2 w = vec2(noise(p / 48.0 + t * 0.10), noise(p / 41.0 - t * 0.08)) * 30.0;                      // cuộn xoáy
	float n = noise((p + w) / 30.0 + vec2(t * 0.35, t * 0.12)) * 0.5 + noise((p - w) / 13.0 - vec2(t * 0.5, t * 0.3)) * 0.3 + noise((p + w * 0.5) / 5.0 + vec2(t * 0.7, 0.0)) * 0.2;
	float a = base * (0.86 + 0.14 * n);
	for (int i = 0; i < gas_n; i++) {
		float d = distance(p * vec2(1.0, 1.12), gas[i].xy * vec2(1.0, 1.12)) / max(gas[i].z, 1.0);
		a = max(a, gas[i].w * smoothstep(1.0, 0.62, d + (n - 0.5) * 0.34) * (0.55 + 0.45 * n));
	}
	for (int i = 0; i < clear_n; i++) {
		float d = distance(p, clear[i].xy) / max(clear[i].z, 1.0);
		a *= mix(1.0, smoothstep(0.86, 1.08, d + (n - 0.5) * 0.16), clear[i].w);
	}
	vec2 q = floor(mod(p * 1.5, 4.0));
	float d = (mod(q.x * 2.0 + q.y * 3.0, 4.0) - 1.5) * 0.045;
	a = clamp(floor((a + d) * 12.0 + 0.5) / 12.0, 0.0, 1.0);
	float lit = noise((p + w) / 30.0 + vec2(t * 0.35 - 0.10, t * 0.12 - 0.14)) * 0.5 + noise((p - w) / 13.0 - vec2(t * 0.5 + 0.16, t * 0.3 + 0.2)) * 0.3;   // mặt khói hướng sáng
	vec3 c = mix(thin * 1.12, thick * 0.8, clamp(floor((n * 0.75 + a * 0.35 + (lit - n * 0.8) * 1.6 + d) * 8.0) / 8.0, 0.0, 1.0));
	COLOR = vec4(c, a);
}
