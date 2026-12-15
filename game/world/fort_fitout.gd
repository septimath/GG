extends RefCounted
## Shop-local coordinates: customer looks along -Z. The same transforms
## place the glass, fixtures, door records and collision rectangles.
const Directory=preload("res://world/fort_directory.gd")
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const HEIGHT=6.
const INK=Color("292a2f")
const BONE=Color("eee9e1")
const BRASS=Color("b69968")
const WOOD=Color("c39162")
const CHROME=Color("adafb5")
const LAMP=Color("fff3ce")
const FABRIC=["344665","a54842","e9d3b5","60877e","30333c","c68948","c5d3e3","834953","ede6d8"]
var hall
var level=0
var b=Batch.new()
var glass=Batch.new()
var origin=Vector3.ZERO
var turn=0.
var right=Vector3.RIGHT
var out=Vector3.BACK
var seed_=0
var material=ShaderMaterial.new()
var transparent=ShaderMaterial.new()

func _init(root):
	hall=root
	material.shader=preload("res://art/fort_inside.gdshader")
	transparent.shader=preload("res://art/fort_glazing.gdshader")
	hall.finish_material=material

func face(x,z,angle=0.):
	origin=Vector3(x,level*HEIGHT,z)
	turn=angle
	right=Vector3.RIGHT.rotated(Vector3.UP,angle)
	out=Vector3.BACK.rotated(Vector3.UP,angle)

func at(x,y,z):
	return origin+right*x+Vector3.UP*y+out*z

func cushion(x:float,y:float,z:float,facing:=0.):
	var pos:Vector3=at(x,y,z)
	hall.cushions[level].append(Vector4(pos.x,pos.y-level*HEIGHT,pos.z,turn+facing))

func block(x,z,w,d):
	var c=at(x,0,z)
	var size=Vector2(w,d) if absf(right.x)>.5 else Vector2(d,w)
	hall.register(level,Rect2(Vector2(c.x,c.z)-size*.5,size))

func box(x,y,z,w,h,d,col,solid=false,lit=false):
	b.box(at(x,y,z),Vector3(w,h,d),col,turn,lit)
	if solid: block(x,z,w,d)

func tile(x,y,z,w,d,col,k=1):
	b.kind=Vector2(k,0)
	b.tint=col
	b.quad(at(x-w/2.,y,z-d/2.),at(x+w/2.,y,z-d/2.),at(x+w/2.,y,z+d/2.),at(x-w/2.,y,z+d/2.),Vector3.UP)

func shade(x,z,w,d):
	glass.kind=Vector2.ZERO
	glass.quad(at(x-w/2.,.033,z-d/2.),at(x+w/2.,.033,z-d/2.),at(x+w/2.,.033,z+d/2.),at(x-w/2.,.033,z+d/2.),Vector3.UP)

func window(x,y,z,w,h):
	glass.kind=Vector2(1,0)
	glass.quad(at(x+w/2.,y,z),at(x-w/2.,y,z),at(x-w/2.,y+h,z),at(x+w/2.,y+h,z),out)

func word(x,y,z,s,h,width,col=Color.WHITE,distance=45.):
	var label=Label3D.new()
	label.text=s
	label.pixel_size=minf(h/56.,width/(maxi(1,s.length())*41.))
	label.font_size=64
	label.outline_size=0
	label.position=at(x,y,z)
	label.rotation.y=turn
	label.modulate=col
	label.visibility_range_end=distance
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(label)

func flush():
	for pair in [[b,material],[glass,transparent]]:
		var mesh=pair[0].attach(hall,pair[1])
		if mesh: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b=Batch.new()
	glass=Batch.new()

func swatch(i):
	return Color(FABRIC[(i+seed_)%FABRIC.size()])

