shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
// Vùng báo đòn trên sàn. kind 0: hình tròn, 1: dải chữ nhật, 2: hình quạt, 3: sóng lan, 4: viền đứng.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.2, 1.0);
instance uniform float kind = 0.0;
instance uniform float fill = 0.0;
instance uniform float arc = 3.2;       // nửa góc quạt
instance uniform vec2 size = vec2(1.0);
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q); float a = 0.0;
	vec2 m = q * size;
	float n = texture(noise, m * 0.16 + TIME * 0.02).r;
	float px = 0.05 / max(size.x, 0.1);
	if (kind < 0.5) {
		a = r > 1.0 ? 0.0 : 0.14 + 0.20 * step(r, fill) + smoothstep(1.0 - px * 2.2, 1.0 - px, r) * 0.9 + 0.12 * step(0.86, fract((q.x + q.y) * size.x * 0.9));
	} else if (kind < 1.5) {
		vec2 e = (1.0 - abs(q)) * size;
		a = 0.13 + 0.22 * step(UV.x, fill) + (1.0 - smoothstep(0.05, 0.09, min(e.x, e.y))) * 0.85 + 0.12 * step(0.8, fract(m.x * 0.8 - abs(m.y) * 0.8 - TIME * 1.5));
	} else if (kind < 2.5) {
		float g = abs(atan(q.y, q.x));
		a = (r > 1.0 || g > arc) ? 0.0 : 0.13 + 0.22 * step(r, fill) + smoothstep(1.0 - px * 2.2, 1.0 - px, r) * 0.8 + (1.0 - smoothstep(0.03, 0.06, (arc - g) * r * size.x)) * 0.7;
	} else if (kind < 3.5) {
		a = smoothstep(fill - px * 7.0, fill, r) * step(r, fill + px * 0.6) * 1.3;
	} else {
		a = pow(1.0 - UV.y, 2.0) * 0.55;
		a = pow(UV.y, 2.0) * 0.55;
	}
	ALBEDO = tint.rgb * (0.75 + 0.5 * n);
	ALPHA = clamp(a * tint.a, 0.0, 1.0);
}
