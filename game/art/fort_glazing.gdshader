shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	if(UV2.x<.5){
		ALBEDO=vec3(.09,.06,.04);
		ALPHA=.36*(1.-smoothstep(.19,.5,length(UV-.5)));
	}else{
		float fresnel=pow(1.-abs(dot(VIEW,NORMAL)),3.);
		float glint=smoothstep(.955,1.,sin(13.*VIEW.x+5.*p.y));
		ALBEDO=mix(vec3(.53,.71,.75),vec3(1.),glint);
		ALPHA=.077+.21*fresnel+.095*glint;
	}
}
