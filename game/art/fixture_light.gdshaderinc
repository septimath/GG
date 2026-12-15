// Shared by opaque city batches and the short instanced fixture variant.
		if(kind>4.5 && kind<5.5) EMISSION=col*night*2.2;
		if(kind>5.5 && kind<6.5){
			rough=.11;
			METALLIC=.45;
			col*=vec3(.66,.84,.99);
		}
		if(kind>6.5 && kind<7.5) {
			vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			col*=.76+texture(grass_diff,(wp.xy+wp.zy*.65)*.9).g*.53;
			rough=.88;
		}
		if(kind>8.5 && kind<9.5){
			vec2 t=vec2(UV.x,(pos.y+.91)/1.78);
			vec2 aa=clamp(fwidth(t)*.7,vec2(.004),vec2(.3));
			float pane=inset(fract(t)-.5,vec2(.477),aa);
			float seed=hash(floor(t));
			vec3 refl=reflect(-VIEW,NORMAL);
			float y=(INV_VIEW_MATRIX*vec4(refl,0.)).y;
			float reflection=sin(refl.x*17.+refl.z*12.)*.05;
			y+=reflection;
			vec3 glazing=mix(vec3(.067,.119,.154),vec3(.39,.56,.64),smoothstep(-.12,.37,y));
			col=mix(vec3(.115,.149,.18),glazing*(.69+.29*seed),pane);
			rough=mix(.5,.15,pane);
			METALLIC=.24;
			EMISSION=vec3(1.,.69,.36)*pane*(.04+.58*night)*seed;
		}
		if(kind>10.5 && kind<11.5){
			float phase=UV2.y>2.5 ? secondary_phase+3. : signal_phase;
			float lit=1.-step(.45,abs(phase-UV2.y));
			float lens=1.-smoothstep(.43,.51,length(UV-.5));
			col=mix(vec3(.05),col*(.21+.79*lit),lens);
			EMISSION=col*lit*lens*2.1;
		}
