extends "res://world/fort_fitout.gd"
## Both floors share one three-dimensional atrium. The openings in the
## deck correspond to the escalator cut-outs and the upper guard rails.
func build():
	for i in 2:
		level=i
		face(0,0)
		if i==0:
			tile(0,0,-59.5,170,119,Color("d9d2c5"))
			box(0,2.8,-55,76,5.6,1.97,BONE,true)
			box(-65,2.8,-62.8,40,5.6,3.58,BONE,true)
			# Entrance vestibules face the parking apron and the metro.
			lobby(49,0,0.)
			lobby(-85,-37.42,-PI*.5)
			for j in 5:
				face(-21+j*1.27,-70.55)
				var color=[Color("e6b523"),Color("714782"),Color("317ab2")][j%3]
				box(0,1.07,0,1.13,2.14,.8,color,true)
				box(0,1.56,.427,.88,.72,.13,INK)
				box(0,1.56,.51,.76,.51,.05,Color("73b4c2"),false,true)
				box(0,1.,.52,.68,.09,.25,CHROME)
		else:
			for side in [-1,1]:
				face(26*side,-17)
				block(0,0,16.1,4.16)
				# Rails alongside the well, and a return behind the lower end.
				for s in [-1,1]:
					window(0,.04,s*2.08,16.18,1.)
					box(0,1.07,s*2.08,16.3,.071,.081,CHROME)
					box(0,.08,s*2.08,16.3,.16,.109,CHROME)
					for j in 9: box(j*2.-8,.55,s*2.08,.041,1.,.07,CHROME)
				face(side*34.06,-17,PI*.5)
				window(0,.03,0,4.16,1.)
				box(0,1.07,0,4.18,.08,.09,CHROME)
			face(0,0)
			for r in [[0,-69.05,170,99.9],[0,-7.45,170,14.9],[0,-17,6.,4.2],[-15.5,-17,4.9,4.2],[15.5,-17,4.9,4.2],[-59.55,-17,50.9,4.2],[59.55,-17,50.9,4.2]]:
				var z=r[1]
				var depth=r[3]
				tile(r[0],0,z,r[2],depth,Color("dad5ca"))
				box(r[0],-.22,z,r[2],.43,depth,BONE)
			for side in [-1,1]:
				face(8.*side,-17)
				block(0,0,10.,4.2)
				for s in [-1,1]:
					window(0,.05,2.1*s,10.,1.)
					box(0,1.07,2.1*s,10.,.08,.086,CHROME)
					box(0,.05,2.1*s,10.,.1,.1,CHROME)
					box(0,-.19,2.1*s,10.,.38,.14,BONE)
					box(0,-.32,2.1*s,10.,.07,.17,LAMP,false,true)
					for j in 6: box(-5.+2.*j,.54,s*2.1,.052,1.,.046,CHROME)
				for end in [3.,13.]:
					face(side*end,-17,PI*.5)
					window(0,.05,0,4.2,1.)
					box(0,1.07,0,4.2,.08,.09,CHROME)
			food_court()
			skylight()
		face(0,0)
		for side in [-1,1]:
			box(85.1*side,2.91,-59.5,.2,5.82,119.,BONE)
		for z in [.1,-119.1]: box(0,2.91,z,170,5.82,.2,BONE)
		lighting()
		flush()
		shops()
	level=0
	for side in [-1,1]: escalators(side)
	flush()

func lobby(x,z,angle):
	face(x,z,angle)
	tile(0,.019,-2.1,8.8,4.1,Color("555259"),2)
	for s in [-1,1]:
		box(s*4.48,2.49,-2.03,.12,5.,4.,INK,true)
		for j in 5: box(s*4.385,2.13,-.32-j*.79,.035,4.2,.08,LAMP,false,true)
	for depth in [-.08,-4.]:
		for side in [-1,1]:
			var u=side*3.2
			window(u,0,depth,2.55,3.2)
			box(u,.115,depth,2.55,.2,.08,INK,true)
			for k in [-1,1]: box(u+k*1.24,1.66,depth,.09,3.31,.11,INK)
			box(u,1.39,depth,2.56,.22,.09,INK)
		box(0,3.26,depth,9.,.2,.21,INK)
		box(0,3.69,depth,8.92,.73,.17,Color("216951"))
	face(x,z,angle+PI)
	box(0,1.6,.25,8.9,3.2,.19,Color("8ba6b5"),false,true)
	for u in [-4.,-2.,0.,2.,4.]: box(u,1.59,.39,.08,3.19,.1,INK)
	for v in [.2,4.11]: word(0,3.68,v,"ВЫХОД    /    "+("МЕТРО" if x<0 else "ПАРКОВКА"),.32,7.8)
	face(x,z,angle)
	for s in [-1,1]:
		for j in 3: tile(s*1.42,.022,-4.72-j*.21,1.4,.058,INK,2)

