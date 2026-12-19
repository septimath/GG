shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float season=1.;

void vertex() {
	vec2 root=MODEL_MATRIX[3].xz;
	float meadow=sin(dot(root,vec2(.47,.28)))+sin(dot(root,vec2(-.37,.56)));
	float seed=fract(dot(root,vec2(.723,.371)));
	float tip=max(0.,VERTEX.y);
	VERTEX.xz+=vec2(.68,.29)*sin(TIME*1.62+dot(root,vec2(.49,.29)))*tip*tip;
	if(COLOR.a<.5){
		// Disappear as degenerate geometry without an alpha or discard pass.
		if(season>1.5 || meadow<.62 || seed>.42) VERTEX=vec3(0.,-.025,0.);
		else COLOR.rgb*=mix(vec3(.98,.79,.43),vec3(1.,1.,.98),step(.17,seed));
	}else{
		COLOR.rgb*=.91+.14*seed+.065*meadow;
		if(season<.5) COLOR.rgb*=vec3(.87,1.08,1.04);
		else if(season>1.5) COLOR.rgb*=vec3(1.28,.93,.79);
	}
}

void fragment() {
	NORMAL=VIEW_MATRIX[1].xyz;
	ALBEDO=COLOR.rgb;
	ROUGHNESS=1.;
}
