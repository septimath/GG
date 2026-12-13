shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The four windscreen quads alone need the raster cutout. Keep discard
// out of the opaque city shader so hidden fragments can be depth-rejected.
uniform float snow;

void fragment(){
	if (mod(floor(FRAGCOORD.x)+floor(FRAGCOORD.y),2.)<.5) discard;
	if (!FRONT_FACING) NORMAL=-NORMAL;
	float cover=snow*max(0.,dot(NORMAL,VIEW_MATRIX[1].xyz));
	vec3 glazing=mix(COLOR.rgb,vec3(.5,.73,.88),.3);
	ALBEDO=mix(glazing,vec3(.86,.91,.98),clamp(cover,0.,1.));
	ROUGHNESS=.13;
}
