shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Khói, bụi: nhiều tấm trong một lượt vẽ. INSTANCE_CUSTOM: xoay, độ sáng tự có.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D depth_t : hint_depth_texture, filter_linear;
varying float own;
void vertex() {
	own = INSTANCE_CUSTOM.y;
	float s = length(MODEL_MATRIX[0].xyz), a = INSTANCE_CUSTOM.x;
	vec3 x = INV_VIEW_MATRIX[0].xyz, y = INV_VIEW_MATRIX[1].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4((x * cos(a) + y * sin(a)) * s, 0.0), vec4((y * cos(a) - x * sin(a)) * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec4 t = texture(tex, UV);
	float z = texture(depth_t, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) * 2.5, 0.0, 1.0);
	ALBEDO = COLOR.rgb * (1.0 + own) * mix(vec3(1.0), t.rgb, 0.6);
	ALPHA = t.a * COLOR.a * soft * smoothstep(0.1, 0.5, -VERTEX.z);
}
