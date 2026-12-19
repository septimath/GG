shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D canopy : repeat_disable, filter_linear_mipmap;
uniform float snow;
uniform float season;
uniform float night;
varying float variation;
varying vec3 world_position;

void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	variation=fract(sin(dot(root.xz,vec2(.343,.723)))*313.2);
	// A shared gust drives wood, sprays and attached leaflets. Foot stays put.
	// Normalized tree coordinates make the tip motion scale with tree height.
	bool deciduous=abs(UV2.y-2.)>.25;
	bool leaf=abs(UV2.x-7.)<.25 || UV2.x>8.5;
	if((season>=3. && deciduous && leaf) || (UV2.x>8.5 && UV2.y>3.5 && season>.5)){
		// Entire triangles disappear together, avoiding winter canopy overdraw.
		VERTEX=vec3(0.);
	}else if(UV2.x<7.5 || UV2.x>8.5){
		float h=max(0.,VERTEX.y);
		float wind=sin(TIME*1.34+root.x*.23+root.z*.16);
		float flutter=sin(TIME*3.01+root.z*.61+VERTEX.y*9.+VERTEX.x*5.);
		VERTEX.xz+=vec2(.007,.003)*h*h*(wind+.26*flutter);
		if(UV2.x>6.5){
			COLOR.rgb*=mix(.73,1.08,smoothstep(.24,.94,h));
		}
	}
	// Interpolate the position after wind bends the mesh. The same world-space
	// coordinates drive bark and solid crowns without a matrix transform per pixel.
	world_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 color=COLOR.rgb;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	bool evergreen=abs(UV2.y-2.)<.25;
	if(UV2.x>8.5){
		// Real, two-sided outer leaves. Deciduous shoots keep their wood
		// in winter. The flower petals themselves survive only in spring.
		if(season>1.5 && season<2.5 && !evergreen){
			color=mix(color,mix(vec3(.49,.19,.048),vec3(.82,.56,.105),variation),.71);
		}
		color=mix(color,vec3(.84,.89,.93),snow*smoothstep(.02,.84,dot(NORMAL,VIEW_MATRIX[1].xyz)));
		NORMAL=normalize(NORMAL+VIEW_MATRIX[1].xyz*.57);
		EMISSION=color*(1.-night)*.065;
	}else if(UV2.x>7.5){
		vec3 wp=world_position;
		vec3 cluster=texture(canopy,.15+.7*fract(wp.xy*vec2(.94,1.24)+wp.z*vec2(.61,.23))).rgb;
		color*=.67+cluster.r*.68;
		if(season>1.5 && season<2.5) color*=vec3(1.44,.86,.56);
		if(season>2.5) color*=vec3(.74,.61,.56);
		color=mix(color,vec3(.84,.89,.94),snow*smoothstep(.2,.83,dot(NORMAL,VIEW_MATRIX[1].xyz)+cluster.r*.31));
	}else if(UV2.x>6.5){
		// Lobes are broken up at the scale of whole branches as well as
		// individual leaves. Keep the silhouette stable at coarser mip levels.
		vec2 delta=UV-.5;
		vec2 lobes=sin(UV.yx*vec2(18.,24.)+variation*6.);
		vec2 uv=.5+delta*(1.+lobes*.127);
		vec3 pattern=texture(canopy,uv).rgb;
		float relief=1.-min(1.,dot(delta,delta)*3.75);
		if(pattern.g<.44-.081*relief) discard;
		color*=(.36+1.02*pattern.r)*(.85+.23*relief);
		color*=mix(vec3(.69,.81,.82),vec3(1.15,1.09,.93),smoothstep(.1,.9,1.-UV.y));
		color*=mix(vec3(.76,.93,.86),vec3(1.16,1.03,.84),variation);
		if(season<.5){
			color*=vec3(1.05,1.16,.94);
			if(UV2.y>2.5) color=mix(color,vec3(.92,.88,.76),smoothstep(.74,.9,pattern.r));
		}
		if(season>1.5 && season<2.5 && !evergreen){
			color=mix(color,mix(vec3(.54,.18,.035),vec3(.74,.49,.08),variation),.66+pattern.r*.11);
		}
		color=mix(color,vec3(.87,.9,.91),snow*smoothstep(.42,.83,pattern.r+.16*dot(NORMAL,VIEW_MATRIX[1].xyz)));
		vec3 rounded=NORMAL*.26+VIEW_MATRIX[1].xyz*.68;
		rounded.xy+=vec2(delta.x,-delta.y)*.37;
		NORMAL=normalize(rounded);
		EMISSION=color*(1.-night)*(.054+.044*pattern.r);
	}else{
		vec3 wp=world_position;
		// Vertical furrows with a slow meander. Project the grooves along
		// the tangent of the dominant trunk face, avoiding axial stretching.
		vec3 n=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
		float u=abs(n.x)>abs(n.z) ? wp.z : wp.x;
		float bark=texture(canopy,.16+.68*fract(vec2(u*.92,wp.y*.16))).r;
		float ridge=sin(u*113.+bark*5.+sin(wp.y*4.1));
		float trench=smoothstep(.62,1.,ridge);
		color*=(.78+bark*.48)*(1.-.33*trench);
		if(COLOR.r>.61 && COLOR.g>.59){
			float scar=sin(wp.y*77.+3.*sin(wp.y*20.)+u*3.);
			color*=1.-.77*smoothstep(.8,.98,scar)*smoothstep(.22,.66,bark);
		}
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(cross(n,vec3(0.,1.,0.)),0.)).xyz*(trench-.31)*.22);
		color=mix(color,vec3(.74,.79,.85),snow*.77*smoothstep(.24,.85,n.y));
	}
	ALBEDO=color;
	ROUGHNESS=1.;
}
