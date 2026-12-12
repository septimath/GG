shader_type spatial;
render_mode cull_disabled;
uniform vec4 surface_color : source_color;
uniform float presence : hint_range(0.0, 1.0) = 1.0;
uniform float spark : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Screen-stable ordered dissolve; no transparent debris sorting or ghost
	// silhouette. Fully opaque pieces use normal daylight and depth.
	float pattern = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (pattern > presence) { discard; }
	ALBEDO = surface_color.rgb * (0.86 + UV.y * 0.14);
	ROUGHNESS = 0.68;
	METALLIC = 0.13;
	EMISSION = vec3(1.0, 0.24, 0.025) * spark;
}
