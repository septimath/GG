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
uniform sampler2D shade_map : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform bool grass;
uniform bool asphalt;
uniform bool concrete;
uniform float snow;
uniform float season;
uniform float wetness;
uniform float night;
uniform float signal_phase;
uniform float secondary_phase;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
#include "res://art/furniture.gdshaderinc"
// Distance in bay units to a continuous, repeated stair-step line.
float stair_band(vec2 grid, float offset, float blur){
	float local_y=mod(grid.y+floor(grid.x)-offset+12.5,25.)-12.5;
	float local_x=fract(grid.x);
	float step_end=min(max(local_x,max(-local_y,local_y-1.)),
		max(1.-local_x,max(local_y,-local_y-1.)));
	float edge=min(abs(local_y),step_end);
	return 1.-smoothstep(.095-blur,.095+blur,edge);
}
// Integral of nine real-width intervals in metres. Pixel-area filtering (not
// a wider painted stripe) remains continuous even at a shallow viewing angle.
float bay_integral(float x){
	float p=clamp(x+10.72+.047,0.,21.44+.094);
	return floor(p/2.68)*.094+min(mod(p,2.68),.094);
}
float bay_coverage(vec2 p,vec2 pixel){
	vec2 w=max(pixel,vec2(.0005));
	float across=(bay_integral(p.x+w.x*.5)-bay_integral(p.x-w.x*.5))/w.x;
	float depth=max(0.,min(p.y+w.y*.5,8.29)-max(p.y-w.y*.5,3.78))/w.y;
	return clamp(across*depth,0.,1.);
}
void fragment(){
	float kind=UV2.x;
	vec3 col=COLOR.rgb;
	float cover=0.0;
	vec3 snow_tint=vec3(.86,.91,.98);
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
			// World-space broad variation across tile seams. A second,
			// rotated scale breaks the 6.45 m repeating patch at eye level.
			vec2 swath=vec2(uv.x*.8+uv.y*.6,uv.y*.8-uv.x*.6);
			float turf=texture(grass_diff,swath*.016).g;
			float dry=smoothstep(.27,.64,turf+.26*texture(grass_rough,swath*.057).r);
			col*=mix(vec3(.61,.79,.84),vec3(1.25,1.05,.83),dry);
			if(season<.5) col*=vec3(.98,1.06,.91);
		}
		if(season>1.5 && season<3.5){
			vec2 tile=uv*4.2;
			float seed=hash(floor(tile));
			vec2 local=fract(tile)-.5;
			float angle=seed*6.28;
			vec2 axis=vec2(cos(angle),sin(angle));
			vec2 leaf=vec2(dot(local,axis),dot(local,vec2(axis.y,-axis.x)));
			float patch=smoothstep(.41,.9,seed+.17*sin(uv.x*1.9+uv.y));
			float shape=length(leaf*vec2(3.7,7.1))+abs(leaf.x)*.75;
			float aa=max(fwidth(shape),.02);
			float mask=(1.-smoothstep(1.-aa,1.+aa,shape))*patch*(1.-smoothstep(.5,1.8,aa));
			col=mix(col,mix(vec3(.17,.061,.018),vec3(.56,.23,.03),seed),mask);
		}
		cover=snow;
		// The same terrain samples also break up snow, rather than painting
		// every exposed ground polygon a perfectly uniform colour.
		snow_tint*=.90+.14*clamp(col.g*3.9,0.,1.);
	}else if(kind<1.5 || (kind>17.5 && kind<18.5)){
		// Negative width is used only by the marked near parking slab.
		bool bays=UV2.y<0.;
		float w=abs(UV2.y);
		float lateral=bays?.46:UV.x;
		float x=abs(lateral);
		float edge=max(fwidth(lateral),.012);
		float path=smoothstep(w*.5-edge,w*.5+edge,x);
		float sidewalk=max(path,1.0-step(3.,w));
		vec2 t=uv*.21;
		vec3 road=asphalt ? texture(asphalt_diff,t).rgb*.68 : vec3(.10,.11,.13);
		vec3 walk=concrete ? texture(concrete_diff,uv*.28).rgb : vec3(.39,.37,.34);
		vec2 tile=uv*vec2(1.48,2.96);
		tile.x+=.5*mod(floor(tile.y),2.);
		vec2 aa=clamp(fwidth(uv)*1.6,vec2(.006),vec2(.38));
		float slab=inset(fract(tile)-.5,vec2(.482),aa);
		walk*=.69+.22*slab+.085*hash(floor(tile));
		float wheel=abs(fract((lateral+w*.5)/3.)-.5);
		float tire=smoothstep(.14,.235,wheel)*(1.-smoothstep(.28,.41,wheel));
		road*=1.-.17*tire*(1.-smoothstep(.03,.33,edge));
		float gutter=1.-smoothstep(.04,.71,abs(x-w*.5));
		float grain=asphalt?texture(asphalt_diff,uv*.041).g:.28;
		road*=.82+.43*grain;
		road*=1.-gutter*(.13+.18*wetness);
		col=mix(road*vec3(.79,.84,.89),walk*.77,sidewalk);
		rough=asphalt ? texture(asphalt_rough,t).r : .76;
		if(concrete) rough=mix(rough,texture(concrete_rough,uv*.28).r,sidewalk);
		if(asphalt){
			NORMAL_MAP=texture(asphalt_nor_gl,t).rgb;
			NORMAL_MAP_DEPTH=.34*(1.-sidewalk);
		}
		float curb=abs(x-w*.5);
		float border=(1.-smoothstep(.10,.14,curb))*step(5.9,w);
		col=mix(col,walk*(.86+.09*hash(vec2(floor(UV.y),0.))),border);
		col*=1.-.36*(1.-smoothstep(.03,.11,curb));
		float stripe=min(abs(x-w*.5+.32),max(x,step(.52,fract(UV.y*.13))));
		if(kind>17.5 || (w>8.5 && w<10.)){
			stripe=min(abs(x-w*.5+.32),max(abs(x-1.53),step(.52,fract(UV.y*.127))));
		}
		float paint=(1.-smoothstep(.06-edge,.085+edge,stripe))*step(5.9,w);
		float wear=asphalt?texture(asphalt_rough,t*2.18).r:.74;
		col=mix(col,vec3(.82,.8,.72),paint*(.51+.35*smoothstep(.2,.84,wear)));
		if(bays){
			float mask=bay_coverage(UV,fwidth(UV));
			col=mix(col,vec3(.63,.60,.53),mask*(.50+.29*wear));
		}
		cover=snow*mix(.35,.9,sidewalk);
		snow_tint*=.91+.13*clamp(mix(road.g,walk.g,sidewalk)*2.5,0.,1.);
	}else if(kind<2.5){
		float selector=round(UV2.y);
		float style=mod(selector,16.);
		float roof_y=floor(selector/16.)*.25;
		vec2 t=UV/vec2(3.25,3.05);
		vec2 p=fract(t)-.5;
		vec2 aa=clamp(fwidth(t)*.65,vec2(.003),vec2(.27));
		float seed=hash(floor(t)+vec2(style));
		bool balcony=mod(floor(t.x)+style,5.)<1. && t.y>1.;
		bool entrance=mod(floor(t.x),6.)<1. && t.y<1.;
		if(mod(style,3.)<.5){
			col*=mix(vec3(.65,.72,.76),vec3(1.),step(.18,fract(t.y)));
		}else if(mod(style,3.)<1.5 && mod(floor(t.x)+style,5.)<1.){
			col*=vec3(.68,.65,.62);
		}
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
		vec3 reflected=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
		float skyline=smoothstep(-.11,.23,reflected.y+seed*.07);
		glass=mix(glass,vec3(.43,.58,.68),skyline*.37);
		// Suppress complete bays that would be cut by the roof or set below grade.
		// Keep the original facade pitch so modeled balconies still line up.
		float row=floor(t.y);
		float bay_top=(row+.5+wh.y+(.09*float(entrance)))*3.05;
		float window_row=step(0.,row)*(roof_y<.1 ? 1. : step(bay_top+.16,roof_y));
		float pane=window_row*inset(p,wh-vec2(.023),aa);
		pane*=smoothstep(.006-aa.x,.017+aa.x,abs(p.x-.06));
		pane*=smoothstep(.005-aa.y,.017+aa.y,abs(p.y-.118));
		float frame=window_row*inset(p,wh,aa);
		if(seed>.65 && !entrance) glass=mix(glass,vec3(.57,.54,.45),.64*step(.31-seed*.19,abs(p.x)));
		if(seed<.26) glass=mix(glass,vec3(.52,.56,.57),.68*step(seed*.8-.095,p.y));
		col*=1.-.44*window_row*inset(p+vec2(0.,.033),wh+.03,aa);
		col=mix(col,vec3(.76,.77,.73),frame);
		col=mix(col,glass*(.58+.42*smoothstep(-wh.y,wh.y,-p.y)),pane);
		rough=mix(rough,.16,pane);
		if(balcony){
			float band=1.-smoothstep(.048,.068,abs(p.y+.305));
			col=mix(col,vec3(.43,.46,.45),band*window_row);
		}
		EMISSION=vec3(1.,.62,.25)*night*step(.62,seed)*pane;
	}else if(kind<3.5){
		vec2 ripples=uv*vec2(.34,.72);
		float wave=sin(ripples.y*5.+TIME*1.6+sin(ripples.x*3.4));
		float chop=sin(ripples.x*7.-TIME+wave+sin(ripples.y*11.));
		float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),3.);
		col=mix(vec3(.048,.17,.15),vec3(.29,.46,.55),fresnel);
		col+=.034*wave+.022*chop;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(.048*wave,0.,.067*chop,0.)).xyz);
		rough=.14;
		METALLIC=.38;
	}else{
		cover=snow*max(0.,dot(NORMAL,VIEW_MATRIX[1].xyz));
#include "res://art/fixture_light.gdshaderinc"
#include "res://art/footways.gdshaderinc"
		if(kind>40.5 && kind<41.5){
			if(season<.5) col=mix(col,vec3(.69,.54,.60),.26*UV2.y);
			if(season>1.5) col=mix(col,vec3(.34,.211,.076),.39);
			if(season>2.5){
				col=vec3(.19,.138,.086);
				cover=max(cover,snow*.8);
			}
			rough=.76;
		}
		if(kind>7.5 && kind<8.5){
			if(UV2.y>4.5){
				// Kargopolskaya 9: sober square ceramic cladding. On the south
				// and east walls, the mosaic densifies toward their shared corner.
				float side=round(UV2.y)-5.;
				vec2 tile=vec2(-UV.x,UV.y)/.548;
				vec2 cell=floor(tile);
				vec2 aa=clamp(fwidth(tile)*.72,vec2(.006),vec2(.37));
				float detail=1.-smoothstep(.16,.49,max(aa.x,aa.y));
				float x=(cell.x+.5)*.548;
				float corner=side<.5 ? smoothstep(2.2,13.5,x) : (side<1.5 ? 1.-smoothstep(-22.6,-14.25,x) : 0.);
				float amount=(side<.5 ? .14 : (side<1.5 ? .028 : (side<2.5 ? .12 : .057)));
				amount=mix(amount,1.,corner);
				float blue=step(1.-amount,hash(cell+vec2(side*33.66,11.7)));
				float joint=inset(fract(tile)-.5,vec2(.485,.485),aa);
				col=mix(col,vec3(.093,.218,.35),mix(amount,blue,detail));
				col*=mix(1.,.74+.26*joint,detail);
				rough=.82;
			}else if(UV2.y>3.5){
				vec2 tile=UV/vec2(1.07,.81);
				vec2 aa=clamp(fwidth(tile)*.69,vec2(.006),vec2(.32));
				float field=inset(fract(tile)-.5,vec2(.483,.480),aa);
				float detail=1.-smoothstep(.16,.43,max(aa.x,aa.y));
				col*=mix(1.,.76+field*(.205+.061*hash(floor(tile))),detail);
				rough=.84;
			}else if(UV2.y>2.5){
				// Filter fine vertical ribs without texture reads or added geometry.
				float t=UV.x/.15;
				float aa=clamp(fwidth(t)*.72,.006,.45);
				float rib=1.-smoothstep(.24-aa,.24+aa,abs(fract(t)-.5));
				col*=1.+(rib-.48)*.26*(1.-smoothstep(.13,.43,aa));
				rough=.88;
			}else if(UV2.y>.5){
				// Addressed low brick work and profiled roof: analytic detail in
				// metre UVs, faded before it goes below one pixel.
				bool profile=UV2.y>1.5;
				vec2 t=UV/(profile ? vec2(.205,.29) : vec2(.254,.076));
				vec2 aa=clamp(fwidth(t)*.7,vec2(.004),vec2(.34));
				float detail=1.-smoothstep(.16,.48,max(aa.x,aa.y));
				if(!profile) t.x+=.5*mod(floor(t.y),2.);
				float field=inset(fract(t)-.5,profile?vec2(.447,.471):vec2(.473,.437),aa);
				float light=hash(floor(t));
				vec3 joint=profile ? col*.72 : col*vec3(.69,.81,.89)+vec3(.025);
				col=mix(col,mix(joint,col*(.89+.16*light),field),detail*.81);
				rough=profile?.71:.91;
			}else{
				vec2 t=UV/vec2(3.25,3.05);
				vec2 aa=clamp(fwidth(t)*.65,vec2(.004),vec2(.28));
				col*=.56+.44*inset(fract(t)-.5,vec2(.491),aa);
				col*=.86+.12*hash(floor(t));
				if(concrete) col*=.68+.67*texture(concrete_diff,UV*.19).g;
			}
		}else if(kind>9.5 && kind<10.5){
			vec2 t=uv*vec2(1.32,2.64);
			t.x+=.5*mod(floor(t.y),2.);
			vec2 aa=clamp(fwidth(uv)*1.45,vec2(.008),vec2(.3));
			col*=.68+.32*inset(fract(t)-.5,vec2(.485),aa);
			col*=.84+.12*hash(floor(t));
			if(concrete) col*=.55+.71*texture(concrete_diff,uv*.26).r;
		}else if(kind>16.5 && kind<17.5){
			float tag=round(UV2.y);
			float style=mod(tag,16.);
			float height=floor(tag/16.)*.25;
			if(style>2.5){
				// Seams in a neutral membrane; does not guess the real roof type.
				vec2 t=pos.xz*.58;
				vec2 aa=clamp(fwidth(t),vec2(.004),vec2(.30));
				col*=.87+.09*inset(fract(t)-.5,vec2(.485),aa)+.07*hash(floor(t));
				rough=.89;
			}else{
				float ground=1.-smoothstep(.42,.52,UV.y);
				col=mix(col,col*.44,ground*.82);
				float joint=1.-smoothstep(.009,.030,min(fract(UV.x),1.-fract(UV.x)));
				col*=1.-joint*.13;
				// Fit whole courses between the plinth and parapet within this
				// building's mapped height. Flat roofs keep their original class.
				float levels=clamp(floor((height+.32)/2.65),1.,2.);
				float pitch=height>.1 ? (height-.48)/levels : 3.;
				vec2 cell=vec2(UV.x,(UV.y-.39)/pitch);
				vec2 p=fract(cell)-.5;
				vec2 aa=clamp(fwidth(cell)*.75,vec2(.004),vec2(.27));
				float win=0.;
				if(style>.5 && cell.y>=0. && cell.y<levels){
					vec2 w=vec2(style>1.5 ? .375 : .255,style>1.5 ? .34 : .257);
					float recess=inset(p,w+vec2(.026,.023),aa);
					win=inset(p,w-vec2(.029,.024),aa);
					win*=smoothstep(.009-aa.x,.025+aa.x,abs(p.x));
					vec3 reflection=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
					vec3 glass=mix(vec3(.045,.065,.077),vec3(.255,.355,.388),smoothstep(-.13,.37,reflection.y));
					glass*=(.73+.27*smoothstep(-.30,.26,p.y));
					col=mix(col,col*.47,recess);
					col=mix(col,glass,win);
					EMISSION=vec3(.88,.52,.24)*win*night*step(.76,hash(floor(cell)+pos.xz*.008))*.72;
				}
				rough=mix(.76,.19,win);
			}
		}else if(kind>15.5 && kind<16.5){
			// Khachaturyana 12к1: dark timber casements, transoms and continuous
			// glazed links. UV counts rows even where the slab spans a tile edge.
			// A style is a discrete ID, not an interpolated random seed.
			float style=round(UV2.y);
			vec2 p=fract(UV)-.5;
			vec2 aa=clamp(fwidth(UV)*.62,vec2(.004),vec2(.32));
			float fade=1.-smoothstep(.14,.57,max(aa.x,aa.y));
			if(concrete) col*=.88+.27*texture(concrete_diff,(pos.xy+pos.zy*vec2(.7,0.))*.13).g;
			rough=.73;
			if(abs(style-4.)>.5){
				bool ribbon=abs(style-3.)<.5;
				bool shop=style>4.5;
				bool slit=abs(style-1.)<.5;
				float salt=hash(floor(UV)+vec2(floor(pos.x*.031),style*3.));
				vec2 wh=vec2(.278,.289);
				if(slit) wh=vec2(.214,.3);
				if(abs(style-2.)<.5) wh=vec2(.36,.303);
				if(ribbon || shop) wh=vec2(.492,shop ? .49 : .327);
				float edge=inset(p,wh,aa);
				float pane=inset(p,wh-vec2(ribbon || shop ? .021 : .029,.024),aa);
				if(!slit && !ribbon && !shop){
					float bar=(style>1.5) ? abs(abs(p.x)-.118) : abs(p.x-.055);
					pane*=mix(1.,smoothstep(.004-aa.x,.019+aa.x,bar),fade);
				}
				pane*=mix(1.,smoothstep(.005-aa.y,.018+aa.y,abs(p.y-.14)),fade);
				vec3 reflect_dir=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
				float skyline=smoothstep(-.14,.34,reflect_dir.y+salt*.09);
				vec3 glass=mix(vec3(.038,.065,.094),vec3(.39,.56,.67),skyline);
				glass*=.54+.44*salt+.1*p.y;
				if(salt>.71) glass=mix(glass,vec3(.48,.43,.37),.55*step(.15,abs(p.x)));
				if(salt<.23) glass=mix(glass,vec3(.53,.54,.52),.57*step(salt-.1,p.y));
				col*=1.-.23*fade*inset(p+vec2(.0,.032),wh+vec2(.017,.035),aa);
				col=mix(col,vec3(.072,.065,.065),edge);
				col=mix(col,glass,pane);
				rough=mix(.72,.14,pane);
				METALLIC=.17*pane;
				EMISSION=vec3(1.,.63,.31)*night*pane*step(.72,salt)*.83;
			}
		}else if(kind>14.5 && kind<15.5){
			// Light clinker, broad stepped bands and deeply shadowed dark window frames.
			float style=mod(UV2.y,3.);
			float end_wall=step(2.5,UV2.y);
			vec2 grid=vec2(UV.x/2.75,(UV.y-3.45)/3.15);
			vec2 bay=floor(grid);
			vec2 p=fract(grid)-.5;
			vec2 aa=clamp(fwidth(grid)*.65,vec2(.004),vec2(.28));
			float distance_blend=1.-smoothstep(.20,.72,max(fwidth(grid.x),fwidth(grid.y)));
			float rng=hash(bay+vec2(style*41.,floor(pos.x*.07)));
			float plinth=1.-step(3.45,UV.y);
			float blur=clamp(max(aa.x,aa.y),.015,.22);
			vec2 zig=vec2(grid.x+style*3.,grid.y);
			col=mix(col,vec3(.39,.42,.43),stair_band(zig,2.,blur)*.89*(1.-plinth));
			col=mix(col,vec3(.80,.25,.045),stair_band(zig,6.,blur)*(1.-plinth));
			col=mix(col,vec3(.53,.67,.10),stair_band(zig,10.,blur)*(1.-plinth));
			col=mix(col,vec3(.14,.49,.67),stair_band(zig,14.,blur)*(1.-plinth));
			vec2 clinker=UV*vec2(2.55,7.5);
			clinker.x+=.5*mod(floor(clinker.y),2.);
			float joints=inset(fract(clinker)-.5,vec2(.473,.455),clamp(fwidth(clinker)*.6,vec2(.008),vec2(.27)));
			col*=mix(1.,.82+.14*joints+.075*hash(floor(clinker)),distance_blend);
			col=mix(col,vec3(.21,.22,.21),plinth);
			p.y=mix(p.y,UV.y/3.45-.53,plinth);
			vec2 wh=mix(vec2(.312,.312),vec2(.415,.405),plinth);
			float open_bay=1.-end_wall*(1.-plinth);
			float window=inset(p,wh,aa)*open_bay;
			float glass=inset(p,wh-vec2(.034,.026),aa)*open_bay;
			glass*=smoothstep(.012-aa.x,.031+aa.x,abs(p.x-.086));
			vec3 r=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
			vec3 glazing=mix(vec3(.035,.054,.065),vec3(.31,.43,.51),smoothstep(-.13,.47,r.y+rng*.17));
			glazing*=mix(.58,1.,smoothstep(-.32,.24,p.y));
			glazing=mix(glazing,vec3(.44,.42,.37),step(.77,rng)*step(.21,abs(p.x))*.73);
			col*=1.-.27*inset(p+vec2(0.,.018),wh+vec2(.03),aa)*distance_blend*open_bay;
			col=mix(col,vec3(.085,.098,.10),window);
			col=mix(col,glazing,glass);
			rough=mix(.68,.18,glass);
			METALLIC=.12*glass;
			EMISSION=vec3(.97,.62,.31)*night*glass*step(.71,rng)*.84;
		}else if(kind>13.5 && kind<14.5){
			vec2 t=vec2(dot(pos.xz,vec2(.867,.498)),pos.y)*vec2(1.7,4.4);
			t.x+=.5*mod(floor(t.y),2.);
			vec2 aa=clamp(fwidth(t)*.64,vec2(.004),vec2(.32));
			col*=.76+.18*inset(fract(t)-.5,vec2(.478),aa);
			col*=.88+.13*hash(floor(t));
			rough=.34;
			METALLIC=.13;
		}else if(kind>18.5 && kind<21.5){
			// Green Park: paired openings of unequal width and height on
			// the cassette blocks, separate square windows on the brick wing.
			vec2 f=vec2(fract(UV.x)-.5,UV.y-.5);
			vec2 aa=clamp(fwidth(UV)*.63,vec2(.003),vec2(.25));
			float mode=round(UV2.y);
			float cell=hash(vec2(floor((pos.x+pos.z*.71)*.18),floor(pos.y*.32)));
			float seam=inset(f,vec2(.491,.486),aa);
			col*=.90+.10*seam;
			if(kind<19.5 && mode!=2.0){
				bool paired=mode==0.0 || mode==1.0 || mode==4.0;
				vec2 wpoint=f+vec2(.149,-.063);
				vec2 wh=vec2(.163,.267);
				if(!paired){
					wpoint=f;
					wh=mode==3.0?vec2(.223,.337):vec2(.258,.267);
				}
				float frame=inset(wpoint,wh+.021,aa);
				float pane=inset(wpoint,wh-.025,aa);
				pane*=smoothstep(.004-aa.y,.017+aa.y,abs(wpoint.y+.090));
				if(paired){
					vec2 slit=f-vec2(.198,0.);
					float fin=inset(slit,vec2(.071,.370),aa);
					frame=max(frame,fin);
					pane=max(pane,inset(slit,vec2(.047,.343),aa)*
						smoothstep(.004-aa.y,.015+aa.y,abs(slit.y+.065)));
					if(mode==1.0 || mode==4.0){
						float strip=inset(f-vec2(.279,0.),vec2(.030,.368),aa);
						float vert_group=floor((pos.x+pos.z*.85)*.137);
						float tone=hash(vec2(vert_group,2.));
						vec3 accent=mix(vec3(.43,.19,.23),vec3(.72,.56,.29),step(.72,tone));
						accent=mix(accent,vec3(.56,.55,.47),step(.88,tone));
						col=mix(col,accent,strip*step(.58,tone));
					}
				}
				float reflection=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
				vec3 glass=mix(vec3(.033,.055,.064),vec3(.221,.344,.432),smoothstep(-.19,.38,reflection));
				glass*=.76+.25*cell;
				col=mix(col,vec3(.073,.084,.095),frame);
				col=mix(col,glass,pane);
				rough=mix(.64,.22,pane);
				EMISSION=vec3(.85,.54,.24)*night*pane*step(.85,cell)*.52;
			}else if(kind>19.5 && kind<20.5){
				float frame=inset(f,vec2(.49,.486),aa);
				float pane=inset(f,vec2(.467,.46),aa);
				float rail=smoothstep(.014-aa.x,.028+aa.x,abs(f.x))*
					smoothstep(.010-aa.y,.027+aa.y,abs(f.y-.205));
				if(mode==3.0){
					rail=smoothstep(.012-aa.x,.025+aa.x,abs(fract(UV.x*3.0)-.5))*
						smoothstep(.007-aa.y,.018+aa.y,abs(f.y+.205));
				}
				float refl=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
				vec3 glazing=mix(vec3(.037,.059,.068),vec3(.245,.382,.450),smoothstep(-.32,.37,refl));
				if(mode==2.0){
					float vent=smoothstep(.245-aa.y,.26+aa.y,f.y);
					float slats=smoothstep(.28,.55,fract(f.y*36.));
					glazing=mix(glazing,mix(vec3(.064,.067,.067),vec3(.148,.15,.15),slats),vent);
				}
				col=mix(vec3(.33,.345,.34),vec3(.068,.077,.084),frame);
				col=mix(col,glazing,pane*rail);
				if(mode==1.0)col=mix(col,vec3(.52,.55,.51),inset(f+vec2(.058,.015),vec2(.031,.011),aa));
				rough=mix(.60,.21,pane);
				EMISSION=vec3(.37,.22,.10)*night*pane*(.16+.27*cell);
			}else if(kind>20.5){
				float louver=smoothstep(.30,.62,fract(UV.y*9.0));
				col*=.46+.54*louver;
				rough=.76;
			}
		}else if(kind>21.5 && kind<22.5){
			if(asphalt){
				vec2 grit=uv*.67;
				cover*=.30;
				col*=.61+texture(asphalt_diff,grit).rgb*.82;
				rough=texture(asphalt_rough,grit).r;
				NORMAL_MAP=texture(asphalt_nor_gl,grit).rgb;
			}
			rough=mix(rough,.32,wetness);
		}else if(kind>22.5 && kind<23.5){
			// Дом Малевич: champagne, honey, rose and minted-gold folds.
			// Filter small facets before the windows, so the façade reads at
			// kilometre distance without sparkling or changing colour family.
			vec2 cell=floor(UV);
			vec2 p=fract(UV)-.5;
			vec2 aa=clamp(fwidth(UV)*.77,vec2(.004),vec2(.35));
			float detail=1.-smoothstep(.055,.57,max(aa.x,aa.y));
			float flip=mix(-1.,1.,step(.47,hash(cell+UV2.yy*53.)));
			float v=p.x*flip;
			float ridge=smoothstep(-.013-aa.x,.013+aa.x,v+.68*p.y+.035);
			float wedge=smoothstep(-.01-aa.y,.01+aa.y,p.y-.69*v+.07);
			vec3 champagne=vec3(1.16,1.16,1.22);
			vec3 honey=vec3(1.08,.94,.55);
			vec3 rose=vec3(.83,.61,.61);
			vec3 mint=vec3(.59,.54,.46);
			vec3 foil=mix(mix(rose,honey,ridge),mix(mint,champagne,ridge),wedge);
			col*=mix(vec3(.95,.87,.71),foil,detail);
			float fold_highlight=1.-smoothstep(.005,.045+aa.x,abs(v+.68*p.y+.035));
			col+=vec3(.15,.12,.067)*fold_highlight*detail;
			float seam=inset(p,vec2(.492,.488),aa);
			col*=mix(1.,.89+.11*seam,detail);
			vec2 w=p-vec2(.045*flip,.080);
			float frame=inset(w,vec2(.298,.294),aa);
			float pane=inset(w,vec2(.268,.261),aa);
			float mullion=smoothstep(.011-aa.x,.025+aa.x,abs(w.x-.056*flip));
			float sheen=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
			vec3 glass=mix(vec3(.029,.041,.062),vec3(.135,.235,.313),smoothstep(-.35,.35,sheen));
			glass*=.74+.26*hash(cell+12.);
			col=mix(col,vec3(.068,.067,.061),frame);
			col=mix(col,glass,pane*mullion);
			// At long distance aa is a large fraction of a bay. Bypass the
			// overlapping softened window/border masks at sub-pixel scales;
			// Avg. warm bronze rather than a bright yellow block. Distance
			// is continuous across the geometry LOD swap and camera zoom.
			float far_mix=smoothstep(.10,.33,max(aa.x,aa.y));
			float skyline=smoothstep(205.,510.,length(VERTEX));
			float base_luma=dot(COLOR.rgb,vec3(.2126,.7152,.0722));
			// Matte bronze at skyline scale, never the orange reflectance of
			// a front-lit metal plate. Keep enough window pattern to read.
			vec3 bronze=mix(vec3(base_luma)*vec3(1.02,.98,.87),COLOR.rgb,.17)*.72;
			vec3 softened=bronze*(.87+.13*seam)*(1.-pane*.16*(1.-far_mix));
			col=mix(col,softened,max(skyline*.94,far_mix*.69));
			rough=mix(mix(mix(.64,.41,ridge*detail),.23,pane),.92,skyline);
			SPECULAR=mix(.5,.035,skyline);
			METALLIC=.13*(1.-frame)*(1.-skyline);
			EMISSION=vec3(.47,.34,.17)*pane*night*step(.89,hash(cell+54.))*.68*(1.-skyline*.65);
		}else if(kind>23.5 && kind<24.5){
			vec2 aa=clamp(fwidth(UV)*.65,vec2(.004),vec2(.30));
			float seams=inset(fract(UV)-.5,vec2(.491,.481),aa);
			float skyline=smoothstep(205.,510.,length(VERTEX));
			col*=mix(1.,.65,skyline)*(.87+.13*seams);
			rough=mix(.56,.88,skyline);
			SPECULAR=mix(.5,.045,skyline);
			METALLIC=.12*(1.-skyline);
		}else if(kind>24.5 && kind<25.5){
			vec2 p=fract(UV)-.5;
			vec2 aa=clamp(fwidth(UV)*.68,vec2(.004),vec2(.3));
			vec2 w=p-vec2(0.,.013);
			float frame=inset(w,vec2(.353,.401),aa);
			float pane=inset(w,vec2(.329,.377),aa);
			float bar=smoothstep(.012-aa.x,.026+aa.x,abs(w.x))*
				smoothstep(.008-aa.y,.018+aa.y,abs(w.y-.215));
			float sheen=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
			col*=.84+.16*smoothstep(.10,.29,fract(UV.y*37.));
			col=mix(col,vec3(.055,.062,.066),frame);
			col=mix(col,mix(vec3(.055,.083,.100),vec3(.220,.307,.369),smoothstep(-.26,.38,sheen)),pane*bar);
			rough=mix(.76,.26,pane);
			EMISSION=vec3(.40,.26,.15)*night*pane*.20;
		}else if(kind>28.5 && kind<29.5){
			float variant=mod(floor(UV2.y+.5),8.);
			vec2 q=fract(UV)-.5;
			vec2 aa=clamp(fwidth(UV)*.65,vec2(.003),vec2(.29));
			float seed=hash(floor(UV)+floor(pos.xz*.025));
			if(variant<.5){
				vec3 wall=col;
				vec2 p=q-vec2(0.,.02);
				if(UV2.y>31.5) col=mix(col,vec3(.747,.395,.242),inset(p,vec2(.294,.206),aa)*.85);
				p.x=abs(p.x)-.325;
				float frame=inset(p,vec2(.137,.21),aa);
				float pane=inset(p,vec2(.115,.175),aa)*smoothstep(.015-aa.x,.023+aa.x,abs(p.x));
				col=mix(col,wall*1.05,frame);
				col=mix(col,vec3(.104,.149,.168)*(.66+.54*seed),pane);
				EMISSION=vec3(.82,.55,.34)*night*pane*step(.78,seed)*.72;
			}else if(variant<1.5){
				col*=.91+.09*inset(q,vec2(.485),aa);
			}else{
				float rib=1.-smoothstep(.016,.09,aa.x);
				col*=1.-.105*rib*(.5+.5*cos(UV.x*112.));
				vec2 p=q-vec2(0.,.19);
				float frame=inset(p,vec2(.493,.224),aa);
				float pane=inset(p,vec2(.48,.201),aa)*smoothstep(.03-aa.x,.09+aa.x,abs(fract((p.x+.5)*4.)-.5));
				float sy=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
				vec3 glass=mix(vec3(.040,.072,.094),vec3(.26,.342,.383),smoothstep(-.26,.71,sy))*(.62+.45*seed);
				col=mix(col,vec3(.710,.729,.705),frame*(seed>.13?1.:.625));
				col=mix(col,glass,pane);
				rough=mix(.83,.28,pane);
				SPECULAR=mix(.23,.36,pane);
			}
	}else if(kind>27.5 && kind<28.5){
			// P-44: white tile piers and horizontal floor panels over blue
			// infill. Keep the pane modules and muted average at skyline scale.
			vec2 q=fract(UV)-.5;
			vec2 cell=floor(UV);
			vec2 aa=clamp(fwidth(UV)*.64,vec2(.0018),vec2(.26));
			float style=mod(floor(UV2.y+.5),8.);
			float seed=hash(cell+floor(pos.xz*.034));
			bool stair=abs(style-2.)<.25;
			bool bay=abs(style-1.)<.25;
			bool plinth=abs(style-4.)<.25;
			bool blank=abs(style-5.)<.25;
			vec3 milk=col;
			vec3 tint=UV2.y<7.5?mix(col,vec3(.158,.412,.620),.88):(UV2.y>23.5?mix(col,vec3(.387,.285,.244),.91):(UV2.y>15.5?mix(col,vec3(.315,.177,.132),.92):col*vec3(.72,.76,.795)));
			float tile_seams=inset(fract(UV*vec2(4.,9.))-.5,vec2(.486,.482),clamp(aa*vec2(4.,9.),vec2(.025),vec2(.45)));
			col*=.967+.033*tile_seams;
			if(!stair && !blank){
				float block=inset(q+vec2(0.,.043),vec2(bay?.451:.388,.381),aa);
				col=mix(col,tint,block*(plinth?.36:.94));
				float floor_belt=inset(q+vec2(0.,.409),vec2(.491,.047),aa);
				col=mix(col,milk*1.06,floor_belt*.87);
			}
			if(stair){
				float strips=inset(vec2(abs(q.x)-.263,q.y),vec2(.042,.500),aa);
				col=mix(col,tint,strips*.92);
			}
			if(!blank){
				vec2 g=q-vec2(stair?0.:.035,plinth?.065:.043);
				vec2 wh=vec2(bay?.338:.302,bay?.207:.193);
				if(stair){
					g.y=fract(UV.y*2.)-.455;
					wh=vec2(.168,.155);
				}
				float setback=inset(g+vec2(0.,-.014),wh+vec2(.040,.041),aa);
				float rim=inset(g,wh+vec2(.025,.022),aa);
				float pane=inset(g,wh-vec2(.021,.018),aa);
				float split=stair?-.01:(seed>.39?-.097:.018);
				pane*=smoothstep(.014-aa.x,.023+aa.x,abs(g.x-split));
				if(!stair && seed>.39) pane*=smoothstep(.010-aa.x,.016+aa.x,abs(g.x-.106));
				if(!stair && seed>.61) pane*=smoothstep(.009-aa.y,.016+aa.y,abs(g.y-.151));
				float up=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
				vec3 glass=mix(vec3(.052,.082,.104),vec3(.291,.392,.442),smoothstep(-.24,.79,up));
				glass*=.63+seed*.30;
				if(seed>.71) glass=mix(glass,vec3(.51,.495,.45),.48*smoothstep(.10,.22,g.x));
				col*=1.-setback*.45;
				col=mix(col,milk*1.11,rim);
				col=mix(col,glass,pane);
				rough=mix(.83,.33,pane);
				SPECULAR=mix(.24,.31,pane);
				EMISSION=vec3(1.,.69,.39)*night*step(.75,seed)*pane*.67;
			}
	}else if(kind>25.5 && kind<27.5){
			vec2 cell=floor(UV);
			vec2 local=fract(UV)-.5;
			vec2 aa=clamp(fwidth(UV)*.66,vec2(.003),vec2(.26));
			bool ribbon=kind>26.5;
			bool stairs=abs(UV2.y-5.)<.4 || abs(UV2.y-7.)<.4;
			bool p44=abs(UV2.y-6.)<.4 || abs(UV2.y-8.)<.4;
			bool p30=abs(UV2.y-9.)<.4 || abs(UV2.y-10.)<.4;
			bool solid=abs(UV2.y-4.)<.4 || cell.y<0.;
			float seam=inset(local,vec2(.493,.488),aa);
			col*=.76+.24*seam;
			if(p44){
				float panel=inset(local+vec2(0.,.033),vec2(.46,.415),aa);
				col=mix(col,col*vec3(.26,.59,.79),panel*(ribbon?.43:.92));
			}
			if(p30 && !ribbon){
				float panel=inset(local,vec2(.48,.41),aa);
				col=mix(col,col*vec3(1.02,.87,.54),panel*.48);
			}
			if(!ribbon && UV2.y<2.5){
				if(UV2.y<.5 && local.y<-.31) col*=vec3(.83,.87,.89);
				if(abs(UV2.y-1.)<.5 && mod(cell.x,6.)<1.) col*=vec3(.69,.79,.84);
				if(UV2.y>1.5 && mod(cell.x,5.)<2.) col*=vec3(.91,.85,.79);
			}
			if(abs(UV2.y-3.)<.5){
				vec2 brick=UV*vec2(12.,36.);
				brick.x+=.5*mod(floor(brick.y),2.);
				vec2 mortar=clamp(fwidth(brick)*.6,vec2(.02),vec2(.48));
				float face=inset(fract(brick)-.5,vec2(.475,.439),mortar);
				float relief=1.-smoothstep(.16,.48,mortar.y);
				vec3 clay=col*(.79+.31*hash(floor(brick)));
				col=mix(col,mix(vec3(.35,.321,.28),clay,face),relief);
			}
			if(concrete){
				vec2 finish=UV*vec2(ribbon?.29:.82,.77);
				float aggregate=texture(concrete_diff,finish).g;
				float drip=texture(concrete_rough,finish*vec2(3.05,.19)).r;
				float joint=1.-smoothstep(.006,.11,.5-abs(local.y));
				col*=(.82+.34*aggregate)*(1.-.12*joint*drip);
				rough=clamp(.62+drip*.31,.66,.95);
			}
			if(!ribbon && !solid) col*=mix(.74,1.,smoothstep(0.,1.22,UV.y));
			if(!solid){
				// Recover the face's style ID and RGBA8 green before hashing.
				// Perspective interpolation can otherwise flicker within one pane.
				float seed=hash(cell+vec2(round(UV2.y)*11.17,round(COLOR.g*255.)/255.*7.));
				vec2 p=local;
				vec2 wh=vec2(.288,.239);
				if(stairs){
					p.x=abs(p.x)-.319;
					p.y+=.135;
					wh=vec2(.077,.109);
				}else if(ribbon){
					wh=vec2(.492,.312);
					p.y-=.113;
					float rib=1.-smoothstep(.01,.069,aa.x);
					col*=1.-.083*rib*(.5+.5*cos(UV.x*112.));
					col*=mix(.56,1.,smoothstep(-.5,-.418,local.y));
				}
				if(p44 && !ribbon) { wh=vec2(.356,.257); p.y-=.048; }
				if(ribbon && (p44 || p30)){
					float ribs=1.-smoothstep(.021,.107,aa.x);
					col*=1.-step(local.y,-.20)*ribs*.13*(.5+.5*cos(UV.x*120.));
				}
				float surround=inset(p,wh,aa);
				float pane=inset(p,wh-(stairs?vec2(.01,.016):vec2(.021,.02)),aa);
				if(!stairs) pane*=smoothstep(.005-aa.x,.017+aa.x,abs(p.x-.084));
				if(!stairs && !ribbon) pane*=smoothstep(.005-aa.y,.014+aa.y,abs(p.y-.117));
				vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
				float sky=smoothstep(-.05,.36,ray.y+seed*.07);
				float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),4.);
				vec3 glass=mix(vec3(.032,.05,.062),vec3(.33,.46,.55),sky);
				glass*=.55+.41*seed+.19*fresnel;
				glass*=1.-.61*night;
				// Reveal shadow under the lintel and along the recessed jambs.
				vec2 recess=smoothstep(vec2(0.),vec2(.057),wh-abs(p+vec2(0.,.017)));
				glass*=.65+.35*recess.x*recess.y;
				if(seed>.78) glass=mix(glass,vec3(.64,.615,.54),.51*step(.131,abs(p.x)));
				if(seed<.17) glass=mix(glass,vec3(.43,.522,.551),.56*step(p.y,.07));
				col*=1.-.42*inset(p+vec2(0.,.019),wh+vec2(.023,.034),aa);
				col=mix(col,ribbon && seed<.22?vec3(.16,.12,.096):vec3(.775,.775,.729),surround);
				col=mix(col,glass,pane);
				rough=mix(rough,.15+.072*seed,pane);
				EMISSION=vec3(1.,.65,.355)*night*step(.721,seed)*pane*.76;
			}
		}else if(kind>11.5 && kind<12.5){
			vec2 t=UV/vec2(.95,.56);
			vec2 aa=clamp(fwidth(t)*.55,vec2(.006),vec2(.3));
			col*=.72+.28*inset(fract(t)-.5,vec2(.488),aa);
			if(UV.y<4.35 || (UV.y>8.1 && UV.y<10.7 && UV.x>9.)){
				col=mix(vec3(.08,.14,.17),vec3(.25,.35,.42),.66*fract(UV.y*.22));
				col*=.58+.42*inset(fract(UV/vec2(1.45,2.1))-.5,vec2(.48),aa);
				rough=.18;
			}
		}
	}
	if(kind<.5 && season>1.5 && season<2.5) col*=vec3(1.12,.93,.80);
	if(kind<1.5 || (kind>36.5 && kind<39.5) || (kind>9.5 && kind<10.5) || (kind>17.5 && kind<18.5)){
		vec2 shade_uv=(uv+vec2(3136.,1216.))/4096.;
		float ao=texture(shade_map,shade_uv).r;
		vec2 gate=smoothstep(vec2(.0),vec2(.014),min(shade_uv,1.-shade_uv));
		col*=1.-gate.x*gate.y*ao*(kind<.5?.43:.26);
		if(wetness>.01){
			float water=smoothstep(.15,.69,texture(concrete_diff,uv*.019).g+.18*sin(uv.y*.51));
			float sheen=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
			col*=1.-wetness*(.22+.29*water);
			col+=mix(vec3(.095,.17,.235),vec3(.047,.053,.076),night)*wetness*sheen*(.25+water);
			rough=mix(rough,.36-.26*water,wetness);
		}
	}
	ALBEDO=mix(col,snow_tint,clamp(cover,0.,1.));
	ROUGHNESS=clamp(rough,.11,1.);
}