func lighting():
	face(0,0)
	# Warm linear luminaires, flush bays and deep slatted channels.
	for z in [-21.85,-12.15,-68.2,-63.8]:
		var w=86 if z>-30 else 92
		box(2,5.35,z,w,.23,1.17,BONE)
		box(2,5.213,z,w,.044,.68,LAMP,false,true)
		for i in range(w*4):
			box(2.-w*.5+i*.25,5.16,z,.047,.11,.71,BRASS)
	for x in [-42.,-36.5,44.4,52.4]:
		if level==1 and x>50: continue
		box(x,5.39,-39,.62,.18,55.,BONE)
		box(x,5.28,-39,.18,.06,55.,LAMP,false,true)
	for j in 8:
		var z=-24-j*5.
		for x in [-39,48]:
			box(x,5.23,z,6.,.055,.086,LAMP,false,true)
	for x in [-58,-38,-14,0,14,38,49]:
		if level==1 and x==-58: continue
		face(x,-13.25)
		if absf(x)==38 or x==0:
			planter(0,0,1.95)
			bench(0,-1.36)
		elif x==49:
			face(52.6,-9.,.32)
			box(0,1.15,0,1.12,2.3,.19,BONE,true)
			box(0,1.28,.104,.89,1.56,.04,Color("f0f6fe"),false,true)
			word(0,1.89,.14,"FORT  /  0"+str(level+1),.09,.84,INK,15.)
			for j in 6:
				box(-.31+(j%3)*.27,1.25+(j/3)*.26,.14,.21,.23,.021,swatch(j))
	face(0,0)
	for z in [-20.99,-12.93]:
		tile(0,.021,z,86,1.55,Color("a39a92"))
	for x in [-43.3,-35.3,43.4,53.4]:
		tile(x,.021,-38.98,1.67,31.9,Color("a39a92"))
	for j in 6:
		var u=-31.5+j*12.5
		box(u,2.68,-64.,.49,5.38,.49,Color("c2b9a9"),true)
		box(u,.24,-64.,.56,.44,.56,INK)
		var v=-45.5+j*6.1
		if j%2==0: planter(-42,v,1.8)
	if level==0:
		for k in [-1,1]:
			face(48,-34,0 if k==1 else PI)
			wayfinding("Перекрёсток    вперёд     /     Этаж 2    справа" if k<0 else "Парковка    вперёд     /     Метро    справа")
		face(-40,-34,-PI*.5)
		wayfinding("Метро   вперёд   /   Кино   справа")
		face(-8,-66,-PI*.5)
		wayfinding("Метро   вперёд   /   Мои документы")
	else:
		face(2,-17,-PI*.5)
		wayfinding("Фудкорт    вперёд    /    Кино    слева")
		face(-2,-17,PI*.5)
		wayfinding("М.Видео    вперёд    /    Этаж 1    вниз")
		face(-40,-47,0)
		wayfinding("Мираж Синема   вперёд")
	face(0,0)

func wayfinding(s):
	box(0,3.43,0,4.71,.66,.17,INK)
	for side in [-1,1]: box(side*1.82,4.69,0,.034,1.97,.034,INK)
	word(0,3.43,.103,s,.235,4.39,LAMP)

func bench(x,z):
	for i in 4: cushion(x+(i-1.5)*.68,.533,z-.077)
	box(x,.46,z,2.85,.12,.66,WOOD,true)
	for u in [-1,1]: box(x+u,.24,z,.13,.47,.59,INK)
	for j in 6: box(x,.527,z-.27+j*.109,2.85,.012,.013,INK)
	shade(x,z,4.,1.62)