func mannequin(x,z,col):
	var p=at(x,.16,z)
	Models.limb(b,p+Vector3.UP*.77,p+Vector3.UP*1.33,.146,.203,col)
	Models.limb(b,p+Vector3.UP*1.36,p+Vector3.UP*1.64,.084,.113,BONE)
	for s in [-1,1]:
		var hip=p+right*s*.086+Vector3.UP*.83
		Models.limb(b,hip,hip-Vector3.UP*.82+out*s*.11,.093,.044,INK)
		var shoulder=p+right*s*.18+Vector3.UP*1.29
		Models.limb(b,shoulder,shoulder-Vector3.UP*.52+right*s*.072,.069,.038,col)

func rail(x,z,wide):
	for side in [-1,1]:
		box(x+side*wide*.5,.78,z,.038,1.55,.04,INK)
		box(x+side*wide*.5,.052,z,.09,.08,.62,INK)
	box(x,1.54,z,wide,.045,.044,BRASS)
	for i in 10:
		var u=x+wide*(i-4.5)*.09
		box(u,1.45,z,.018,.15,.03,CHROME)
		box(u,1.02,z,.098,.77+(i/4)*.08,.35,swatch(i/3))
		box(u,1.19,z,.112,.25,.52,swatch(i/3))
	block(x,z,wide,.6)
	shade(x,z,wide+1,1.3)

func display_case(x,z,width,kind):
	var high=kind in ["books","grocery","beauty","bags","home","toys"]
	var tiers=4 if high else 1
	var base=.24 if high else .84
	box(x,base*.5,z,width,base,.74,WOOD if kind in ["books","grocery","home"] else BONE,true)
	shade(x,z,width+1.2,1.7)
	if high: box(x,1.03,z-.29,width,1.93,.17,INK.lightened(.14))
	if kind=="gold":
		window(x,.86,z+.38,width,.34)
		box(x,1.22,z,width,.04,.78,BRASS)
	if kind=="service" or kind=="office":
		box(x,1.12,z,.55,.37,.066,INK)
		box(x,1.12,z+.04,.47,.31,.02,Color("548cb3"),false,true)
		box(x,.93,z,.062,.22,.08,CHROME)
		return
	for i in tiers:
		var y=base+i*.42
		box(x,y,z,width+.05,.054,.78,BRASS if kind=="gold" else CHROME)
		box(x,y-.025,z+.397,width,.023,.017,LAMP,false,true)
		var n=7 if kind in ["books","beauty","grocery"] else 4
		var w=width/n
		for j in n:
			var u=x+(j-(n-1)*.5)*w
			var col=swatch(i*2+j)
			var h=.15+.045*((j*3+i+seed_)%4)
			match kind:
				"tech":
					box(u,y+.10,z,w*.70,.15,.06,INK)
					box(u,y+.11,z+.037,w*.56,.115,.018,col,false,true)
				"gold":
					box(u,y+.085,z,w*.64,.103,.27,INK)
					Models.limb(b,at(u,y+.13,z),at(u,y+.18,z),.063,.048,Color("edc467"))
				"bags":
					box(u,y+.103,z,w*.75,.136,.25,col)
					box(u,y+.21,z-.04,w*.42,.1,.045,INK)
				"beauty","home":
					box(u,y+.025+h*.43,z,w*.61,h*.86,.126,col)
					box(u,y+.045+h*.86,z,.068,.073,.074,BRASS)
				_:
					box(u,y+.03+h*.5,z,w*.86,h,.23,col)
					box(u,y+.092,z+.12,w*.61,.035,.018,BONE)

