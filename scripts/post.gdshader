shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform sampler2D soft : hint_screen_texture, filter_linear;
uniform float px = 1.0;       // 1: hình vỡ hạt nhẹ, 2: rõ kiểu PS1, 0: nét
uniform float gamma = 1.0;
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float time;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + time * 3.1) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV; vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float h = px > 1.5 ? 300.0 : 540.0;
	vec2 g = vec2(floor(h * res.x / res.y), h);
	if (px > 0.5) uv = (floor(uv * g) + 0.5) / g;
	vec2 c = uv - 0.5; float r = dot(c, c);
	vec2 ab = c * r * (0.010 + hurt * 0.03);
	vec3 col = px > 0.5 ? vec3(texture(scr, uv + ab).r, texture(scr, uv).g, texture(scr, uv - ab).b) : vec3(texture(soft, uv + ab).r, texture(soft, uv).g, texture(soft, uv - ab).b);
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, 0.86 - low * 0.5);
	col = pow(max(col, 0.0), vec3(1.0 / gamma));
	float n = rnd(floor(uv * g)) - 0.5;
	col += n * (0.028 + 0.03 * (1.0 - l));
	if (px > 1.5) col = floor(col * 31.0 + 0.5 + n * 0.8) / 31.0;
	col *= 1.0 - smoothstep(0.16, 0.62, r) * 0.75;
	col = mix(col, vec3(0.35, 0.0, 0.0) + col * 0.4, clamp(smoothstep(0.08, 0.5, r) * (hurt + low * (0.55 + 0.25 * sin(time * 6.0))), 0.0, 0.9));
	COLOR = vec4(col, 1.0);
}
