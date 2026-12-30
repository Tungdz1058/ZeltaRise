shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Khí độc và khói dày: đi dọc tia nhìn, cộng dồn độ đậm lấy từ bản đồ khí (vẽ sẵn ở khung phụ nhìn từ trên xuống).
uniform sampler2D map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_t : hint_depth_texture, filter_nearest;
uniform vec2 area = vec2(112.0, 44.0);
uniform float tall = 2.6;
uniform float power = 0.55;
uniform float light = 0.5;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	float z = texture(depth_t, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(z, 0.00001), 1.0);
	vec3 p = v.xyz / v.w;
	float far = min(length(p), 26.0);
	vec3 d = (INV_VIEW_MATRIX * vec4(normalize(p), 0.0)).xyz;
	vec3 o = INV_VIEW_MATRIX[3].xyz;
	const int N = 12;
	float st = far / float(N);
	float j = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233)) + TIME) * 43758.5);
	float sum = 0.0; vec3 col = vec3(0.0); float w = 0.0001;
	for (int i = 0; i < N; i++) {
		vec3 q = o + d * (float(i) + j) * st;
		vec2 uv = q.xz / area;
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) continue;
		vec4 g = textureLod(map, uv, 0.0);
		float n = textureLod(noise, q.xz * 0.055 + vec2(TIME * 0.018, q.y * 0.09 - TIME * 0.03), 0.0).r * 0.65 + textureLod(noise, q.zx * 0.16 + vec2(-TIME * 0.035, q.y * 0.21), 0.0).g * 0.45;
		float h = smoothstep(tall + 0.9, tall * 0.35, q.y);
		float a = g.a * h * smoothstep(0.16, 0.72, n + g.a * 0.18) * st * power;
		sum += a; col += g.rgb * a; w += a;
	}
	float a = 1.0 - exp(-sum);
	ALBEDO = col / w * light;
	ALPHA = clamp(a, 0.0, 0.985);
}
