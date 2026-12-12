shader_type sky;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color;
uniform vec3 sunset : source_color;
uniform vec3 zenith : source_color;
uniform vec3 cloud_color : source_color;
uniform float coverage;
uniform vec3 sun_dir;
uniform vec2 sun_azimuth;
uniform float warmth;
uniform float clear_sky;
void sky(){
	float h=max(0.,EYEDIR.y);
	vec2 uv=EYEDIR.xz/(h+.095)*.18;
	float n=texture(field,uv).r*.73+texture(field,uv*3.45).r*.27;
	float veil=smoothstep(.0,.15,h)*smoothstep(coverage,coverage+.29,n);
	// Cool antisolar horizon, amber towards the sun. The same two texture
	// taps shade the cloud undersides and pick out their sun-facing edges.
	float alignment=max(0.,dot(EYEDIR,sun_dir));
	// The afterglow is a low, azimuthal band, not a pink wash across
	// the whole horizon. Sun elevation still drives halo and disk.
	float horizontal=max(0.,dot(EYEDIR.xz,sun_azimuth));
	float facing=horizontal*horizontal;
	float low_scatter=facing*(1.-smoothstep(.025,.52,h));
	vec3 sky_color=mix(mix(horizon,sunset,low_scatter),zenith,pow(h,.53));
	float body=smoothstep(.4,.8,n);
	vec3 clouds=cloud_color*(.77+.23*body);
	clouds=mix(clouds,sunset,warmth*low_scatter*(.95-.46*body));
	vec3 glow=mix(vec3(1.,.84,.59),vec3(1.,.48,.15),warmth);
	float disc=smoothstep(.99993,.999985,alignment)*smoothstep(0.,.008,h);
	float halo=pow(alignment,92.)*.34+pow(alignment,12.)*.12;
	vec3 light=glow*(halo+disc*1.55)*clear_sky;
	COLOR=mix(sky_color+light,clouds+light*.12,veil*.88);
}