func kitchen(w,d,col,kind):
	var clerk=at(.18,0,-2.02)
	var station=[Vector2(clerk.x,clerk.z),level,turn+PI]
	if level and w>5.: hall.counters.push_front(station)
	else: hall.counters.append(station)
	var length=w*.77
	box(0,.53,-1.05,length,1.06,.89,WOOD,true)
	box(0,1.08,-1.05,length+.1,.083,.96,INK)
	box(0,.1,-.58,length,.075,.036,LAMP,false,true)
	for j in range(ceili(length/.21)):
		box(-length*.5+j*.21,.57,-.59,.033,.83,.045,WOOD.darkened(.29))
	for side in [-1,1]:
		box(length*side*.28,1.26,-1,.38,.31,.12,INK)
		box(length*side*.28,1.26,-.93,.33,.24,.026,Color("84b4c5"),false,true)
	for j in 3:
		var u=(j-1)*length*.326
		box(u,2.84,-1.41,length*.312,.9,.12,INK)
		box(u,2.84,-1.34,length*.295,.81,.035,col.lightened(.14),false,true)
		for i in 3:
			box(u+length*.047,3.08-.153*i,-1.304,length*(.141-.02*i),.04,.025,BONE)
		Models.limb(b,at(u-length*.077,2.82,-1.31),at(u-length*.077,2.82,-1.27),.204,.2,swatch(j+2))
	for i in 6:
		var u=(i-2.5)*.137
		Models.limb(b,at(u,1.13,-.91),at(u,1.35,-.91),.041,.063,BONE if i%2 else col)
	box(0,1.18,-d+.63,w-.6,2.36,1.,CHROME,true)
	if kind=="cafe":
		window(0,1.14,-.61,length*.51,.38)
		for i in 5: box((i-2)*.14,1.16,-.72,.11,.09,.14,WOOD)

func cinema(w,d):
	var lobby=10.
	tile(0,.016,-d*.5,w-.3,d-.3,Color("4e3847"),2)
	for i in 7:
		var u=w*(i-3)/7.
		box(u,2.44,-lobby,w/7.-3.,4.88,.24,Color("341e2a"),true)
		for s in [-1,1]:
			box(u+s*2.1,2.46,-lobby+.23,.084,4.67,.12,Color("e54655"),false,true)
		word(u,3.61,-lobby+.2,"ЗАЛ  %02d"%(i+1),.65,5.)
		box(u,2.65,-d+1.,w/7.-2.,4.46,.25,Color("879eb0"),true,true)
		for row in 6:
			for seat in 6:
				var x=u+(seat-2.5)*1.17
				var z=-lobby-6.-row*3.45
				cushion(x,.65,z-.067)
				box(x,.38,z,.84,.54,.85,Color("892c44"))
				box(x,.84,z+.34,.86,.99,.22,Color("652139"))
			block(u,-lobby-6.-row*3.45,6.8,.92)
		for s in [-1,1]:
			box(u+3.31*s,1.65,-lobby+.22,1.4,2.14,.11,swatch(i+int(s)),false,true)
			for j in 4: box(u+3.31*s,1.04+j*.15,-lobby+.3,1.-j*.14,.065,.03,BONE)
		if i!=6: box(u+w/14.,2.6,-(lobby+d)*.5,.18,5.2,d-lobby,INK,true)
	for i in 5: display_case((i-2)*3.7,-4,2.6,"service")

