shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// Da và áo zombie: máu tươi và nước làm bóng từng mảng, da mỏng hơi xuyên sáng.
uniform sampler2D c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D m : filter_linear_mipmap_anisotropic;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wet = 0.5;
uniform float bright = 1.0;
uniform vec3 glow : source_color = vec3(0.95, 0.75, 0.30);
uniform float glow_k = 1.6;
instance uniform vec4 state = vec4(0.0);   // cháy, điện giật, nổi điên, nhầy
instance uniform float seed = 0.0;
instance uniform float gore = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; VERTEX += NORMAL * state.w * 0.02 * (1.0 + 0.6 * sin(VERTEX.y * 19.0 + TIME * 2.0 + seed * 7.0)); }
void fragment() {
	vec4 t = texture(c, UV);
	ALBEDO = t.rgb * tint * bright;
	vec3 o = texture(m, UV).rgb;
	ROUGHNESS = max(0.45, o.g); SPECULAR = 0.35; AO = o.r;
	NORMAL_MAP = texture(n, UV).rgb;
	ALPHA = smoothstep(0.12, 0.55, t.a);
}
