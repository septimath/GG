shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
uniform bool shelter = false;
uniform vec4 shelter_tint : source_color = vec4(.25,.53,.61,.32);
void fragment(){
	if(shelter){
		if(!FRONT_FACING) NORMAL=-NORMAL;
		ALBEDO=shelter_tint.rgb;
		ALPHA=shelter_tint.a;
		ROUGHNESS=.11;
		METALLIC=.34;
	}else{
		vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
		float fresnel = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
		float horizon = smoothstep(-.06,.26,ray.y);
		float sky = smoothstep(.08,.81,ray.y);
		vec3 cold=mix(vec3(.074,.104,.121),vec3(.79,.87,.93),horizon);
		cold=mix(cold,vec3(.39,.6,.8),sky);
		ALBEDO=mix(vec3(.084,.159,.219),cold,.13+.40*fresnel);
		ROUGHNESS=.115;
		METALLIC=.22;
		SPECULAR=.54;
		ALPHA=FRONT_FACING?.56+.34*fresnel:.084;
	}
}
