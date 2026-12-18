shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// The whole room uses one opaque material. Local space keeps small features
// (parquet seams, lamp highlights) stable this far from the map origin.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float half_width;
uniform float first_desk;
uniform float pitch;
uniform vec4 court; // gallery centre, facade z, spacing and skew
uniform float hall_half;
uniform float night;
uniform sampler2D plaster : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 local;
varying vec3 n;
varying vec3 ray;

void vertex() {
	local = VERTEX;
	p = VERTEX;
	// Ordinary MeshInstances have zero custom data. Desks and chairs carry
	// their positions so they share the same window and floor light gradient.
	if(INSTANCE_CUSTOM.w > .5)
		p += vec3(INSTANCE_CUSTOM.x*48.-24.,INSTANCE_CUSTOM.y,-INSTANCE_CUSTOM.z*16.);
	n = NORMAL;
	ray = VERTEX - (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD, 1.)).xyz;
}

float grain(vec2 q) {
	vec3 s = fract(q.xyx * vec3(.1031,.11369,.13787));
	s += dot(s, s.yzx + 19.19);
	return fract((s.x + s.y) * s.z);
}

float seam(vec2 cell) {
	vec2 edge = abs(fract(cell + .5) - .5);
	vec2 aa = max(fwidth(cell), vec2(.001));
	vec2 m = (1. - smoothstep(vec2(0.),aa,edge))*min(vec2(1.),vec2(.009)/aa);
	return max(m.x,m.y);
}

