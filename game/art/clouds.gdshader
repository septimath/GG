shader_type sky;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform vec3 cloud_color : source_color;
uniform float coverage;
void sky(){
	float h=max(0.,EYEDIR.y);
	vec2 uv=EYEDIR.xz/(h+.095)*.18;
	float n=texture(field,uv).r*.73+texture(field,uv*3.45).r*.27;
	float veil=smoothstep(.0,.15,h)*smoothstep(coverage,coverage+.29,n);
	vec3 sky_color=mix(horizon,zenith,pow(h,.53));
	vec3 clouds=mix(cloud_color*.77,cloud_color,smoothstep(.4,.8,n));
	COLOR=mix(sky_color,clouds,veil*.88);
}
