shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// x = distance-driven gait angle, y = movement, z = sprint, w = airborne blend.
uniform vec4 motion;
uniform float lean;
uniform float climb;
uniform float sitting;
uniform float serving;
uniform float piloting;
uniform float winter;
uniform float falling;
uniform float canopy;
uniform float fold;
uniform float punch;
uniform vec4 posture; // pelvis drop, setback, spine angle, crouch
uniform vec4 gear; // climbing, rung phase, ladder grip, pack displacement
uniform vec4 rungs; // vertical and forward foot contact, left then right
uniform vec4 grip_left; // shoulder, elbow, lateral reach, influence
uniform vec4 grip_right;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 dye;
uniform float style;
varying vec3 rest;
varying float surface_id;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(vec2(c,s),vec2(-s,c));}
void vertex(){
	rest=VERTEX;
	surface_id=floor(UV.x);
	UV.x=fract(UV.x);
	vec3 neutral=VERTEX;
	vec3 neutral_n=NORMAL;
	float breath_time=TIME+style*1.314;
	float blink=1.-smoothstep(.0,.09,abs(mod(breath_time+sin(breath_time*.63)*.26,3.97)-1.));
	if(surface_id<6.5) VERTEX.y-=blink*.011*COLOR.g;
	float phase=motion.x, flight=motion.w;
	float moving=motion.y*(1.-flight)*(1.-fold)*(1.-sitting)*(1.-gear.z), run=motion.z*(1.-posture.w);
	float breath=sin(breath_time*2.5+phase*.05);
	float gesture=sin(TIME*1.53+phase*3.3)*.5+.5;
	float joint=UV2.x>12.5?abs(UV2.y):0.;
	float side=sign(UV2.y);
	float stride_wave=sin(phase);
	float swing=stride_wave*side;
	float bend=cos(phase)*side;
	float roll=.064*stride_wave*moving*(1.-posture.w*.6)+.31*punch;
	float torso=.116*run*moving;
	// At full stride the pelvis is lower than over the planted foot. The
	// shorter ground-contact phase of a run includes a brief aerial interval.
	// Apply the same vertical travel to centreline vertices and both sides.
	// Accessories have no side sign, so using swing here detached the pack.
	float sink=mix(.012+.059*stride_wave*stride_wave,.045-.064*stride_wave*stride_wave,run)*(1.-posture.w*.72);
	if(joint>.5 && joint<1.5){
		// Two-link sagittal IK, including the small pre-bend in the rest
		// pose. Advance the planted foot at nearly constant ground speed.
		float recovery=max(0.,bend);
		float rise=recovery*(.065+.074*recovery+run*.24)*(1.-.55*posture.w);
		float stride=asin(.96*swing)*(.258+run*.111)*(1.-.37*posture.w);
		float planted=max(moving,max(posture.w,gear.x));
		float down=.865-sink-rise;
		if(posture.x>0.) {
			// Solve the support leg even when standing still in a crouch.
			down=.865-posture.x-(sink+rise)*moving;
			stride=stride*moving+posture.y;
			if(gear.x>0.) {
				vec2 foot_target=side>0.?rungs.zw:rungs.xy;
				down-=gear.x*foot_target.x;
				stride+=gear.x*foot_target.y;
			}
			planted=1.;
		}
		stride-=.008;
		float flex=acos(clamp(length(vec2(down,stride))/.868,0.,1.));
		float hip=(atan(stride,down)+flex*1.018-.08)*planted;
		float knee=(.175-2.*flex)*planted;
		knee-=flight*(side>0.?.08:.38);
		hip+=flight*(side>0.?-.05:.15);
		knee=mix(knee,-0.83+0.25*sin(phase+side*1.7),falling);
		hip=mix(hip,0.57+0.25*cos(phase*0.83+side),falling);
		hip=mix(hip,.47+side*.08+.04*sin(phase),canopy);
		knee=mix(knee,-.59-side*.07,canopy);
		hip=mix(hip,.24+side*.13,fold);
		knee=mix(knee,-.61+side*.18,fold);
		hip=mix(hip,1.465,sitting);
		knee=mix(knee,-1.368+side*.116,sitting);
		float shin=1.-smoothstep(.465,.595,VERTEX.y);
		float foot=1.-smoothstep(.105,.168,VERTEX.y);
		mat2 ankle_rot=rot(foot*(-hip-knee-(.41+.43*run)*recovery*recovery*moving-.71*flight));
		VERTEX.yz=ankle_rot*(VERTEX.yz-vec2(.09,.029))+vec2(.09,.029);
		mat2 k=rot(knee*shin);
		VERTEX.yz=k*(VERTEX.yz-vec2(.529,-.012))+vec2(.529,-.012);
		mat2 h=rot(hip);
		VERTEX.yz=h*(VERTEX.yz-vec2(.954,.022))+vec2(.954,.022);
		NORMAL.yz=h*k*ankle_rot*NORMAL.yz;
	}else{
		if(joint>1.5 && joint<2.5){
			float elbow=.13+moving*(.22+.84*run+.22*max(0.,-swing));
			float arm=-.14-moving*(.14+.3*run+swing*(.35+.33*run));
			arm=mix(arm,side>0.?2.99:-.48+.045*breath,flight);
			elbow=mix(elbow,side>0.?.12:.83,flight);
			arm=mix(arm,0.90+0.45*sin(phase+side*1.3),falling);
			elbow=mix(elbow,0.82+0.12*cos(phase+side),falling);
			VERTEX.x+=falling*side*max(0.0,1.34-VERTEX.y)*0.64;
			float reach=side>0.?.16*gesture:smoothstep(.60,.98,gesture);
			arm=mix(arm,2.38+.056*side*sin(phase),canopy);
			elbow=mix(elbow,1.087,canopy);
			arm=mix(arm,side>0.?1.52:.61,punch);
			elbow=mix(elbow,side>0.?.087:1.39,punch);
			arm=mix(arm,.56+side*.26,fold);
			elbow=mix(elbow,.71-side*.14,fold);
			arm=mix(arm,.31+.24*reach,sitting);
			elbow=mix(elbow,1.11+.48*reach,sitting);
			VERTEX.x-=side*(sitting*.101+serving*.041)*(1.-smoothstep(.87,1.16,VERTEX.y));
			arm=mix(arm,.18+.37*gesture,serving);
			arm=mix(arm,.97,piloting);
			elbow=mix(elbow,.77+.21*gesture,serving);
			elbow=mix(elbow,.58,piloting);
			arm+=posture.w*.82;
			elbow+=posture.w*.41;
			vec4 hand=side>0.?grip_right:grip_left;
			arm=mix(arm,hand.x,hand.w);
			elbow=mix(elbow,hand.y,hand.w);
			VERTEX.x+=side*hand.z*hand.w*(1.-smoothstep(.87,1.29,VERTEX.y));
			// Smooth wrist roll and curl at the fingertips, before elbow rotation.
			float fingers=1.-smoothstep(.705,.827,VERTEX.y);
			float grasp=clamp(.1+.18*run+.16*gesture+.54*piloting+.93*punch+.59*hand.w,0.,.99);
			mat2 wrist=rot(side*(.072*breath-.234*grasp)*(1.-smoothstep(.804,.92,VERTEX.y)));
			VERTEX.xy=wrist*(VERTEX.xy-vec2(side*.266,.87))+vec2(side*.266,.87);
			NORMAL.xy=wrist*NORMAL.xy;
			VERTEX.x-=side*.048*fingers*fingers*grasp;
			mat2 e=rot(elbow*(1.-smoothstep(1.104,1.234,VERTEX.y)));
			mat2 a=rot(arm);
			VERTEX.yz=e*(VERTEX.yz-vec2(1.168,.016))+vec2(1.168,.016);
			VERTEX.yz=a*(VERTEX.yz-vec2(1.42,.0))+vec2(1.42,.0);
			VERTEX.x-=flight*side*smoothstep(1.35,1.94,VERTEX.y)*.10;
			NORMAL.yz=a*e*NORMAL.yz;
		}
		if(joint>2.5){
			float neck=surface_id<6.5?COLOR.r:1.;
			mat2 look=rot(neck*(1.-flight)*sin(TIME*1.07+phase*.043)*.094);
			VERTEX.xz=look*VERTEX.xz;
			NORMAL.xz=look*NORMAL.xz;
			mat2 head=rot(neck*(1.12*flight+torso*.6+falling*.22+.66*posture.z));
			VERTEX.yz=head*(VERTEX.yz-vec2(1.51,0.))+vec2(1.51,0.);
			NORMAL.yz=head*NORMAL.yz;
		}
		if(surface_id>6.5 && style<.5) {
			// UV2.x stores the load fraction along the two shoulder straps.
			float lag=gear.w*clamp(UV2.x-4.,0.,1.);
			VERTEX.y+=lag;
			VERTEX.z+=lag*.44*(1.-smoothstep(1.,1.39,rest.y));
		}
		mat2 twist=rot(roll);
		VERTEX.xz=twist*VERTEX.xz;
		NORMAL.xz=twist*NORMAL.xz;
		VERTEX.y+=.007*breath*smoothstep(.92,1.33,VERTEX.y);
	}
	// Smoothly blend at wrists, shoulders and hips using baked skin weights.
	float influence=joint>.5&&surface_id<6.5?COLOR.r:1.;
	if(joint>.5 && joint<2.5) {
		VERTEX=mix(neutral,VERTEX,influence);
		NORMAL=normalize(mix(neutral_n,NORMAL,influence));
	}
	if(posture.z+torso>0.) {
		float upper=joint>.5 && joint<1.5 ? 1.-influence : 1.;
		mat2 spine=rot(-upper*(posture.z+torso));
		VERTEX.yz=spine*(VERTEX.yz-vec2(.954,0.))+vec2(.954,0.);
		NORMAL.yz=spine*NORMAL.yz;
	}
	VERTEX.yz+=vec2(-posture.x,posture.y);
	if(surface_id>6.5 && style<.5) {
		VERTEX.y+=sitting*.076*smoothstep(.05,.16,rest.z);
		VERTEX.z-=sitting*.48*max(0.,rest.z-.135);
	}
	VERTEX.y-=sitting*.409;
	VERTEX.z-=sitting*(.12+.07*gesture)*max(0.,VERTEX.y-.62);
	VERTEX.y-=moving*sink;
	VERTEX.x-=.023*cos(phase)*moving*smoothstep(.08,.72,rest.y);
	mat2 dive=rot(flight*(-1.48+climb)+falling*(0.72+0.40*sin(phase*0.68))-.13*canopy);
	mat2 bank=rot(flight*lean+falling*(0.28+0.52*sin(phase*0.91)));
	VERTEX.yz=dive*(VERTEX.yz-vec2(.99,.0))+vec2(.99+.048*flight*breath,.0);
	VERTEX.xy=bank*(VERTEX.xy-vec2(0.,.99))+vec2(0.,.99);
	NORMAL.yz=dive*NORMAL.yz;
	NORMAL.xy=bank*NORMAL.xy;
}
void fragment(){
	vec4 sample_c=texture(atlas,UV);
	float kind=surface_id;
	if(kind>1.5 && kind<5.5 && sample_c.a<.43) discard;
	vec3 albedo=sample_c.rgb;
	float gloss=.78;
	if(kind<.5) {
		// Lift the terminator on skin without washing out the eye socket.
		albedo*=vec3(1.05,1.015,.99);
		gloss=.57;
	} else if(kind<1.5) {
		float trim=COLOR.b;
		float strength=(style==0.||style==4.)?.88:(style==6.?.22:.54);
		float luma=dot(albedo,vec3(.25,.63,.12));
		vec3 thread=dye/max(dot(dye,vec3(.25,.63,.12)),.28);
		albedo=mix(albedo,luma*thread,trim*strength);
		albedo*=mix(1.,1.13,trim);
		albedo=mix(albedo,albedo*vec3(.70,.82,.98)+vec3(.039,.047,.057),winter*.83);
		if(style==4.||style==2.) albedo=mix(vec3(luma*.63,luma*.68,luma*.75),albedo,trim);
		if(style==0.) albedo*=mix(vec3(.71,.77,.86),vec3(1.),trim);
		albedo*=1.+.013*sin(rest.y*780.)*sin((rest.x+rest.z)*582.);
	} else if(kind<2.5) {
		gloss=.51;
	} else if(kind<3.5) {
		gloss=.23;
		albedo=mix(albedo,vec3(dot(albedo,vec3(.25,.65,.10))),.22);
		albedo+=vec3(.72)*pow(max(0.,dot(NORMAL,normalize(vec3(-.245,.15,1.)))),48.);
	} else if(kind<5.5) {
		vec3 brow=style==0.||style==5.?vec3(.243,.156,.105):vec3(.132,.095,.074);
		albedo=albedo*.44+brow*(.68+.5*(1.-sample_c.a));
	} else if(kind>6.5) {
		if(piloting>.5&&style==0.) discard;
		albedo=COLOR.rgb;
		gloss=.68;
		if(rest.z>.15) albedo*=1.+.022*sin(rest.y*1060.)*sin(rest.x*1120.);
	}
	float upper=clamp((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y,-1.,1.);
	float ambient=.92+.085*upper+.06*smoothstep(.10,1.46,rest.y);
	albedo*=COLOR.a;
	ALBEDO=albedo*ambient;
	ROUGHNESS=gloss;
	SPECULAR=kind>2.5&&kind<3.5?.72:.28;
	EMISSION=albedo*(kind<.5?.119:.063);
}
