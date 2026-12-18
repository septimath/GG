shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float age;
void vertex() {
	vec3 speed = INSTANCE_CUSTOM.xyz;
	float phase = INSTANCE_CUSTOM.w;
	float t = max(0., age - phase * .018);
	// Thin paper tumbles, slows under drag, then flutters back to the street.
	float a = t * (8. + phase * 1.3) + phase;
	float b = t * (4. + phase * .8) - phase;
	vec3 p = VERTEX;
	p.yz = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * p.yz;
	p.xz = mat2(vec2(cos(b),sin(b)),vec2(-sin(b),cos(b))) * p.xz;
	vec2 drift = vec2(sin(b),cos(a)) * .14 * min(1., t * 2.);
	p.xz += speed.xz * (.83 - .83 * exp(-1.2*t)) + drift + vec2(.23, .07)*t;
	float height = (speed.y + 2.8) * (.69 - .69 * exp(-t / .69)) - 2.8*t;
	p.y += height;
	if (t <= 0. || height < -.52) p = vec3(0.);
	VERTEX = p;
}
void fragment() {
	ALBEDO = COLOR.rgb * (FRONT_FACING ? 1.28 : .83);
}
