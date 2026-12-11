shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grass_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nor_gl : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_nor_gl : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_diff : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_rough : filter_linear_mipmap, repeat_enable;
uniform bool grass;
uniform bool asphalt;
uniform bool concrete;
uniform float snow;
uniform float night;
varying vec3 pos;
void vertex(){
	pos = VERTEX;
}
float hash(vec2 p){return fract(sin(dot(p,vec2(21.17,54.93)))*1527.15);}
float inset(vec2 p, vec2 wh,vec2 edge){
	vec2 a = 1.0-smoothstep(wh-edge,wh+edge,abs(p));
	return a.x*a.y;
}
void fragment(){
	float kind=UV2.x;
	vec3 col=COLOR.rgb;
	float cover=0.0;
	float rough=0.84;
	vec2 uv=pos.xz;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	if(kind<0.5){
		vec2 t=uv*.155;
		col=grass ? texture(grass_diff,t).rgb*vec3(.42,.59,.38) : vec3(.20,.32,.11);
		if(grass){
			rough=texture(grass_rough,t).r;
			NORMAL_MAP=texture(grass_nor_gl,t).rgb;
			NORMAL_MAP_DEPTH=.42;
			col*=.65+texture(grass_diff,uv*.016).g*.68;
		}
		cover=snow;
	}else if(kind<1.5){
		float w=UV2.y;
		float x=abs(UV.x);
		float edge=max(fwidth(UV.x),.012);
		float path=step(w*.5,x);
		float sidewalk=max(path,1.0-step(3.,w));
		vec2 t=uv*.21;
		vec3 road=asphalt ? texture(asphalt_diff,t).rgb*.68 : vec3(.10,.11,.13);
		vec3 walk=concrete ? texture(concrete_diff,uv*.28).rgb : vec3(.39,.37,.34);
		col=mix(road*vec3(.70,.81,.96),walk*.66,sidewalk);
		rough=asphalt ? texture(asphalt_rough,t).r : .76;
		if(asphalt){
			NORMAL_MAP=texture(asphalt_nor_gl,t).rgb;
			NORMAL_MAP_DEPTH=.34*(1.-sidewalk);
		}
		float curb=abs(x-w*.5);
		col*=1.-.36*(1.-smoothstep(.03,.11,curb));
		float stripe=min(abs(x-w*.5+.32),max(x,step(.52,fract(UV.y*.13))));
		float paint=(1.-smoothstep(.06-edge,.085+edge,stripe))*step(5.9,w);
		col=mix(col,vec3(.82,.8,.72),paint*.87);
		cover=snow*mix(.35,.9,sidewalk);
	}else if(kind<2.5){
		vec2 t=UV/vec2(3.25,3.05);
		vec2 p=fract(t)-.5;
		vec2 aa=clamp(fwidth(t)*.65,vec2(.003),vec2(.27));
		float seed=hash(floor(t)+vec2(UV2.y));
		bool balcony=mod(floor(t.x)+UV2.y,5.)<1. && t.y>1.;
		bool entrance=mod(floor(t.x),6.)<1. && t.y<1.;
		vec2 wh=balcony ? vec2(.42,.31) : vec2(.29,.256);
		if(entrance){wh=vec2(.27,.40); p.y+=.09;}
		float seam=inset(p,vec2(.493),aa);
		col*=.78+.22*seam;
		if(concrete){
			col*=.78+texture(concrete_diff,UV*.14).g*.59;
			rough=texture(concrete_rough,UV*.14).r;
		}
		col*=mix(.56,1.,smoothstep(0.,7.,UV.y));
		col*=mix(.8,1.,smoothstep(0.,.1,abs(fract(t.x)-.5)));
		vec3 glass=mix(vec3(.036,.061,.085),vec3(.26,.39,.48),clamp(seed*.55+.66*VIEW.y+.18,0.,1.));
		float pane=inset(p,wh-vec2(.023),aa);
		pane*=smoothstep(.006-aa.x,.017+aa.x,abs(p.x-.06));
		pane*=smoothstep(.005-aa.y,.017+aa.y,abs(p.y-.118));
		float frame=inset(p,wh,aa);
		col*=1.-.44*inset(p+vec2(0.,.033),wh+.03,aa);
		col=mix(col,vec3(.76,.77,.73),frame);
		col=mix(col,glass*(.58+.42*smoothstep(-wh.y,wh.y,-p.y)),pane);
		rough=mix(rough,.16,pane);
		if(balcony){
			float band=1.-smoothstep(.048,.068,abs(p.y+.305));
			col=mix(col,vec3(.43,.46,.45),band);
		}
		EMISSION=vec3(1.,.62,.25)*night*step(.62,seed)*pane;
	}else if(kind<3.5){
		col=mix(vec3(.065,.20,.24),vec3(.16,.37,.45),abs(sin(uv.y*3.+TIME+sin(uv.x*4.)))*.3);
		rough=.14;
		METALLIC=.38;
	}else{
		cover=snow*max(0.,dot(NORMAL,VIEW_MATRIX[1].xyz));
		if(kind>4.5 && kind<5.5) EMISSION=col*night*2.2;
		if(kind>5.5 && kind<6.5){
			rough=.11;
			METALLIC=.45;
			col*=vec3(.66,.84,.99);
		}
		if(kind>6.5) {
			vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			col*=.76+texture(grass_diff,(wp.xy+wp.zy*.65)*.9).g*.53;
			rough=.88;
		}
	}
	ALBEDO=mix(col,vec3(.86,.91,.98),clamp(cover,0.,1.));
	ROUGHNESS=clamp(rough,.11,1.);
}
