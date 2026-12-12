shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color;
uniform vec4 warm : source_color;
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}
void fragment() {
	float facing = max(0.0, dot(normalize(NORMAL), normalize(VIEW)));
	float breakup = 0.81 + 0.19 * sin(local.x * 16.0 + local.y * 13.0) * sin(local.z * 12.0 + local.y * 9.0);
	float core = smoothstep(0.12, 0.90, facing);
	ALBEDO = mix(tint.rgb, warm.rgb, glow * (0.52 + 0.48 * core));
	ALPHA = core * breakup * opacity;
}
