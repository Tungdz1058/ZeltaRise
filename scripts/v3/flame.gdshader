shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// Ngọn lửa tính bằng nhiễu, dựng trên tấm luôn quay mặt về người nhìn.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying float seed; varying float pw;
void vertex() {
	seed = INSTANCE_CUSTOM.x * 17.0; pw = INSTANCE_CUSTOM.y;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 c = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(c * s.x, 0.0), vec4(0.0, s.y, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 u = UV; float y = 1.0 - u.y;
	float t = TIME * 1.15 + seed;
	float a = texture(noise, vec2(u.x * 0.45 + seed * 0.31, u.y * 0.38 + t * 0.55)).r;
	float b = texture(noise, vec2(u.x * 0.9 - seed * 0.2, u.y * 0.8 + t * 0.95)).g;
	float x = (u.x - 0.5 + (a - 0.5) * 0.42 * y) * 2.0;
	float body = 1.0 - abs(x) / max(0.02, (1.0 - y * 0.85) * 0.86);
	float f = body * 1.15 + (a * 0.9 + b * 0.55 - 0.85) * (0.45 + y * 1.6) - y * 0.55;
	f -= 0.10;
	f *= smoothstep(0.0, 0.10, y + 0.03) * smoothstep(1.0, 0.62, abs(u.x - 0.5) * 2.0) * smoothstep(1.0, 0.72, y);
	f = clamp(f, 0.0, 1.0);
	vec3 col = mix(vec3(0.75, 0.07, 0.0), vec3(1.0, 0.36, 0.05), smoothstep(0.08, 0.35, f));
	col = mix(col, vec3(1.0, 0.82, 0.38), smoothstep(0.35, 0.85, f));
	ALBEDO = col * 1.0 * COLOR.rgb;
	ALPHA = smoothstep(0.02, 0.30, f) * pw;
}
