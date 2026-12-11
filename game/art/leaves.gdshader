shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D canopy : repeat_disable, filter_linear_mipmap;
uniform float snow;
void fragment(){
	vec3 color=COLOR.rgb;
	if (UV2.x>6.5){
		vec3 pattern=texture(canopy,UV).rgb;
		if(pattern.g<.42) discard;
		color*=.38+.97*pattern.r;
		color=mix(color,vec3(.87,.9,.91),snow*smoothstep(.34,.72,pattern.r));
		if(!FRONT_FACING) NORMAL=-NORMAL;
		NORMAL=normalize(NORMAL*.24+VIEW_MATRIX[1].xyz*.76);
	}else if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=color;
	ROUGHNESS=1.;
}
