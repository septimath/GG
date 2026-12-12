shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 local_p;
void vertex() { local_p=VERTEX; }
void fragment() {
	float mode=UV2.x;
	vec3 color=COLOR.rgb;
	ROUGHNESS=.67;
	METALLIC=.08;
	if (mode<.5) {
		vec2 p=vec2(local_p.z,local_p.x+local_p.y*.78);
		vec2 grid=p*vec2(1.04,1.34);
		vec2 fade=max(fwidth(grid),vec2(.001));
		vec2 d=abs(fract(grid+.5)-.5);
		float panel=(1.-smoothstep(.012,.018+fade.x,d.x))*.086;
		panel+=(1.-smoothstep(.012,.018+fade.y,d.y))*.042;
		panel*=1.-smoothstep(.06,.29,max(fade.x,fade.y));
		color*=.82-panel;
	} else if(mode<1.5) {
		vec3 r=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
		float sky=smoothstep(-.13,.81,r.y);
		float fresnel=pow(1.-max(dot(NORMAL,VIEW),.0),3.);
		color=mix(color*.25,vec3(.31,.47,.55),sky*.7+fresnel*.19);
		color+=vec3(.13,.08,.03)*pow(max(r.y,0.),4.);
		ROUGHNESS=.17;
		METALLIC=.52;
	} else if(mode<2.5) {
		ROUGHNESS=.35;
		METALLIC=.62;
		color*=.87+.13*sin(local_p.z*15.);
	} else if(mode>3.5) {
		EMISSION=color*.62;
		ROUGHNESS=.24;
	}
	ALBEDO=color;
}
