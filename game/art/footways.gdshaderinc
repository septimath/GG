// Kerb and paving UV.x runs in metres along the kerb. UV.y crosses
// the course. Use explicit pavement-local joints, world-space aggregates.
		if(kind>36.5 && kind<39.5){
			if(kind<37.5){
				float aa=clamp(fwidth(UV.x),.003,.45);
				float block=1.-smoothstep(.488-aa,.488+aa,abs(fract(UV.x)-.5));
				float fleck=concrete?texture(concrete_diff,uv*.8).g:.45;
				col*=.72+.43*fleck+.11*hash(vec2(floor(UV.x),0.));
				col*=.69+.31*block;
				rough=.82;
			}else if(kind<38.5){
				if(UV2.y>.5){
					vec2 asphalt_uv=uv*.28;
					if(asphalt){
						col=texture(asphalt_diff,asphalt_uv).rgb*.94;
						rough=texture(asphalt_rough,asphalt_uv).r;
						NORMAL_MAP=texture(asphalt_nor_gl,asphalt_uv).rgb;
						NORMAL_MAP_DEPTH=.27;
					}
				}else{
					vec2 courses=UV*vec2(1.65,5.);
					vec2 aa=clamp(fwidth(courses)*.64,vec2(.004),vec2(.35));
					courses.x+=.5*mod(floor(courses.y),2.);
					float slab=inset(fract(courses)-.5,vec2(.493,.486),aa);
					float tone=hash(floor(courses));
					float band=step(4.,floor(courses.y));
					float detail=1.-smoothstep(.18,.35,max(aa.x,aa.y));
					col*=mix(.97,(.69+.31*slab)*(.91+.17*tone),detail)*(1.-.22*band);
					if(concrete){
						col*=.63+.81*texture(concrete_diff,uv*.32).g;
						rough=texture(concrete_rough,uv*.32).r;
					}
				}
				col*=.72+.28*smoothstep(0.,.05,UV.y);
			}else{
				float teeth=UV.x*13.;
				float aa=clamp(fwidth(teeth)*.65,.01,.32);
				float slot=1.-smoothstep(.33-aa,.33+aa,abs(fract(teeth)-.5));
				float frame=inset(UV-.5,vec2(.47,.37),vec2(.013,.043));
				col*=1.-.87*frame*slot;
				METALLIC=.42;
				rough=.53;
			}
		}
