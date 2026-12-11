shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D canopy : repeat_disable, filter_linear_mipmap;
uniform float snow;
varying float variation;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	variation=fract(sin(dot(root.xz,vec2(.343,.723)))*313.2);
	if(UV2.x>6.5){
		float wind=sin(TIME*1.62+root.x*.23+root.z*.16);
		VERTEX.xz+=vec2(.008,.004)*VERTEX.y*VERTEX.y*wind;
	}
}
void fragment(){
	vec3 color=COLOR.rgb;
	if (UV2.x>6.5){
		vec3 pattern=texture(canopy,UV).rgb;
		if(pattern.g<.42) discard;
		color*=.35+1.09*pattern.r;
		color*=mix(vec3(.76,.93,.86),vec3(1.16,1.03,.84),variation);
		color=mix(color,vec3(.87,.9,.91),snow*smoothstep(.34,.72,pattern.r));
		if(!FRONT_FACING) NORMAL=-NORMAL;
		NORMAL=normalize(NORMAL*.24+VIEW_MATRIX[1].xyz*.76);
	}else{
		if(!FRONT_FACING) NORMAL=-NORMAL;
		vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float bark=texture(canopy,fract(wp.xy*vec2(.8,.23)+wp.z*.32)).r;
		color*=.75+bark*.39;
	}
	ALBEDO=color;
	ROUGHNESS=1.;
}
