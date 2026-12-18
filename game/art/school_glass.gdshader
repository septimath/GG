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
	// Reflected skyline of panel blocks. Compute the angular silhouette per
	// view direction, without extra cameras, cubemaps or screen copies.
	vec2 dir = r.xz / max(.1,max(abs(r.x),abs(r.z)));
	float az = abs(r.x)>abs(r.z) ? dir.y : dir.x;
	float step_y = .24+.115*floor(fract(az*.73+.16)*3.);
	vec2 cell = fract(vec2(az*19.,r.y*31.));
	float block = (1.-smoothstep(-.022,.022,r.y-step_y)) * smoothstep(-.13,.01,r.y);
	float pane = step(.23,cell.x)*step(.35,cell.y);
	vec3 reflected = mix(vec3(.236,.254,.271),vec3(.096,.15,.209),pane);
	reflection = mix(reflection,reflected,block*.69);
	reflection += vec3(.037,.054,.065)*(1.-band);
	ALBEDO = reflection*(1.-.82*night);
	float tint = secondary ? .65 : (FRONT_FACING ? .49 : .11);
	ALPHA = mix(tint,.88,edge)*(1.-.38*night);
}
