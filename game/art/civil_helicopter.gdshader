shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 local_position;
varying float finish;

void vertex() {
	local_position = VERTEX;
	finish = UV2.x;
}
void fragment() {
	vec3 paint = COLOR.rgb;
	float rough = 0.40;
	float metal = 0.12;
	// Glossy tint with a broad sky reflection, no copied photography.
	if (finish > 1.5 && finish < 2.5) {
		// Ordered screen coverage retains a depth-writing opaque airframe.
		float cell=mod(floor(FRAGCOORD.x)+floor(FRAGCOORD.y),2.);
		if(local_position.z<-.43 && local_position.y<.86 && cell<.5) discard;
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float edge = pow(1.0 - face, 2.6);
		vec3 reflected = reflect(-VIEW, NORMAL);
		float sweep = smoothstep(-0.35, 0.42, reflected.y) * 0.72 + edge * 0.28;
		float streak = exp(-pow((reflected.y + 0.22) * 5.1, 2.0));
		vec3 glint = mix(vec3(0.055, 0.10, 0.14), vec3(0.31, 0.50, 0.64), sweep);
		paint = mix(paint, glint, 0.70) + vec3(0.024, 0.045, 0.060) * streak;
		EMISSION = paint * (0.065 + 0.07 * edge);
		rough = 0.19;
		metal = 0.28;
	} else if (finish > 2.5 && finish < 3.5) {
		rough = 0.28;
		metal = 0.51;
	} else if (finish > 3.5 && finish < 4.5) {
		rough = 0.76;
		metal = 0.0;
	} else if (finish > 4.5) {
		EMISSION = paint * 1.3;
		rough = 0.28;
	}
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.55;
}
