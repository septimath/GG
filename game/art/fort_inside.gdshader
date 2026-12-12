shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 p;
varying vec3 n;
varying vec3 ray;
uniform float daylight=1.;
void vertex() {
	p=VERTEX;
	n=NORMAL;
	ray=VERTEX-(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
float noise_at(vec2 v){return fract(sin(dot(mod(v,137.),vec2(17.3,43.1)))*4173.29);}
float line(float x,float period,float width) {
	float d=abs(mod(x+period*.5,period)-period*.5);
	float a=max(fwidth(x)*.65,.001);
	return (1.-smoothstep(width-a,width+a,d))*clamp(width/a,0.,1.);
}
void fragment(){
	vec3 c=COLOR.rgb;
	float k=UV2.x;
	vec3 v=normalize(ray);
	float h=mod(p.y+.02,6.);
	float light=clamp(.83+.19*n.y+.075*n.z+.04*n.x,.52,1.1);
	float sky=1.-smoothstep(1.,10.,abs(p.z+17.));
	float halo=.5+.5*cos(p.x*1.57)*cos(p.z*1.57);
	vec3 room=mix(vec3(1.06,.997,.935),vec3(.91,.965,1.09),sky*daylight);
	c*=room*light*(.934+.063*halo+.08*sky*daylight);
	if(k<1.5){
		vec2 q=p.xz;
		float seams=max(line(q.x,.9,.004),line(q.y,.9,.004));
		float fleck=noise_at(floor(q/.9));
		c*=1.-seams*.30-.045*fleck;
		c+=.012*cos(q.x*14.+sin(q.y*3.))+.008*noise_at(floor(q*170.));
		// Specular image of the strip lights and clerestory on honed stone.
		vec2 ref=q+5.2*v.xz/max(.10,abs(v.y));
		float glint=line(ref.x,4.,.084)*(.6+.4*cos(ref.y*2.))+.48*line(ref.y,6.,.09);
		float skylight=(1.-smoothstep(2.,5.,abs(ref.y+17.)))*daylight;
		c+=vec3(.97,.94,.87)*(.04+.07*pow(1.-abs(v.y),3.))*(glint+skylight);
		c*=.79+.21*smoothstep(0.,1.6,min(abs(q.y+11.),abs(q.y+23.)));
	}else if(k<2.5){
		c*=.94+.06*sin(p.y*55.+sin(p.x*3.+p.z*7.));
	}else if(k<3.5){
		c*=.79+.21*smoothstep(0.,.38,h);
		c+=vec3(.08)*pow(1.-abs(dot(v,n)),4.);
	}else if(k>4.5){
		c=COLOR.rgb*1.32;
		if(k>5.5) c*=.23+.77*daylight;
	}else{
		c*=.78+.22*smoothstep(.02,.56,h);
	}
	ALBEDO=max(c,vec3(0.));
}
