shader_type spatial;
render_mode diffuse_burley;
varying vec3 surface;
void vertex() {
	vec3 p = VERTEX;
	// Keep compressed hollows inside the collision radius.
	float d = sin(96.*p.z + 121.*p.x)*sin(143.*p.y - 53.*p.z);
	VERTEX -= NORMAL * (.00165 + .00155*d);
	surface = VERTEX;
}
void fragment() {
	vec3 cell = surface * 510.;
	float fade = 1. - smoothstep(.65,2.,length(fwidth(cell)));
	vec3 q = fract(floor(cell)*vec3(.11369,.13787,.12987));
	q += dot(q, q.yzx + 19.19);
	float grain = fract((q.x + q.z)*q.y);
	ALBEDO = vec3(.83,.9,.98) * (1. + (grain-.5)*.19*fade);
	ROUGHNESS = .93 - step(.94,grain)*.49*fade;
}
