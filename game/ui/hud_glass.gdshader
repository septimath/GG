shader_type canvas_item;
render_mode unshaded;

// The moving city needs only one screen copy. Sample locally without building
// a full mip chain every frame, and keep the rest of the 3D view sharp.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 extent=vec2(200.,42.);
uniform float radius=20.;
uniform bool semicircle=false;

vec3 frost(vec2 uv,vec2 step_uv) {
	vec3 c=texture(scene,uv).rgb*.2;
	vec2 a=step_uv*vec2(.925,.38);
	vec2 b=step_uv*vec2(-.38,.925);
	vec2 e=step_uv*vec2(1.45,-.6);
	vec2 f=step_uv*vec2(.6,1.45);
	c+=(texture(scene,uv+a).rgb+texture(scene,uv-a).rgb)*.125;
	c+=(texture(scene,uv+b).rgb+texture(scene,uv-b).rgb)*.125;
	c+=(texture(scene,uv+e).rgb+texture(scene,uv-e).rgb)*.075;
	c+=(texture(scene,uv+f).rgb+texture(scene,uv-f).rgb)*.075;
	return c;
}

void fragment() {
	vec2 half_size=extent*.5;
	float r=min(radius,min(half_size.x,half_size.y));
	vec2 p=(UV-.5)*extent;
	vec2 q=abs(p)-half_size+r;
	vec2 k=max(q,vec2(0.));
	vec2 n=sign(p)*k/max(.001,length(k));
	float d=length(k)+min(max(q.x,q.y),0.)-r;
	if (semicircle) {
		vec2 v=p-vec2(0.,half_size.y-1.);
		float arc=length(v)-half_size.x+1.;
		d=max(arc,v.y);
		n=arc>v.y ? v/max(length(v),.001) : vec2(0.,1.);
	}
	float edge=exp(min(d,0.)*.20);
	float shine=clamp(.5-.33*n.x-.42*n.y,0.,1.);
	vec2 uv=SCREEN_UV-n*SCREEN_PIXEL_SIZE*(edge*10.);
	vec3 under=frost(uv,SCREEN_PIXEL_SIZE*(4.2-3.3*edge));
	vec3 tint=mix(vec3(.60,.891,1.),vec3(.714,1.,.805),smoothstep(.14,1.2,UV.x+UV.y*.33));
	float glaze=smoothstep(.0,.96,1.-UV.y+.12*sin(UV.x*4.));
	vec3 col=mix(under,mix(tint,vec3(1.),.2+.52*glaze),.68+.1*glaze);
	col+=vec3(.08,.105,.105)*edge+vec3(.14)*shine*edge*edge;
	col=mix(col,vec3(1.),(.43+.54*shine)*(1.-smoothstep(.4,1.5,abs(d+1.))));
	COLOR=vec4(col,1.-smoothstep(-.90,.15,d));
}
