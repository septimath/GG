shader_type spatial;
uniform mat4 to_room;
uniform bool rain = false;
varying vec3 p;

void vertex() {
	p = (to_room * MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	if (p.z < .04 && p.z > -9.75 && abs(p.x) < 4.4 && p.y > -.2 && p.y < 4.74) discard;
	ALBEDO = rain ? vec3(0.) : vec3(1.);
	EMISSION = rain ? vec3(.413, .578, .716) : vec3(0.);
}
