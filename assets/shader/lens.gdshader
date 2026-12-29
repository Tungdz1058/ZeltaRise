shader_type canvas_item;
// Màng phủ màn hình: tối góc, nhiễu hạt, máu ở mép khi yếu, màu độc. Không đọc lại màn hình nên rất nhẹ.
uniform float blood = 0.0;
uniform float hit = 0.0;
uniform float beat = 0.0;
uniform float tox = 0.0;
uniform float dread = 0.0;   // Áp lực: mép màn hình tối dần theo nhịp tim
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 c = (UV - 0.5) * vec2(1.0, 1.0);
	float d = length(c * vec2(1.18, 1.30));
	vec2 px = floor(UV / SCREEN_PIXEL_SIZE / 2.0);
	float dark = smoothstep(0.42, 0.92, d) * 0.62;
	dark = max(dark, smoothstep(0.62 - dread * 0.30, 0.98 - dread * 0.22, d) * dread * (0.78 + 0.2 * beat));
	float grain = (hash(px + floor(TIME * 14.0) * 17.0) - 0.5) * 0.055;
	vec4 o = vec4(vec3(0.0), dark);
	o.a += max(0.0, -grain); 
	vec2 q = px / vec2(8.0, 8.0);
	float n = noise(q * 0.55) * 0.55 + noise(q * 1.7) * 0.3 + noise(q * 4.0 + vec2(0.0, -TIME * 0.15)) * 0.15;
	float drip = noise(vec2(px.x / 7.0, px.y / 90.0 - 3.0)) * 0.35 * smoothstep(0.65, 0.0, UV.y);
	float k = clamp(blood * (0.86 + 0.22 * beat) + hit * 0.45, 0.0, 1.2);
	float b = smoothstep(0.80 - k * 0.42, 0.98 - k * 0.30, d + (n - 0.5) * 0.42 + drip * k);
	b = floor(b * 6.0 + 0.5) / 6.0 * min(1.0, k * 1.6);
	o = mix(o, vec4(mix(vec3(0.30, 0.012, 0.03), vec3(0.10, 0.0, 0.015), b), max(o.a, 0.88)), b);
	float g = smoothstep(0.86 - tox * 0.40, 1.05 - tox * 0.25, d + (n - 0.5) * 0.36) * min(1.0, tox * 1.5);
	g = floor(g * 7.0 + 0.5) / 7.0;
	o = mix(o, vec4(0.16, 0.30, 0.05, max(o.a, 0.62)), g);
	COLOR = vec4(o.rgb + max(0.0, grain), clamp(o.a, 0.0, 0.96));
}
