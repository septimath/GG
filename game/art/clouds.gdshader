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
uniform float night;

void sky(){
	float h=max(0.,EYEDIR.y);
	float alignment=max(0.,dot(EYEDIR,sun_dir));
	float horizontal=max(0.,dot(EYEDIR.xz,sun_azimuth));
	float facing=horizontal*horizontal;
	float low_scatter=facing*(1.-smoothstep(.025,.49,h));
	vec3 sky_color=mix(mix(horizon,sunset,low_scatter),zenith,pow(h,.58));
	// Curved lower deck and a higher, streaky layer. Sample density towards
	// the sun to separate shadowed cores from the bright windward rim.
	vec2 uv=EYEDIR.xz/(h+.11)*.169;
	float fine=texture(field,uv*3.71).r;
	float mass=texture(field,uv+vec2(fine*.034)).r;
	float density=mass*.78+fine*.22;
	float shade=texture(field,uv+sun_azimuth*.032).r;
	float cirrus=texture(field,uv*vec2(1.62,5.8)+.37).r;
	float edge=smoothstep(.006,.21,h);
	float veil=edge*smoothstep(coverage-.024,coverage+.205,density);
	float body=smoothstep(coverage+.014,coverage+.38,density);
	float silver=clamp(.41+(density-shade)*3.7,0.,1.);
	vec3 base=mix(vec3(.60,.684,.80),vec3(.80,.84,.91),silver);
	vec3 clouds=cloud_color*mix(base,vec3(1.045),silver*(1.-.7*body));
	clouds=mix(clouds,sunset,warmth*low_scatter*(.93-.46*body));
	vec3 glow=mix(vec3(1.,.84,.59),vec3(1.,.46,.14),warmth);
	float disc=smoothstep(.99994,.999985,alignment)*smoothstep(.0,.008,h);
	float halo=pow(alignment,114.)*.37+pow(alignment,13.)*.11;
	vec3 light=glow*(halo+disc*1.62)*clear_sky;
	clouds+=glow*pow(alignment,10.)*silver*(1.-body)*clear_sky*.31;
	sky_color=mix(sky_color,cloud_color,.21*edge*smoothstep(.52,.871,cirrus));
	// Sparse pinpoints in the upper sky. Keep a cool, hazier horizon at night.
	if(night>.02 && h>.045){
		vec2 tile=EYEDIR.xz/(h+.72)*263.;
		float v=fract(sin(dot(floor(tile),vec2(41.7,23.65)))*8745.32);
		float spark=1.-smoothstep(.014,.135,length(fract(tile)-.5));
		sky_color+=vec3(.57,.71,.91)*spark*step(.997,v)*night*edge;
	}
	COLOR=mix(sky_color+light,clouds+light*(.26-.22*body),veil*.96);
}
