shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

// One transparent, depth-tested batch. A tighter core and a broader penumbra
// ground the feet, tyres and underside, independently of cascade texel size.
varying float vehicle;
void vertex(){
	vehicle=step(1.8,length(MODEL_MATRIX[0].xyz));
}
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float oval=dot(q,q);
	vec2 d=max(q-vec2(.38,.47),vec2(0.));
	float chassis=dot(d*vec2(1.62,1.92),d*vec2(1.62,1.92));
	float falloff=mix(oval,chassis,vehicle);
	float alpha=(1.-smoothstep(.02,1.,falloff))*.36;
	alpha+=(1.-smoothstep(.0,.29,falloff))*.20;
	ALBEDO=vec3(.014,.018,.026);
	ALPHA=alpha;
}
