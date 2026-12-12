shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// The CPU already bounds the grass to the camera's little ring. Height is
// terrain-relative, independent of camera matrices in the Web renderer.
void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	float tip=max(0.,VERTEX.y);
	VERTEX.xz+=vec2(.79,.35)*sin(TIME*1.62+dot(root.xz,vec2(.49,.29)))*tip*tip;
	COLOR.rgb*=.94+.13*fract(dot(root.xz,vec2(.72,.37)));
}

void fragment() {
	NORMAL=VIEW_MATRIX[1].xyz;
	ALBEDO=COLOR.rgb;
	ROUGHNESS=1.;
}
