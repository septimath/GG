extends RefCounted
## Street-level kit for the apartment blocks that don't have a custom facade.
## The doorway bays use the same six-column spacing as the facade material.
const INK=Color("37414a")
const TRIM=Color("b9bbb7")
const MILK=Color("e4dfca")
const STEEL=Color("9099a6")
const TONES=["344b57","545753","3f625c","624e45"]

static func detail(b,a,d,normal,base,h,bays,seed_,source):
	var yaw=atan2(normal.x,normal.z)
	var x=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var up=Vector3.UP
	var paint=Color(TONES[seed_%4])
	var lateral=1. if x.dot(d-a)>0. else -1.
	for i in range(0,bays,6):
		var p=a.lerp(d,(i+.5)/bays)
		var floor_y=source.altitude(Vector2(p.x,p.z))
		if absf(base-floor_y)>1.08: continue
		p.y=floor_y+.055
		# Door with a narrow side light, keypad, call button and grab bar.
		b.box(p+up*1.26+normal*.06,Vector3(2.17,2.55,.17),TRIM,yaw)
		b.box(p+up*1.19+normal*.16,Vector3(1.87,2.32,.10),INK,yaw)
		b.box(p+up*1.19+normal*.218-x*.29,Vector3(1.15,2.23,.04),paint,yaw)
		b.box(p+up*1.38+normal*.22+x*.59,Vector3(.42,1.62,.045),Color("607987"),yaw)
		b.box(p+up*1.2+normal*.28+x*.145,Vector3(.043,.51,.071),STEEL,yaw)
		b.box(p+up*1.37+normal*.242+x*.945,Vector3(.165,.32,.065),INK,yaw)
		b.box(p+up*1.45+normal*.277+x*.945,Vector3(.11,.039,.012),Color("61cfaf"),yaw,true)
		b.box(p+up*.072+normal*.62,Vector3(2.43,.14,1.24),STEEL,yaw)
		b.box(p+up*2.59+normal*.79,Vector3(2.87,.17,1.63),INK,yaw)
		b.box(p+up*2.69+normal*.79,Vector3(2.91,.063,1.7),TRIM,yaw)
		b.box(p+up*2.49+normal*.72,Vector3(.94,.042,.17),MILK,yaw,true)
		for sign_ in [-1.,1.]:
			for z in [.37,1.07]:
				b.box(p+x*1.13*sign_+up*.54+normal*z,Vector3(.04,.88,.043),STEEL,yaw)
			b.box(p+x*1.13*sign_+up*.98+normal*.74,Vector3(.058,.066,1.03),STEEL,yaw)
		if i+2>=bays: continue
		var rain=p+x*1.73*lateral+normal*.124
		var height=h+base-p.y
		b.box(rain+up*height*.5,Vector3(.121,height,.117),STEEL,yaw)
		for j in range(1,ceili(height),6):
			b.box(rain+up*j,Vector3(.151,.054,.152),INK,yaw)
		for j in range(1+seed_%3,mini(12,floori(h/3.05)),4):
			var ac=a.lerp(d,(i+2.52)/bays)+normal*.24
			ac.y=base+j*3.05+.43
			b.box(ac,Vector3(.86,.59,.4),MILK,yaw)
			b.box(ac+normal*.213-x*.11,Vector3(.48,.45,.033),INK,yaw)
			for slat in 6:
				b.box(ac+normal*.239-x*.11+up*(slat*.068-.174),Vector3(.5,.027,.02),TRIM,yaw)
