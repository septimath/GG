shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// x = distance-driven gait angle, y = movement, z = sprint, w = airborne blend.
uniform vec4 motion;
uniform float lean;
uniform float climb;
uniform float sitting;
uniform float serving;
uniform float falling;
varying vec3 rest;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(vec2(c,s),vec2(-s,c));}
void vertex(){
	rest=VERTEX;
	float phase=motion.x, flight=motion.w;
	float moving=motion.y*(1.-flight), run=motion.z;
	float breath=sin(TIME*2.8+phase*.05);
	float gesture=sin(TIME*1.53+phase*3.3)*.5+.5;
	float joint=UV2.x>12.5?abs(UV2.y):0.;
	float side=sign(UV2.y);
	float swing=sin(phase)*side;
	float bend=cos(phase)*side;
	float roll=.064*sin(phase)*moving;
	float torso=.09*run*moving;
	if(joint>.5 && joint<1.5){
		// Hip drives the thigh. Flex the knee on recovery, then roll off the toe.
		float knee=(-.12-pow(max(0.,bend),2.)*(.69+.82*run))*moving;
		float hip=(.14+swing*(.43+.32*run)+max(0.,bend)*.21)*moving;
		knee-=flight*(side>0.?.08:.38);
		hip+=flight*(side>0.?-.05:.15);
		knee=mix(knee,-0.83+0.25*sin(phase+side*1.7),falling);
		hip=mix(hip,0.57+0.25*cos(phase*0.83+side),falling);
		hip=mix(hip,1.536,sitting);
		knee=mix(knee,-1.575,sitting);
		float shin=1.-smoothstep(.43,.53,VERTEX.y);
		float foot=1.-smoothstep(.105,.17,VERTEX.y);
		mat2 ankle_rot=rot(foot*(-hip-knee-.49*max(0.,bend)*moving-.71*flight));
		VERTEX.yz=ankle_rot*(VERTEX.yz-vec2(.105,.012))+vec2(.105,.012);
		mat2 k=rot(knee*shin);
		VERTEX.yz=k*(VERTEX.yz-vec2(.475,-.028))+vec2(.475,-.028);
		mat2 h=rot(hip);
		VERTEX.yz=h*(VERTEX.yz-vec2(.9,0.))+vec2(.9,0.);
		NORMAL.yz=h*k*ankle_rot*NORMAL.yz;
		VERTEX.y-=foot*.048*(1.-abs(bend))*moving;
	}else{
		if(joint>1.5 && joint<2.5){
			float elbow=.13+moving*(.22+.84*run+.22*max(0.,-swing));
			float arm=-.14-moving*(.14+.3*run+swing*(.35+.33*run));
			arm=mix(arm,side>0.?2.99:-.48+.045*breath,flight);
			elbow=mix(elbow,side>0.?.12:.83,flight);
			arm=mix(arm,0.90+0.45*sin(phase+side*1.3),falling);
			elbow=mix(elbow,0.82+0.12*cos(phase+side),falling);
			VERTEX.x+=falling*side*max(0.0,1.34-VERTEX.y)*0.64;
			arm=mix(arm,.36+.1*gesture,sitting);
		elbow=mix(elbow,1.29+.34*gesture,sitting);
		arm=mix(arm,.18+.37*gesture,serving);
		elbow=mix(elbow,.77+.21*gesture,serving);
		mat2 e=rot(elbow*(1.-smoothstep(.99,1.10,VERTEX.y)));
			mat2 a=rot(arm);
			VERTEX.yz=e*(VERTEX.yz-vec2(1.05,.016))+vec2(1.05,.016);
			VERTEX.yz=a*(VERTEX.yz-vec2(1.356,.0))+vec2(1.356,.0);
			VERTEX.x-=flight*side*smoothstep(1.35,1.94,VERTEX.y)*.10;
			NORMAL.yz=a*e*NORMAL.yz;
		}
		if(joint>2.5){
			mat2 look=rot((1.-flight)*sin(TIME*1.07+phase*.043)*.078);
			VERTEX.xz=look*VERTEX.xz;
			NORMAL.xz=look*NORMAL.xz;
			mat2 head=rot(1.12*flight+torso*.6+falling*.22);
			VERTEX.yz=head*(VERTEX.yz-vec2(1.51,0.))+vec2(1.51,0.);
			NORMAL.yz=head*NORMAL.yz;
		}
		mat2 twist=rot(roll);
		VERTEX.xz=twist*VERTEX.xz;
		NORMAL.xz=twist*NORMAL.xz;
		VERTEX.y+=.007*breath*smoothstep(.92,1.33,VERTEX.y);
		VERTEX.z-=torso*max(0.,VERTEX.y-.91);
	}
	VERTEX.y-=sitting*.36;
	VERTEX.z-=sitting*(.12+.07*gesture)*max(0.,VERTEX.y-.62);
	VERTEX.y+=moving*(.018-.024*cos(phase*2.));
	VERTEX.x+=.028*sin(phase)*moving;
	mat2 dive=rot(flight*(-1.48+climb)+falling*(0.72+0.40*sin(phase*0.68)));
	mat2 bank=rot(flight*lean+falling*(0.28+0.52*sin(phase*0.91)));
	VERTEX.yz=dive*(VERTEX.yz-vec2(.99,.0))+vec2(.99+.048*flight*breath,.0);
	VERTEX.xy=bank*(VERTEX.xy-vec2(0.,.99))+vec2(0.,.99);
	NORMAL.yz=dive*NORMAL.yz;
	NORMAL.xy=bank*NORMAL.xy;
}
void fragment(){
	vec3 dye=COLOR.rgb;
	float weave=.012*sin(rest.y*420.)*sin(rest.x*375.);
	// Soft bounce under the skylight, darker folds under the collar and bag.
	float upper=clamp((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y,-1.,1.);
	float ambient=.9+.14*upper+.065*smoothstep(.07,1.46,rest.y);
	ALBEDO=dye*(ambient+weave);
	ROUGHNESS=.78;
	EMISSION=dye*.075;
}
