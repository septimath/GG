shader_type spatial;
render_mode cull_disabled, unshaded;
uniform bool secondary=false;
uniform float night;

void vertex(){
	if (secondary) VERTEX += NORMAL * .006;
}

void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float edge = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float sky = smoothstep(-.06,.46,r.y);
	float band = smoothstep(.02,.04,abs(r.y-.23+.10*r.x));
	vec3 reflection = mix(vec3(.05,.13,.19), vec3(.24,.405,.56), sky);
	reflection += vec3(.037,.054,.065)*(1.-band);
	ALBEDO = reflection*(1.-.82*night);
	float tint = secondary ? .65 : (FRONT_FACING ? .49 : .11);
	ALPHA = mix(tint,.88,edge)*(1.-.38*night);
}
