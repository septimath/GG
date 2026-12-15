extends MeshInstance3D
## Single-draw, eleven-cell ram-air canopy. Origin at the risers so the
## suspension lines stay attached during inflation, pitch and bank.
const Batch=preload("res://world/batch.gd")
const CELLS=11
const RIBS=CELLS*4
const CHORD=9
const HEIGHT=4.34
const HALF=3.87
const PRIMARY=Color("e34a28")
const ACCENT=Color("ffae36")
const PEARL=Color("fff3d9")
const MIDNIGHT=Color("193449")

static func airfoil(i:int,j:int,top:bool)->Vector3:
	var x:=i*2./RIBS-1.
	var t:=j/float(CHORD)
	var u:=(1.-cos(PI*t))*.5
	var arc:=1.-x*x
	var bulge:=sin(i*PI/4.)
	var quilt:=absf(bulge)*(.38+.62*sin(PI*u))
	var y:=HEIGHT-.99*x*x+.14*sin(u*PI)+.09*u
	var thickness:=(.98+.34*arc)*(.115*(1.-u)+.24*sin(PI*pow(u,.78)))+.014
	var z:=(u-.46)*(2.45+.46*arc)+.34*x*x
	return Vector3(x*HALF,y+(thickness+quilt*.078 if top else -quilt*.046),z)

static func panel(b,a:Vector3,c:Vector3,d:Vector3,e:Vector3,color:Color):
	b.tint=color
	b.quad(a,c,d,e,(e-a).cross(c-a).normalized())

static func ribbon(b,p:Vector3,q:Vector3,r:float,tint:Color):
	var v:Vector3=p.direction_to(q)
	var dx:=v.cross(Vector3.BACK).normalized()*r
	var dz:=v.cross(dx)
	panel(b,p-dx,p+dx,q+dx,q-dx,tint)
	panel(b,p-dz,p+dz,q+dz,q-dz,tint)

static func fabric(material)->ArrayMesh:
	var b=Batch.new()
	for i in RIBS:
		var k:=absi(floori(i/4.)-5)
		for j in CHORD:
			var base:=PEARL if k==3 else (MIDNIGHT if k==5 else (ACCENT if k==4 else PRIMARY))
			if j==7 or (j==6 and k==0): base=MIDNIGHT
			if j==8: base=ACCENT
			if j==2+mini(k,2) and k<3: base=PEARL
			if i%4==0: base=base.darkened(.078)
			panel(b,airfoil(i,j,true),airfoil(i+1,j,true),airfoil(i+1,j+1,true),airfoil(i,j+1,true),base)
			panel(b,airfoil(i,j+1,false),airfoil(i+1,j+1,false),airfoil(i+1,j,false),airfoil(i,j,false),base.darkened(.13))
		# Recessed inlets, rib walls, and the sewn trailing edge.
		panel(b,airfoil(i,0,false),airfoil(i+1,0,false),airfoil(i+1,1,true),airfoil(i,1,true),MIDNIGHT)
		panel(b,airfoil(i,CHORD,true),airfoil(i+1,CHORD,true),airfoil(i+1,CHORD,false),airfoil(i,CHORD,false),ACCENT)
	for i in range(0,RIBS+1,4):
		for j in CHORD:
			panel(b,airfoil(i,j,false),airfoil(i,j,true),airfoil(i,j+1,true),airfoil(i,j+1,false),PRIMARY if i in [0,RIBS] else MIDNIGHT)
		var sign_:=signf(i-22.)
		var anchor:=Vector3(.167*sign_,0.,.026)
		for j in [1,6]:
			var split:=Vector3(.42*sign_,1.22,-.084 if j==1 else .116)
			ribbon(b,split,airfoil(i,j,false),.0095,PEARL.lerp(MIDNIGHT,.48))
			if i in [0,RIBS]:
				var grip:=Vector3(.287*sign_,.528,-.098)
				ribbon(b,anchor,grip,.032,MIDNIGHT)
				ribbon(b,grip,split,.016,Color("606979"))
				ribbon(b,grip-Vector3.UP*.06,grip+Vector3.UP*.064,.043,ACCENT)
	return b.mesh(material)

static func equip(parent:Node3D,material)->MeshInstance3D:
	var existing=parent.get_node_or_null("Canopy")
	if existing: return existing
	var item=MeshInstance3D.new()
	item.name="Canopy"
	item.mesh=fabric(material)
	parent.add_child(item)
	return item

static func deploy(item:MeshInstance3D,feet:Vector3,yaw:float,inflation:float,bank:float,age:float):
	item.visible=inflation>.01
	if not item.visible: return
	var s:=maxf(.033,inflation)
	var height:=minf(1.,s*1.52)
	item.position=feet+Vector3.UP*1.333
	item.basis=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,bank*.17+.016*sin(age*1.8))*Basis(Vector3.RIGHT,.05*sin(age*2.1)+.27*(1.-s))*Basis.from_scale(Vector3(s,height,s))
