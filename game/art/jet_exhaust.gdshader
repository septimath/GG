shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float boost : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Each vertex carries a ribbon-local bit of geometry, with the first
	// row exactly at the nozzle so the animated plume never drifts away.
	float expansion = 0.45 + boost * 0.55;
	float z_start = 6.26;
	VERTEX.z = z_start + (VERTEX.z - z_start) * expansion;
}
void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float t = UV.y;
	float taper = 1.0 - pow(t, 1.45);
	float radial = 1.0 - smoothstep(0.08, max(0.11, 0.99 * taper), abs(u));
	float pulses = 0.64 + 0.36 * pow(0.5 + 0.5 * cos(t * 57.0 - TIME * 15.0 + abs(u) * 6.0), 4.0);
	float turbulence = 0.92 + 0.08 * sin(TIME * 36.0 + t * 62.0);
	vec3 outer = mix(vec3(0.38, 0.20, 0.98), vec3(1.0, 0.18, 0.018), smoothstep(0.29, 0.75, t));
	vec3 inner = mix(vec3(0.72, 0.86, 1.0), vec3(1.0, 0.56, 0.15), smoothstep(0.30, 0.87, t));
	ALBEDO = mix(outer, inner, radial);
	ALPHA = radial * pulses * turbulence * boost * (1.0 - smoothstep(0.58, 1.0, t)) * 0.80;
}
