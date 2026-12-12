shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D canopy : repeat_disable, filter_linear_mipmap;
uniform float snow;
uniform float season;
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
		// UV2.y marks evergreen silhouettes, not an arbitrary global tint.
		if(season>=3. && UV2.y<1.5) discard;
		vec3 pattern=texture(canopy,UV).rgb;
		if(pattern.g<.42) discard;
		color*=.35+1.09*pattern.r;
		color*=mix(vec3(.76,.93,.86),vec3(1.16,1.03,.84),variation);
		if(season<.5) color*=vec3(1.05,1.16,.94);
		if(season>1.5 && season<2.5 && UV2.y<1.5){
			color=mix(color, mix(vec3(.54,.18,.035),vec3(.74,.49,.08),variation),.66+pattern.r*.11);
		}
		color=mix(color,vec3(.87,.9,.91),snow*smoothstep(.34,.72,pattern.r));
		if(!FRONT_FACING) NORMAL=-NORMAL;
		NORMAL=normalize(NORMAL*.24+VIEW_MATRIX[1].xyz*.76);
	}else{
		if(!FRONT_FACING) NORMAL=-NORMAL;
		vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float bark=texture(canopy,fract(wp.xy*vec2(.8,.23)+wp.z*.32)).r;
		color*=.75+bark*.39;
		if(COLOR.r>.44){
			// Pale birch bark, with narrow broken lenticels.
			float scar=sin(wp.y*77.+3.*sin(wp.y*20.)+wp.x*3.);
			color*=1.-.69*smoothstep(.86,.98,scar)*smoothstep(.22,.66,bark);
		}
		color=mix(color,vec3(.74,.79,.85),snow*.77*smoothstep(.24,.85,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y));
	}
	ALBEDO=color;
	ROUGHNESS=1.;
}
