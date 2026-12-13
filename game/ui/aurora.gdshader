shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Layout in canvas pixels: xy = centre, zw = half extent. Only on the start screen.
uniform vec4 pane_a;
uniform vec4 pane_b;
uniform vec4 badge;
uniform vec2 clip_y;

// Compact cubic falloffs avoid per-pixel Gaussian exponentials.
float falloff(float t) {
	float u=max(0.,1.-t);
	return u*u*u;
}

float bloom(vec2 p, vec2 c, vec2 r) {
	vec2 u=(p-c)/r;
	return falloff(.30*dot(u,u));
}

vec3 mesh(vec2 p) {
	vec3 c=vec3(.833,.97,1.);
	c=mix(c,vec3(.38,.86,1.),bloom(p,vec2(.035,.24),vec2(.52,.63)));
	c=mix(c,vec3(.91,1.,.96),bloom(p,vec2(.63,.03),vec2(.42,.43)));
	c=mix(c,vec3(.25,.68,1.),bloom(p,vec2(.28,.98),vec2(.56,.48)));
	c=mix(c,vec3(.60,.965,.545),bloom(p,vec2(.936,.695),vec2(.42,.46)));
	c=mix(c,vec3(.80,1.,.878),bloom(p,vec2(.66,.95),vec2(.26,.3)));
	return mix(c,vec3(1.),.58*bloom(p,vec2(.492,.418),vec2(.32,.39)));
}

vec3 rim(vec3 col,float d,vec3 shade,float strength) {
	float inside=smoothstep(-.004,.004,d);
	float inner=falloff(abs(d)*2.85);
	float glint=falloff(abs(d)*102.);
	float scatter=falloff(abs(d-.045)*13.);
	col=mix(col,shade,strength*inner*(1.-inside)*.65);
	col=mix(col,vec3(1.),strength*inner*(.33*inside+.58*scatter));
	return col+strength*glint*vec3(.30,.32,.36);
}

bool near_pane(vec2 point,vec4 pane) {
	return pane.z>0. && all(lessThan(abs(point-pane.xy),pane.zw+18.));
}

// Bend the actual moving waves under the bevel before shading them. This needs
// neither a screen read nor a second background pass. The shadow is exterior only.
vec3 lens(vec2 point,vec4 pane,float radius) {
	vec2 p=point-pane.xy;
	float r=min(radius,min(pane.z,pane.w));
	vec2 q=abs(p)-pane.zw+r;
	vec2 arm=max(q,vec2(0.));
	float span=length(arm);
	float d=span+min(max(q.x,q.y),0.)-r;
	vec2 normal=sign(p)*arm/max(span,.001);
	float bend=(1.-smoothstep(-1.,0.,d)) * smoothstep(-r*.79,0.,d);
	float shadow=smoothstep(-.05,.95,d) * falloff(max(d,0.)/18.);
	return vec3(-normal*bend*min(15.,r*.58),shadow*(.071+.036*normal.y));
}

void fragment() {
	vec2 px=UV/SCREEN_PIXEL_SIZE;
	vec3 optics=vec3(0.);
	if (px.y>=clip_y.x && px.y<=clip_y.y) {
		// Pick the closer card, including when a narrow layout stacks them.
		bool home=pane_b.z>0.;
		bool second=home && dot(px-(pane_a.xy+pane_b.xy)*.5,pane_b.xy-pane_a.xy)>0.;
		vec4 panel=second ? pane_b : pane_a;
		if (near_pane(px,panel)) optics=lens(px,panel,home ? 30. : 34.);
		else if (near_pane(px,badge)) {
			optics=lens(px,badge,20.);
			optics.z*=.58;
		}
	}
	vec2 p=UV+optics.xy*SCREEN_PIXEL_SIZE;
	float t=TIME*.145;
	p+=vec2(.033*sin(t+p.y*4.),.035*cos(t*.83+p.x*4.));
	vec3 col=mesh(p);
	float arch=p.y-(.04+1.04*smoothstep(-.28,.57,p.x)+.036*cos(12.*p.x+t));
	float bend=cos(p.x*10.+t);
	float wave=p.y-(.79-.51*sin(3.9*p.x-3.8+.13*sin(t))+.045*bend);
	float slope=p.y-(.06+.73*smoothstep(.57,1.24,p.x)+.057*bend);
	col=rim(col,arch,vec3(.08,.57,.91),.86);
	col=rim(col,arch+.116+.049*sin(p.x*8.+t),vec3(.24,.79,.91),.42);
	col=rim(col,wave,vec3(.20,.73,.53),.93);
	col=rim(col,slope,vec3(.18,.735,.79),.75);
	col=rim(col,slope+.083+.048*sin(9.*p.x),vec3(.62,1.,.76),.42);
	// Faint dither prevents visible gradient bands in 8-bit web canvases.
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	COLOR=vec4(mix(col,vec3(1.),.525)*(1.-optics.z)+(grain-.5)*.006,1.);
}
