shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
	float curl = sin(local.x * 17.0 + local.z * 9.0 + phase * 5.0)
		* cos(local.y * 21.0 - phase * 9.0);
	VERTEX *= 0.99 + 0.17 * curl + 0.07 * sin(local.z * 36.0 + phase * 18.0);
}
void fragment() {
	float facing = max(0.0, dot(normalize(NORMAL), normalize(VIEW)));
	float tongues = sin(local.y * 20.0 + local.x * 10.0 + phase * 7.0)
		* sin(local.z * 16.0 - phase * 8.0);
	float edge = pow(facing, 0.85) * (0.72 + 0.28 * tongues);
	float heat = smoothstep(0.23, 0.89, edge) * (1.0 - phase * 0.48);
	vec3 red = vec3(1.0, 0.17, 0.015);
	vec3 gold = vec3(1.0, 0.62, 0.062);
	vec3 white_hot = vec3(1.0, 0.91, 0.62);
	ALBEDO = mix(mix(red, gold, heat), white_hot, smoothstep(0.62, 1.0, heat));
	ALPHA = edge * intensity;
}
