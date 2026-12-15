shader_type canvas_item;
render_mode unshaded;

// No viewport copy: native alpha reveals the real pixels below the panel.
// The curved contour, rim and Fresnel-like gradient are entirely local.
uniform vec2 extent=vec2(200.,42.);
uniform float radius=20.;
uniform vec4 tint : source_color=vec4(1.,1.,1.,.76);
uniform float hover=0.;
uniform float night=0.;
uniform bool semicircle=false;
uniform bool flat_panel=false;

void fragment() {
	vec2 half_box=extent*.5;
	float r=min(radius,min(half_box.x,half_box.y));
	vec2 p=(UV-.5)*extent;
	vec2 q=abs(p)-half_box+r;
	vec2 corner=max(q,vec2(0.));
	float span=length(corner);
	float d=span+min(max(q.x,q.y),0.)-r;
	vec2 normal=span>.01 ? sign(p)*corner/span : vec2(0.,-1.);
	if (semicircle) {
		vec2 v=p-vec2(0.,half_box.y-1.);
		float arc=length(v)-half_box.x+1.;
		d=max(arc,v.y);
		normal=arc>v.y ? normalize(v+vec2(.0001,0.)) : vec2(0.,1.);
	}
	if (flat_panel) {
		// One translucent fill and a single-pixel outline. No framebuffer read.
		float rim=smoothstep(-1.65,-.58,d);
		vec3 neutral=mix(vec3(.966,.973,.975),vec3(.077,.088,.102),night);
		float alpha=min(tint.a+night*.065,.95);
		vec3 outline=mix(vec3(.995),vec3(.63,.67,.70),night);
		COLOR=vec4(mix(neutral,outline,rim*mix(.92,.31,night)),(alpha+rim*.13)*(1.-smoothstep(-.94,.04,d)));
	} else {
		float upper=clamp(.50-dot(normal,vec2(.23,.42)),.08,.99);
		float bevel=1.-smoothstep(0.,6.,max(0.,-d));
		float rim=1.-smoothstep(.25,1.45,abs(d+.95));
		float sheen=(1.-smoothstep(.0,.88,UV.y))*.07;
		float body=mix(clamp(tint.a+.18+sheen+hover*.085,0.,.92),clamp(tint.a+.14+hover*.07,.72,.88),night);
		vec3 base=mix(vec3(.995),vec3(.035),night);
		float light=(.12+.55*upper)*rim+(.045+.10*upper)*bevel;
		vec3 col=mix(base,vec3(1.),light*mix(1.,.52,night));
		float alpha=clamp(body+rim*.19,0.,1.);
		COLOR=vec4(col,alpha*(1.-smoothstep(-.75,.45,d)));
	}
}
