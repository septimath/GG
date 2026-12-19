shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
uniform bool shelter = false;
uniform vec4 shelter_tint : source_color = vec4(.25,.53,.61,.32);
void fragment(){
	if(shelter){
		if(!FRONT_FACING) NORMAL=-NORMAL;
		vec3 sky_ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float glare=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float treeline=.035*sin(29.*sky_ray.x)+.024*cos(53.*sky_ray.z);
		float horizon=smoothstep(.04,.19,sky_ray.y+treeline);
		vec3 reflected=mix(vec3(.062,.11,.095),vec3(.48,.61,.69),horizon);
		// A silk-screened dotted band makes the obstacle readable edge-on.
		vec2 print_uv=(UV-vec2(0.,1.23))*vec2(9.,10.);
		float aa=max(.012,length(fwidth(print_uv))*.5);
		float radius=length(vec2(fract(print_uv.x)-.5,print_uv.y));
		float mark=(1.-smoothstep(.19-aa,.23+aa,radius))*(1.-smoothstep(.22,.76,aa));
		ALBEDO=mix(mix(shelter_tint.rgb,reflected,.32+.52*glare),vec3(.92),mark);
		ALPHA=mix(.73*shelter_tint.a+.42*glare,.86,mark);
		ROUGHNESS=.15+.28*mark;
		METALLIC=.15;
	}else{
		vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
		float fresnel = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
		float horizon = smoothstep(-.06,.26,ray.y);
		float sky = smoothstep(.08,.81,ray.y);
		vec3 cold=mix(vec3(.074,.104,.121),vec3(.79,.87,.93),horizon);
		cold=mix(cold,vec3(.39,.6,.8),sky);
		float pattern=sin(23.*ray.x+sin(ray.z*31.)*.7);
		float skyline=smoothstep(.019,.028,ray.y+.033*pattern);
		cold*=.71+.29*skyline;
		ALBEDO=mix(vec3(.057,.109,.161),cold,.145+.424*fresnel);
		ROUGHNESS=.115;
		METALLIC=.22;
		SPECULAR=.54;
		ALPHA=FRONT_FACING?.51+.38*fresnel:.078;
	}
}
