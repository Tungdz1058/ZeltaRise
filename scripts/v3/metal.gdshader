shader_type spatial;
// Tôn sơn cũ: sơn màu, rỉ sét loang theo cạnh và vệt nước. COLOR.r: chỗ dễ rỉ.
uniform sampler2D p_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D p_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D p_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r_m : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.5);
uniform float rust = 0.5;
uniform sampler2D labels : source_color, filter_linear_mipmap_anisotropic;
instance uniform float seed = 0.0;
instance uniform float label = -1.0;    // tên hãng in trên hông container
varying vec3 op;
varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; }
void fragment() {
	vec2 u = UV + vec2(seed * 3.7, seed * 1.3);
	vec3 n0 = texture(noise, u * 0.11).rgb; vec3 n1 = texture(noise, u * 0.47).rgb;
	float streak = texture(noise, vec2(u.x * 0.55, u.y * 0.05)).b;
	float k = n0.r * 0.42 + n1.g * 0.30 + COLOR.r * 0.46 + (streak - 0.5) * 0.34;
	float r = smoothstep(0.86 - rust * 0.42, 0.93 - rust * 0.42, k);
	float halo = smoothstep(0.72 - rust * 0.42, 0.90 - rust * 0.42, k);
	vec2 up = u * 0.55; vec2 ur = u * 0.62;
	vec3 pc = texture(p_c, up).rgb; float l = dot(pc, vec3(0.3, 0.6, 0.1));
	vec3 paint = tint * clamp(l * 5.5, 0.45, 1.5) * (0.72 + 0.28 * n1.r);
	paint = mix(paint, paint * vec3(0.62, 0.45, 0.33), halo * 0.75);
	paint = mix(paint, vec3(0.12, 0.10, 0.085), smoothstep(0.62, 0.95, streak) * 0.45);
	vec2 lu = vec2((op.x - 0.62) / 2.7, 1.0 - (op.y - 0.775) / 1.35);
	if (on.z < 0.0) lu.x = 1.0 - lu.x;
	vec2 gx = dFdx(lu) * vec2(1.0, 0.25); vec2 gy = dFdy(lu) * vec2(1.0, 0.25);
	if (label > -0.5 && abs(on.z) > 0.4 && lu.x > 0.0 && lu.x < 1.0 && lu.y > 0.0 && lu.y < 1.0) {
		vec4 t = textureGrad(labels, vec2(lu.x, (label + lu.y) * 0.25), gx, gy);
		paint = mix(paint, t.rgb * (0.62 + 0.3 * n1.r), t.a * 0.9);
	}
	vec3 rc = texture(r_c, ur).rgb * mix(vec3(0.42, 0.34, 0.30), vec3(0.95), n1.b);
	vec3 pm = texture(p_m, up).rgb; vec3 rm = texture(r_m, ur).rgb;
	ALBEDO = mix(paint, rc, r);
	ROUGHNESS = mix(clamp(pm.g * 0.85 + n1.r * 0.14, 0.26, 0.9), 0.86, r);
	METALLIC = r * 0.15; SPECULAR = 0.5;
	NORMAL_MAP = mix(texture(p_n, up).rgb, texture(r_n, ur).rgb, r);
	NORMAL_MAP_DEPTH = 1.2; AO = mix(1.0, rm.r, r);
}