func planter(x,z,h):
	shade(x,z,2.5,2.5)
	var tree=h>2.6
	var r=.82 if tree else .44
	block(x,z,1.72*r,1.72*r)
	Models.limb(b,at(x,0,z),at(x,.61,z),r*.78,r,Color("515255"))
	Models.limb(b,at(x,.6,z),at(x,.63,z),r*.93,r*.93,Color("41342a"))
	var root=at(x,.6,z)
	var crown=at(x,h-.67,z)
	if tree: Models.limb(b,root,crown,.098,.06,Color("69543c"))
	for j in (18 if tree else 9):
		var axis=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var q=crown+axis*(.4+j%5*.19 if tree else .36)+Vector3.UP*(j%4*.14-.3)
		Models.limb(b,root.lerp(crown,.68),q,.042,.018,Color("695334"))
		for k in 8:
			var p=q+Vector3.UP*(k*.065)
			var u=axis.rotated(Vector3.UP,k*2.4)*(.35 if tree else .17)
			var end=p+u+Vector3.UP*(.26 if k%3 else -.13)
			var cross=u.cross(Vector3.UP)*.42
			b.kind=Vector2(4,0)
			b.tint=Color("4c6834").lerp(Color("97a15d"),(j+k)%5*.18)
			b.quad(p,(p+end)*.5+cross,end,(p+end)*.5-cross,Vector3.UP)

func food_court():
	face(0,0)
	tile(59,.019,-43,31,40,Color("dfd4bf"))
	for i in 5:
		var x=46+i*6.6
		box(x,5.52,-42,.57,.9,50.,Color("535253"))
		for j in 7:
			var z=-62.+j*6.45
			box(x,4.69,z,.078,1.4,.078,INK)
			Models.limb(b,at(x,3.88,z),at(x,4.21,z),.43,.12,INK)
			box(x,3.85,z,.47,.052,.47,LAMP,false,true)
	for i in 7:
		var z=-63+i*6.6
		box(59,5.09,z,32.,.59,.58,Color("716c64"))
		box(59,4.92,z+.45,32.,.11,.11,INK)
		for x in [47.,55.,61.,68.]:
			if (x==47 and i in [0,1]) or (x==68 and i==6): continue
			if (i+int(x))%7==2:
				planter(x,z,3.76)
				continue
			var high=(i%3==2)
			var y=1.07 if high else .78
			if not high and i in [1,4,6]:
				for s in [-1,1]:
					var seat=[Vector2(x-.61,z+s*.84),PI if s<0 else 0.]
					if x in [55.,61.]: hall.seats.push_front(seat)
					else: hall.seats.append(seat)
					Models.limb(b,at(x-.67,.852,z+s*.286),at(x-.67,1.019,z+s*.286),.047,.065,Color("567e7a"))
					Models.limb(b,at(x-.67,1.019,z+s*.286),at(x-.67,1.04,z+s*.286),.068,.063,BONE)
			block(x,z,2.43,2.61)
			shade(x,z,4.,3.97)
			box(x,y,z,2.25,.085,.95,WOOD if high else BONE)
			for u in [-.72,.72]: box(x+u,y*.5,z,.12,y,.71,INK)
			for s in [-1,1]:
				for u in [-.61,.61]:
					var cy=y-.33
					cushion(x+u,cy+.0415,z+s*.798,PI if s<0 else 0.)
					box(x+u,cy,z+s*.84,.49,.083,.45,swatch(i))
					box(x+u,cy+.19,z+s*1.04,.49,.37,.08,swatch(i))
					for a in [-1,1]:
						for t in [-1,1]:
							box(x+u+a*.174,cy*.5,z+s*.84+t*.138,.039,cy,.039,INK)
			if i%2:
				box(x-.62,y+.072,z,.49,.04,.36,INK)
				Models.limb(b,at(x-.73,y+.1,z),at(x-.73,y+.31,z),.058,.081,Color("c73b26"))
				Models.limb(b,at(x-.52,y+.1,z),at(x-.52,y+.17,z),.11,.074,WOOD)
			box(x,y+.15,z,.165,.22,.091,INK)
	# Continuous rib arches above the long tables.
	for i in 6:
		for j in 12:
			var a=j*PI/12.
			var d=(j+1)*PI/12.
			Models.limb(b,at(61+cos(a)*2.,2.+sin(a)*2.,-50+i*1.1),at(61+cos(d)*2.,2.+sin(d)*2.,-50+i*1.1),.044,.044,INK)
		for s in [-1,1]: box(61+s*2,1.,-50+i*1.1,.079,2.,.079,INK,true)