func shop(x,z,angle,w,d,row):
	face(x,z,angle)
	var title=row[0]
	var kind=row[1]
	var col=Color(row[2])
	seed_=absi(hash(title))
	var door=minf(w-.39,clampf(w*.42,2.24,7.2))
	if kind in ["cinema","grocery","office","play","food","cafe"]: door=w-.44
	var bright=col.get_luminance()>.63
	var trim=BRASS if seed_%3 else CHROME
	var wall=Color("4d4750") if kind=="cinema" else BONE.darkened(.04*(seed_%4))
	hall.units.append([title,level,at(0,0,.78),at(0,0,.46 if kind in ["cafe","food"] else -.75),kind])
	tile(0,.012,-d*.5,w-.12,d-.1,Color("dbbd98") if kind in ["wear","sport","books","home"] else Color("c6c4bf"),2)
	box(0,2.86,-d+.085,w,5.71,.17,wall,true)
	for side in [-1,1]:
		var edge=(w*.5-.061)*side
		if (title=="LABBRA" and side==-1) or (title=="SAMSUNG" and side==-1) or (title=="Оптик Сити" and side==-1):
			var saved=turn
			var start=origin
			var corner=at(edge,0,-d*.5)
			face(corner.x,corner.z,saved+PI*.5*side)
			window(0,.04,0,d,3.42)
			box(0,.07,0,d,.14,.13,trim,true)
			box(0,4.64,0,d,2.38,.17,wall)
			box(0,3.93,0,d,.92,.27,col)
			for j in range(1,5): box((j-2.5)*d*.25,1.76,0,.055,3.51,.08,trim)
			word(0,3.93,.17,title,.57,d-.78,INK if bright else Color.WHITE)
			face(start.x,start.z,saved)
		else: box(edge,2.86,-d*.5,.122,5.72,d,wall,true)
		box((w*.5-.11)*side,2.2,0,.19,4.42,.31,trim,true)
		var l=(w-door)*.5-.13
		if l>.18:
			var u=side*(door*.5+l*.5)
			window(u,0,.027,l,3.64)
			box(u,.067,0,l,.13,.09,trim,true)
			box(side*door*.5,1.8,0,.048,3.6,.08,trim)
			if l>1.08:
				box(u,.082,-1.,minf(3.,l-.14),.16,1.39,wall,true)
				if kind in ["wear","sport"]:
					mannequin(u,-1.,swatch(int(side)))
					if l>3.: mannequin(u+side*.82,-1.28,swatch(4))
				else: display_case(u,-1.36,minf(l-.2,2.8),kind)
	box(0,4.98,0,w-.02,1.52,.25,wall)
	box(0,3.93,.07,w-.18,.92,.32,col)
	box(0,3.451,.13,w-.24,.039,.14,LAMP,false,true)
	word(0,3.936,.25,title,.59,w-.46,INK if bright else Color.WHITE,62.)
	box(0,4.47,-d*.5,w-.24,.1,d-.36,wall)
	for s in [-1,1]:
		box(w*.29*s,4.38,-d*.5,.092,.06,d-.52,LAMP,false,true)
	if kind in ["food","cafe"]:
		kitchen(w,d,col,kind)
		return
	if kind=="cinema":
		cinema(w,d)
		return
	if kind=="play":
		for i in 9:
			var u=(i-4)*2.6
			box(u,.38,-5.,2.1,.76,2.4,swatch(i),true)
			Models.limb(b,at(u,.78,-5.),at(u,1.42,-5.),.46,.19,swatch(i+2))
		return
	var rack=kind in ["wear","sport"]
	var rows=clampi(floori(d/4.),1,5)
	var columns=clampi(floori(w/4.),1,6)
	for j in rows:
		var v=-d+1.2+j*(d-4.)/rows
		for i in columns:
			var u=w*((i+.5)/columns-.5)
			if j>0 and absf(u)<1.6: continue
			var length=minf(w/columns-.83,3.04)
			if rack: rail(u,v,length)
			else: display_case(u,v,length,kind)
	if d>6. and w>5.1:
		display_case(w*.27,-3.23,1.63,"service")
	if kind=="tech" and w>=7.:
		for i in 3:
			box((i-1)*2.,2.6,-d+.21,1.89,1.14,.1,INK)
			box((i-1)*2.,2.6,-d+.28,1.77,1.,.06,swatch(i),false,true)

func shops():
	for row in [Directory.GROUND,Directory.UPPER][level]:
		var angle={"S":0.,"N":PI,"E":PI*.5,"W":-PI*.5}[row[0]]
		var total=0.
		for unit in row[5]: total+=unit[3]
		var cursor=row[2]
		for unit in row[5]:
			var width=(row[3]-row[2])*unit[3]/total
			var mid=cursor+width*.5
			var horizontal=row[0] in ["S","N"]
			shop(mid if horizontal else row[1],row[1] if horizontal else mid,angle,width,row[4],unit)
			cursor+=width
		flush()
	for row in Directory.ISLANDS:
		if row[0]!=level: continue
		face(row[1],row[2])
		hall.units.append([row[3],level,at(0,0,1.53),at(0,0,1.28),"island"])
		seed_=absi(hash(row[3]))
		box(0,.077,0,3.5,.15,1.64,LAMP,true,true)
		for s in [0.,PI]:
			face(row[1],row[2],s)
			display_case(0,.38,3.26,"gold" if row[4] in ["gold","food","cafe"] else "tech")
			word(0,.47,.79,row[3],.24,3.14,INK,21.)
		shade(0,0,4.6,2.4)
	flush()
