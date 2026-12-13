shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 local_p;
void vertex() { local_p=VERTEX; }
float division(float p, float w, float a) {
	return 1.-smoothstep(w,w+a,abs(p));
}
void fragment() {
	float mode=UV2.x;
	vec3 color=COLOR.rgb;
	ROUGHNESS=.51;
	METALLIC=.10;
	if (mode<.5 || mode>4.5) {
		float span=abs(local_p.x);
		vec2 p=vec2(local_p.z,span+local_p.y*.66);
		vec2 g=p*vec2(.73,.91);
		vec2 aa=max(fwidth(g),vec2(.001));
		vec2 d=abs(fract(g+.5)-.5);
		float panel=division(d.x,.006,aa.x)*.055;
		panel+=division(d.y,.007,aa.y)*.025;
		panel*=1.-smoothstep(.04,.23,max(aa.x,aa.y));
		if(mode>4.5) {
			// The diagonal airshow scheme crosses wing tessellation cleanly.
			float stripe=local_p.z-span*.52;
			float soft=max(fwidth(stripe),.004);
			float red=smoothstep(-1.035-soft,-1.035+soft,stripe)*(1.-smoothstep(-.78-soft,-.78+soft,stripe));
			float white=smoothstep(-.78-soft,-.78+soft,stripe)*(1.-smoothstep(-.60-soft,-.60+soft,stripe));
			color=mix(vec3(.052,.107,.18),vec3(.083,.155,.235),smoothstep(-.88,1.1,stripe));
			color=mix(color,vec3(.53,.024,.037),red);
			color=mix(color,vec3(.78,.745,.65),white);
			float a=max(fwidth(p.x),fwidth(p.y));
			float laundry=division(p.x-1.72,.008,a)*smoothstep(1.39,1.59,span)*(1.-smoothstep(4.76,4.98,span));
			panel+=laundry*.074;
			vec2 q=vec2((p.y-3.34)*1.5,(p.x-.71)*2.0);
			float d1=min(length(q-vec2(-.39,.33)),length(q-vec2(.39,.33)));
			float corners=1.-smoothstep(.017,.017+a,d1);
			float hatch=max(division(abs(q.x)-.39,.009,a)*(1.-smoothstep(.27,.34,abs(q.y))),
				division(abs(q.y)-.33,.009,a)*(1.-smoothstep(.34,.40,abs(q.x))));
			panel+=clamp(hatch+corners*.65,0.,1.)*.28;
		}
		color*=.96-panel;
	} else if(mode<1.5) {
		if(local_p.y>.77 && mod(floor(FRAGCOORD.x)+floor(FRAGCOORD.y),2.)<.5) discard;
		vec3 r=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
		float sky=smoothstep(-.18,.82,r.y);
		float fresnel=pow(1.-max(dot(NORMAL,VIEW),.0),3.);
		color=mix(vec3(.026,.053,.072),vec3(.24,.42,.52),sky*.71+fresnel*.16);
		float glint=pow(max(r.y,0.),7.);
		color+=vec3(.15,.12,.076)*glint;
		color*=.90+.10*smoothstep(-4.85,-3.70,local_p.z);
		ROUGHNESS=.12;
		METALLIC=.39;
	} else if(mode<2.5) {
		ROUGHNESS=.36;
		METALLIC=.60;
		color*=.90+.10*sin(local_p.z*15.);
	} else if(mode>3.5) {
		EMISSION=color*.62;
		ROUGHNESS=.24;
	}
	ALBEDO=color;
}
