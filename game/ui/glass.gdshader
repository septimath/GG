shader_type canvas_item;
render_mode unshaded;

uniform sampler2D behind : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 extent=vec2(400.,220.);
uniform float radius=28.;
uniform vec4 tint : source_color=vec4(.95,.98,1.,.4);
uniform float frost=3.8;
uniform float hover=0.;

void fragment() {
	vec2 half_box=extent*.5;
	float r=min(radius,min(half_box.x,half_box.y));
	vec2 p=(UV-.5)*extent;
	vec2 q=abs(p)-half_box+r;
	vec2 corner=max(q,vec2(0.));
	float d=length(corner)+min(max(q.x,q.y),0.)-r;
	float inset=max(0.,-d);
	vec2 normal=sign(p)*corner/max(length(corner),.001);
	float edge=exp(-inset*.085);
	float fresnel=pow(edge,3.);
	// Bend the captured background along the curved bevel, then frost its centre.
	vec2 offset=normal*SCREEN_PIXEL_SIZE*(15.+12.*hover)*edge;
	vec2 sample_uv=SCREEN_UV-offset;
	vec3 glass=textureLod(behind,sample_uv,frost-2.*fresnel).rgb;
	glass=mix(glass,tint.rgb,tint.a+.075*hover);
	float reflectance=.5+.5*dot(normal,vec2(-.615,-.788));
	float sheen=pow(max(0.,1.-abs(UV.x-UV.y*.58-.15-.03*sin(TIME*.64))),5.);
	glass+=vec3(.052,.05,.065)*sheen+vec3(.022,.045,.06)*edge;
	glass=mix(glass,vec3(1.),(.06+.14*reflectance)*edge+.09*(1.-UV.y));
	glass+=vec3(.07,.065,.085)*fresnel*reflectance;
	float specular=1.-smoothstep(.45,1.6,abs(d+1.1));
	glass=mix(glass,vec3(1.),specular*(.26+.68*reflectance));
	COLOR=vec4(glass,1.-smoothstep(-.85,.15,d));
}
