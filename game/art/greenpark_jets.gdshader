shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform float season=1.;
uniform float night=0.;

void vertex() {
	float phase=UV2.y - TIME*2.25;
	float height=.31 + .69 * smoothstep(-.47,.98,sin(phase)*.77 + sin(phase*.46+TIME*.73)*.23);
	if (season<.5 || season>1.5) height=0.;
	VERTEX.y+=(height-1.)*2.8*UV.y;
	VERTEX.x+=sin(phase+UV.y*4.)*.034*UV.y*height;
}

void fragment() {
	if (season<.5 || season>1.5) discard;
	float pulse=sin(UV.y*54.-TIME*13.+UV2.y);
	float foam=smoothstep(-.42,.96,pulse *.68 + sin(UV.y*119.-TIME*19.)*.32);
	float top=1.-smoothstep(.84,1.,UV.y);
	float surround=pow(max(0.,dot(normalize(NORMAL),normalize(VIEW))),.65);
	vec3 water=mix(vec3(.62,.79,.84),vec3(.98,.99,1.),foam*.73+.23);
	vec3 led=mix(vec3(.27,.46,1.),vec3(.98,.38,.66),.5+.5*sin(UV2.y*.51+TIME*.62));
	ALBEDO=mix(water,led,night*.75);
	ALPHA=(.15+.4*foam)*(.63+.37*surround)*top;
}
