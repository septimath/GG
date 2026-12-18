shader_type spatial;
uniform mat4 to_room;
uniform bool rain = false;
uniform vec4 gallery;
varying vec3 p;

void vertex() {
	p = (to_room * MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	bool classroom = p.z < .04 && p.z > -6.92 && abs(p.x) < 4.4;
	bool hall = p.x > gallery.x && p.x < gallery.y && p.z > gallery.z && p.z < gallery.w;
	if ((classroom || hall) && p.y > -.2 && p.y < 4.74) discard;
	ALBEDO = rain ? vec3(0.) : vec3(1.);
	EMISSION = rain ? vec3(.413, .578, .716) : vec3(0.);
}