func skylight():
	face(0,0)
	box(0,5.82,-71.5,170,.24,95.,Color("353439"))
	box(0,5.82,-5,170,.24,10.,BONE)
	for side in [-1,1]:
		box(side*65,5.82,-17,40,.24,14.,BONE)
		var a=at(-45,5.92,-17.+side*7.)
		var p=at(-45,8.4,-17.)
		var u=Vector3.RIGHT*90
		b.tint=Color("d4e8fa")
		b.kind=Vector2(6,0)
		b.quad(a,p,p+u,a+u,Vector3.DOWN)
		for j in 5:
			var v=a.lerp(p,j*.25)
			b.box(v+u*.5,Vector3(90,.12,.094),CHROME)
		for i in 31:
			var r=Vector3.RIGHT*3.*i
			Models.limb(b,a+r,p+r,.076,.076,BONE)
			if i%3==0:
				Models.limb(b,a+r,p+r-Vector3.UP*2.5,.061,.061,CHROME)
				Models.limb(b,p+r-Vector3.UP*2.5,a+r+Vector3.RIGHT*3.,.047,.047,CHROME)
		# End gables close the triangular gap at either end.
		for x in [-45.,45.]:
			b.kind=Vector2(4,0)
			b.tint=BONE
			b.tri(at(x,5.7,-17+7*side),at(x,8.4,-17),at(x,5.7,-17))

func escalators(side):
	var x=34.*side
	face(0,0)
	block(26*side,-17,16.,4.16)
	# Steps are instanced. Their phase is shared with the passenger controller.
	for s in [-1,1]:
		var z=-17.+s*1.02
		for j in 40:
			var t=(j+.5)/40.
			box(x-side*t*16.,6.*t-.5,z,.416,.89,1.94,CHROME)
		for edge in [-.9,.9]:
			var start=at(x,0,z+edge)
			var end=at(18.*side,6,z+edge)
			var dy=Vector3.UP*.96
			glass.kind=Vector2(1,0)
			glass.quad(start,end,end+dy,start+dy,Vector3.BACK)
			for y in [.1,.97]:
				Models.limb(b,start+Vector3.UP*y,end+Vector3.UP*y,.059,.059,INK if y>.5 else BRASS)
			for t in [0.,1.]:
				var top=start.lerp(end,t)+dy
				Models.limb(b,top,top-dy,.069,.069,INK)
		var step=Batch.new()
		step.box(Vector3(0,-.083,0),Vector3(.405,.177,1.73),Color("56585b"))
		step.box(Vector3(side*.17,.012,0),Vector3(.045,.021,1.73),Color("edb927"),0.,true)
		for j in 9: step.box(Vector3(0,.01,(j-4)*.175),Vector3(.38,.013,.025),CHROME)
		var poses=[]
		for i in 40: poses.append(Transform3D(Basis.IDENTITY,Vector3(x-side*i*.4,i*.15,z)))
		var node=Models.instances(hall,step.mesh(material),poses)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Sweep of the unmodified 40 steps, including wrap at both landings.
		# A fixed conservative box avoids recalculating bounds when animating.
		node.multimesh.custom_aabb=AABB(Vector3(minf(18.*side,x)-.21,-.18,z-.88),Vector3(16.42,6.22,1.76))
		var buffer:=PackedFloat32Array()
		buffer.resize(40*12)
		for i in 40:
			buffer[i*12]=1.
			buffer[i*12+5]=1.
			buffer[i*12+10]=1.
			buffer[i*12+11]=z
		hall.belts.append([node.multimesh,side,s,z,buffer])
	for top in [0,1]:
		level=top
		face((18. if top else 34.)*side,-17,(1.-2.*top)*side*PI*.5)
		tile(0,.023,.78,4.01,1.56,CHROME,2)
		for lane in [-1,1]:
			var u=-lane*1.02*side
			var c=Color("389366") if lane==1 else Color("c9493a")
			box(u,.034,.82,1.38,.02,.69,c)
			for j in [-1,1]: b.box(at(u+j*.167,.051,.8),Vector3(.47,.017,.1),BONE,turn-lane*j*.61,true)
		box(0,3.22,1.64,3.61,.56,.14,INK)
		word(0,3.22,1.726,"02   /      Фудкорт" if top==0 else "01   /      Выход",.24,3.24)
		for s in [-1,1]: box(1.47*s,4.46,1.64,.032,2.1,.032,INK)
	level=0
