shader_type spatial;
render_mode unshaded;
uniform float night;
void fragment() {
	// Sight line in bay coordinates. Shallow blinds move less than the
	// opposite wall, ceiling strips and cabinets as the player walks past.
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW,0.)).xyz;
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz;
	vec2 d = vec2(dot(v,cross(vec3(0.,1.,0.),n)),-v.y)/max(.16,dot(n,v));
	vec2 uv = UV;
	float seed = fract(UV2.y*.38197);
	vec2 p = uv + d*.97;
	float lit = step(.64,seed);
	float wall = step(abs(p.x-.5),.92);
	vec3 col = mix(vec3(.17,.22,.225),vec3(.36,.39,.32),wall);
	col *= .76+.2*seed+.12*p.y;
	if (p.y>1.16) {
		col = vec3(.34,.37,.37);
		float tube = step(abs(fract(p.x*.7)-.5),.19)*step(abs(fract(p.y*1.34)-.5),.043);
		col += vec3(.72,.7,.58)*tube*(.28+.72*lit);
	} else if(p.y<.46) {
		col = vec3(.117,.109,.091)+.08*step(.88,fract(p.x*4.+seed));
	}
	vec2 blind = uv+.087*d;
	float pleats = .93+.07*cos(106.*blind.x);
	float gap = .14+.24*seed;
	if(abs(blind.x-.5) > gap && seed>.24) col = mix(vec3(.48,.54,.49),vec3(.54,.49,.42),seed)*pleats;
	if(blind.y>1.-.32*seed) col = vec3(.48,.50,.46);
	float rim=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
	col *= .64+.36*smoothstep(0.,.102,rim);
	ALBEDO = col*mix(vec3(1.),mix(vec3(.14),vec3(1.,.84,.62),lit),night);
}
