shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D canopy : repeat_disable, filter_linear_mipmap;
uniform float snow;
uniform float season;
uniform float night;
varying float variation;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	variation=fract(sin(dot(root.xz,vec2(.343,.723)))*313.2);
	if(UV2.x>6.5 && UV2.x<7.5){
		// Stable per tree across distance levels. Only collapse leaf cards.
		float winter_group=fract(dot(floor(root.xz*10.+.5),vec2(.75487766,.56984029)));
		if(season>=3. && winter_group<.5) VERTEX=vec3(0.);
		float wind=sin(TIME*1.62+root.x*.23+root.z*.16);
		VERTEX.xz+=vec2(.008,.004)*VERTEX.y*VERTEX.y*wind;
	}
}
void fragment(){
	vec3 color=COLOR.rgb;
	if(UV2.x>7.5){
		vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 cluster=texture(canopy,.15+.7*fract(wp.xy*vec2(.94,1.24)+wp.z*vec2(.61,.23))).rgb;
		color*=.67+cluster.r*.68;
		if(season>1.5 && season<2.5) color*=vec3(1.44,.86,.56);
		if(season>2.5) color*=vec3(.74,.61,.56);
		if(!FRONT_FACING) NORMAL=-NORMAL;
		color=mix(color,vec3(.84,.89,.94),snow*smoothstep(.2,.83,dot(NORMAL,VIEW_MATRIX[1].xyz)+cluster.r*.31));
	}else if (UV2.x>6.5){
		vec3 pattern=texture(canopy,UV).rgb;
		if(pattern.g<.42) discard;
		float relief=1.-min(1.,dot(UV-.5,UV-.5)*3.75);
		color*=(.36+1.02*pattern.r)*(.85+.23*relief);
		color*=mix(vec3(.69,.81,.82),vec3(1.15,1.09,.93),smoothstep(.1,.9,1.-UV.y));
		color*=mix(vec3(.76,.93,.86),vec3(1.16,1.03,.84),variation);
		if(season<.5) color*=vec3(1.05,1.16,.94);
		if(season>1.5 && season<2.5){
			color=mix(color, mix(vec3(.54,.18,.035),vec3(.74,.49,.08),variation),.66+pattern.r*.11);
		}
		color=mix(color,vec3(.87,.9,.91),snow*smoothstep(.34,.72,pattern.r));
		if(!FRONT_FACING) NORMAL=-NORMAL;
		vec3 rounded=NORMAL*.18+VIEW_MATRIX[1].xyz*.72;
		rounded.xy+=vec2(UV.x-.5,.5-UV.y)*.41;
		NORMAL=normalize(rounded);
		EMISSION=color*(1.-night)*(.054+.044*pattern.r);
	}else{
		if(!FRONT_FACING) NORMAL=-NORMAL;
		vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float bark=texture(canopy,fract(wp.xy*vec2(.8,.23)+wp.z*.32)).r;
		float ridge=sin((wp.x+wp.z)*97.+bark*5.+sin(wp.y*4.1));
		color*=(.64+bark*.59)*(.955+.073*ridge);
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