void fragment() {
	float k = UV2.x;
	vec3 v = normalize(ray);
	vec3 c = COLOR.rgb;
	float sky = smoothstep(-4.8,0.,p.z);
	bool gallery = p.z < -6.873;
	float phase = (p.x-court.x)/max(.01,court.z);
	float depth = p.z - (court.y+court.w*(p.x-court.x));
	float jamb = abs(fract(phase)-.5);
	float daylight = (1.-night) * (1.-smoothstep(.3,3.7,depth)) * (1.-smoothstep(.29,.52,jamb));
	if (gallery) sky = daylight;
	else sky *= 1.-night;
	float rim = 1.-clamp(abs(dot(n,v)),0.,1.);
	float light = .862 + .138*n.y + .066*n.z - .032*n.x;
	float side = min(half_width-abs(p.x),min(abs(p.z+6.75),abs(p.z)));
	float top = smoothstep(2.68,3.64,p.y);
	float lamps = .5+.5*cos((p.z+1.34)*3.14159);
	float bay = .5+.5*cos(p.x*9.425/half_width);
	float spill = sky*(.4+.6*bay);
	light *= .972 + .128*spill + .044*lamps;
	light *= 1.-.18*top*(1.-smoothstep(.01,.64,side))+.19*top*lamps;
	light *= .86+.14*smoothstep(.01,.61,p.y+abs(n.y));
	light += .07*max(n.z,0.)*smoothstep(1.3,2.0,p.y);
	vec3 white = mix(vec3(1.055,1.01,.966),vec3(.965,1.026,1.085),sky);
	if (gallery) {
		float end_wall = hall_half-abs(p.x-court.x);
		light = (.74+.122*n.y-.03*n.x+.07*n.z) * (.91+.09*smoothstep(.02,.6,end_wall));
		light += .20*daylight + .07*cos(phase*6.283)*cos(phase*6.283)*top;
		light *= .77+.23*smoothstep(.0,.47,p.y+abs(n.y));
	} else {
		light *= 1.-.12*night;
	}
	if(k < 1.5) {
		// A few broad shadows tie furniture to the floor, including when
		// global shadow mapping is disabled by the player's graphics preset.
		vec2 q = p.xz;
		float border = min(half_width-abs(q.x),min(abs(q.y+6.75),-q.y));
		float ao = .69 + .31*smoothstep(.01,.53,border);
		if(k < .5) {
			vec2 cell = q / vec2(1.03,.133);
			cell.x += grain(vec2(floor(cell.y),3.));
			float part = grain(floor(cell));
			float stripes = sin(cell.y*27.+.76*sin(cell.x*5.+part*9.));
			c *= .93+.14*part+.017*stripes-seam(cell)*.24;
			vec2 desk = vec2((q.x-first_desk)/pitch,(-q.y-1.59)/1.94);
			vec2 d = (desk - clamp(floor(desk+.5),vec2(0.),vec2(4.,2.)))*vec2(pitch,1.94);
			float cover = length(max(abs(d-vec2(.09,0.))-vec2(.28,.44),vec2(0.)));
			ao *= .70 + .30*smoothstep(0.,.41,cover);
			float foot = length(max(abs(vec2(d.x,abs(d.y)-.537))-vec2(.217,.024),vec2(0.)));
			ao *= .45+.55*smoothstep(.0,.093,foot);
			float teacher = length(max(abs(q-vec2(1.16-half_width,-1.43))-vec2(.38,.91),vec2(0.)));
			ao *= (.65+.35*smoothstep(.02,.41,teacher))*(.67+.33*smoothstep(.34,.83,half_width-q.x));
			c += vec3(.056,.067,.079)*pow(rim,2.)*sky;
		} else {
			ao=.61+.39*smoothstep(.05,.66,min(depth,-6.87-q.y));
			// Diffuse window reflections on worn marble floor tiles.
			float sheen = (1.-smoothstep(.32,.46,abs(fract(phase+v.x*.19)-.5)))*pow(rim,1.8);
			c += vec3(.18,.20,.24)*sheen*(1.-night);
			vec2 cell = q/.46;
			float vein = sin(q.x*17.+q.y*24.+2.*sin(q.x*21.)+sin(q.y*34.)+grain(floor(q*60.))*1.65);
			c *= .86+.16*grain(floor(cell))+.054*vein-seam(cell)*.5;
		}
		c *= ao;
	} else if(k < 2.5) {
		c = texture(atlas,UV).rgb * c;
		// LCD and folded fabric, respectively.
		if(UV2.y > 1.5) light = .97+.095*sin(UV.x*197.)+.017*cos(UV.x*392.);
		else if(UV2.y > .5) { light=1.03; white=vec3(1.); }
	} else if(k < 3.5) {
		float t = abs(n.y) > .65 ? p.x*268. : (p.z+p.x)*241.;
		float a = abs(n.y) > .65 ? p.z : p.y;
		float wood = sin(t+1.9*sin(a*8.+t*.071)+.42*sin(2.7*t));
		c *= 1.+.021*wood+.019*sin(t*.39+a*3.);
		c += .081*pow(rim,3.);
		if(UV2.y>.5) {
			// Soft contact under raised chairs and their red cantilever runners.
			if(p.x>first_desk+2.5*pitch) {
				float z = abs(abs(local.z)-.313);
				float contact = length(max(vec2(abs(local.x-.013)-.184,abs(z-.169)-.007),vec2(0.)));
				c *= (.6+.4*smoothstep(0.,.061,contact))*(.86+.14*smoothstep(.07,.24,z));
			}
			c += vec3(.092,.077,.057)*pow(rim,3.)*spill;
		}
	} else if(k < 4.5) {
		light *= .76 + .24*smoothstep(.015,.51,p.y);
		if(abs(n.y)<.5) {
			// Slight falloff where the lateral walls meet the ceiling and floor.
			float corner = gallery ? min(depth,abs(p.z+6.878)) : abs(n.x)>.9 ? min(abs(p.z),abs(p.z+6.75)) : half_width-abs(p.x);
			light *= .85+.15*smoothstep(0.,.44,corner);
			vec2 st = vec2(abs(n.x)>.9?p.z:p.x,p.y);
			c *= .937+.139*texture(plaster,st*.53).r;
			light *= .92+.08*smoothstep(.02,.46,3.65-p.y);
		}
	} else if(k < 5.5) {
		light = 1.19;
		white = vec3(1.);
	} else {
		// Varnished globe / curved chair vinyl / lacquered steel.
		if (k>8.5) {
			light = .86+.37*(1.-night);
			c *= .967+.033*cos(local.x*426.);
		} else if (k>7.5) {
			c *= 1.-.118*seam(p.xz/.6);
			light = .98+.10*cos(phase*6.283);
		} else if(k>6.5) c *= texture(atlas,UV).rgb;
		else if(UV2.y>.5) {
			float cushion = max(abs(local.y-.711)/.114,abs(local.z)/.202);
			light += .036-.105*smoothstep(.78,1.,cushion);
			c += vec3(.1)*pow(max(0.,1.-abs(local.y-.795)*37.),2.);
		}
		float shine = pow(max(dot(reflect(v,n),normalize(vec3(.13,.91,.4))),0.),14.);
		c += vec3(.24*shine+.17*pow(rim,3.));
	}
	ALBEDO = c * white * light;
}
