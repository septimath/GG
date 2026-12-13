shader_type canvas_item;
render_mode unshaded;

// Soft colour fields with a few continuous, moving liquid boundaries.
float bloom(vec2 p, vec2 c, vec2 r) {
	vec2 u=(p-c)/r;
	return exp(-dot(u,u));
}

vec3 mesh(vec2 p) {
	vec3 c=vec3(.833,.97,1.);
	c=mix(c,vec3(.38,.86,1.),bloom(p,vec2(.035,.24),vec2(.52,.63)));
	c=mix(c,vec3(.91,1.,.96),bloom(p,vec2(.63,.03),vec2(.42,.43)));
	c=mix(c,vec3(.25,.68,1.),bloom(p,vec2(.28,.98),vec2(.56,.48)));
	c=mix(c,vec3(.60,.965,.545),bloom(p,vec2(.936,.695),vec2(.42,.46)));
	c=mix(c,vec3(.80,1.,.878),bloom(p,vec2(.66,.95),vec2(.26,.3)));
	c=mix(c,vec3(1.,1.,1.),.58*bloom(p,vec2(.492,.418),vec2(.32,.39)));
	return c;
}

// Shade the meniscus, inside light and the caustic outside each curved rim.
vec3 rim(vec3 col,float d,vec3 shade,float strength) {
	float inside=smoothstep(-.004,.004,d);
	float inner=exp(-abs(d)*9.);
	float glint=exp(-abs(d)*380.);
	float scatter=exp(-abs(d-.045)*43.);
	col=mix(col,shade,strength*inner*(1.-inside)*.65);
	col=mix(col,vec3(1.),strength*inner*(.33*inside+.58*scatter));
	col+=strength*glint*vec3(.30,.32,.36);
	return col;
}

void fragment() {
	vec2 p=UV;
	float t=TIME*.145;
	p+=vec2(.033*sin(t+p.y*4.),.035*cos(t*.83+p.x*4.));
	vec3 col=mesh(p);
	float arch=p.y-(.04+1.04*smoothstep(-.28,.57,p.x)+.036*cos(12.*p.x+t));
	float wave=p.y-(.79-.51*sin(3.9*p.x-3.8+.13*sin(t))+.045*cos(10.*p.x+t));
	float slope=p.y-(.06+.73*smoothstep(.57,1.24,p.x)+.057*cos(p.x*10.+t));
	col=rim(col,arch,vec3(.08,.57,.91),.86);
	col=rim(col,arch+.116+.049*sin(p.x*8.+t),vec3(.24,.79,.91),.42);
	col=rim(col,wave,vec3(.20,.73,.53),.93);
	col=rim(col,slope,vec3(.18,.735,.79),.75);
	col=rim(col,slope+.083+.048*sin(9.*p.x),vec3(.62,1.,.76),.42);
	// Faint dither prevents visible gradient bands in 8-bit web canvases.
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	COLOR=vec4(mix(col,vec3(.978,.985,.992),.53)+(grain-.5)*.008,1.);
}
