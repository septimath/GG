shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// A low-cost distant reflected skyline, not a screen-space texture. Work in
// world space so the image moves continuously across neighbouring glass bays.
uniform sampler2D grass_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float snow;
uniform float night;
uniform float signal_phase;
uniform float secondary_phase;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
#include "res://art/furniture.gdshaderinc"
uniform bool frontage=false;
void fragment(){
	if(!frontage){
		float kind=UV2.x;
		vec3 col=COLOR.rgb;
		float rough=.84;
		if(!FRONT_FACING) NORMAL=-NORMAL;
		float cover=snow*max(0.,dot(NORMAL,VIEW_MATRIX[1].xyz));
#include "res://art/fixture_light.gdshaderinc"
		ALBEDO=mix(col,vec3(.86,.91,.98),clamp(cover,0.,1.));
		ROUGHNESS=clamp(rough,.11,1.);
	}else {
		// Separate finishes share one mesh and draw. UV is in metres on panels.
		if (UV2.x>17.) {
			vec2 cell=UV*vec2(.73,.84);
			vec2 q=abs(fract(cell)-.5);
			vec2 aa=clamp(fwidth(cell)*.75,vec2(.001),vec2(.48));
			vec2 seams=1.-smoothstep(vec2(.493)-aa,vec2(.493)+aa,q);
			float joint = mix(.87,1.,seams.x*seams.y);
			float grain = .98+.016*sin(dot(floor(cell),vec2(4.3,25.)));
			vec2 dots=UV*12.;
			vec2 rate=fwidth(dots);
			float detail=1.-smoothstep(.15,.83,max(rate.x,rate.y));
			float hole=1.-smoothstep(.12,.25,length(fract(dots)-.5));
			float groove=.92+.08*cos(dots.x*3.141593);
			if (UV2.x>19.5) {
				vec2 tile=UV*vec2(6.6,6.6);
				vec2 fine = abs(fract(tile)-.5);
				vec2 sep=1.-smoothstep(vec2(.43),vec2(.5),fine);
				float tile_mask=mix(.88,sep.x*sep.y,detail);
				ALBEDO=COLOR.rgb*mix(.86,1.,tile_mask);
				ROUGHNESS=.75;
			} else if (UV2.x>18.5) {
				ALBEDO=COLOR.rgb*joint*grain*mix(.96,groove,detail);
				ROUGHNESS=.57;
				float amber=smoothstep(.35,.8,COLOR.r-COLOR.b);
				EMISSION=COLOR.rgb*amber*.17*joint;
			} else {
				ALBEDO=COLOR.rgb*joint*grain*mix(.97,1.-.56*hole,detail);
				ROUGHNESS=.62;
			}
			METALLIC=.075;
		} else {
			vec3 v = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz);
			float slope = v.y / max(.3,length(v.xz));
			float u = atan(v.x,v.z)*8. + (pos.x+pos.z)*.044;
			float y = slope+.008*sin(u*1.9);
			vec3 sky = mix(vec3(.58,.68,.72),vec3(.11,.34,.57),smoothstep(.0,.68,y));
			float cloud = sin(u*1.2+y*7.) + .42*cos(u*3.3-y*14.) + .25*sin(u*6.2+y*30.);
			sky += vec3(.16,.14,.12)*smoothstep(.40,1.53,cloud);
			float level = .15+.08*sin(floor(u/2.5)*7.);
			float roof = 1.-smoothstep(level-.005,level+.005,y);
			vec2 grid = vec2(u*4.,y*27.);
			vec2 edge = min(fwidth(grid)*.55,vec2(.35));
			vec2 lit = 1.-smoothstep(vec2(.26)-edge,vec2(.26)+edge,abs(fract(grid)-.5));
			vec3 flats = mix(vec3(.26,.26,.23),vec3(.065,.098,.13),lit.x*lit.y);
			vec3 reflection = mix(sky,flats,roof);
			reflection = mix(vec3(.12,.16,.17),reflection,smoothstep(-.05,.03,y));
			vec2 pane = abs(fract(UV)-.5);
			vec2 aa = clamp(fwidth(UV)*.68,vec2(.001),vec2(.18));
			vec2 frame = 1.-smoothstep(vec2(.491)-aa,vec2(.491)+aa,pane);
			float mask=frame.x*frame.y;
			float tint=.90+.08*sin(dot(floor(UV),vec2(23.,17.)));
			ALBEDO=mix(vec3(.09,.115,.145),reflection*COLOR.rgb*tint,mask);
			ROUGHNESS=.21;
			METALLIC=.11;
		}
	}
}
