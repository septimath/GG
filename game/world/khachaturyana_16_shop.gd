extends RefCounted
## Separate low north end of the no.16 shop row; not the resident slab.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,3)
const KEY="-1017.3,984.2"
const RING=[-1017.3,984.2,-1023.7,980.5,-1026.4,984.8,-1035.7,979.2,-1039.4,984.8,-1023.7,994.6]
const H=3.72
const BLUE=Color("758b9b")
const BASE=Color("4a5d69")
const LIGHT=Color("acb7bc")
const STEEL=Color("657684")
const WHITE=Color("e3e4d7")
const GREEN=Color("609544")
const RED=Color("9b404a")
const DARK=Color("3d4549")
const PANE=Color("687879")

static func matches(p)->bool:
	if p[0]!=5. or p[1]!=0 or p[3].size()!=1 or p[3][0]!=6 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func face(b,p:Vector2,q:Vector2,base:float,bottom:float,edge:int,letters,distant:bool,wall:Color):
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var m:=(p+q)*.5
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
	var w:=p.distance_to(q)
	var low:=bottom-base
	f.panel(0.,(H+low)*.5,0.,w,H-low,wall)
	f.panel(0.,(.46+low)*.5,.018,w,.46-low,BASE)
	f.box(0.,H-.028,.045,w+.041,.047,.155,STEEL.darkened(.12))
	if not distant:
		for j in range(1,ceili(w/1.09)):
			var x:=(float(j)/ceili(w/1.09)-.5)*w
			f.panel(x,3.239,.019,.024,.86,BASE.lightened(.045))
			f.panel(x,1.421,.019,.024,1.83,BASE.lightened(.08))
		f.panel(0.,3.26,.021,w,.021,BASE.lightened(.12))
	if edge==4:
		f.box(0.,2.624,.172,w+.032,.095,.402,STEEL)
		f.box(0.,2.568,.221,w+.025,.031,.249,DARK)
		f.box(0.,2.716,.137,w-.060,.028,.054,DARK)
		display(f,-2.20,1.79,1.42,.97,false,distant)
		display(f,1.78,2.47,1.59,.93,true,distant)
		f.panel(-.522,1.24,.09,.905,2.258,BASE)
		f.panel(-.522,1.24,.103,.810,2.158,STEEL)
		f.panel(-.545,1.41,.114,.565,1.72,PANE.darkened(.21),6)
		f.box(-.262,1.13,.134,.041,.21,.05,WHITE.darkened(.27))
		f.box(-.522,.105,.218,1.01,.16,.399,LIGHT.darkened(.23))
		f.panel(-.535,2.369,.052,1.71,.23,DARK)
		f.word(-.535,2.379,.077,"ГАСТРОНОМ",.167,1.63,GREEN.lightened(.075))
		sign_panel(f,-2.447,1.52,DARK,"ОВОЩИ",GREEN.lightened(.16))
		sign_panel(f,-.292,2.71,RED,"ПРОДУКТЫ",WHITE)
		sign_panel(f,2.186,2.05,DARK,"ДОНЕР МК",GREEN.lightened(.12))
		if not distant:
			for x0 in [-2.77,-.65,1.49,2.86]:
				lamp(f,float(x0),3.539,.167)
			# A gentle diagonal bracket is visible under the right awning.
			f.tube(Vector3(2.86,2.69,.056),Vector3(2.86,2.518,.422),.022,STEEL)
	elif edge==3:
		# Dated close angle shows a perforated-metal return and one tall pane;
		# the separate, deeper vendor beyond it is not part of this model.
		display(f,-w*.30,1.27,1.74,.52,false,distant)
		f.box(-w*.31,2.732,.102,w*.381,.069,.23,STEEL)
		if not distant:lamp(f,-w*.463,3.37,.153)

static func display(f,x:float,w:float,y:float,frost:float,split:bool,distant:bool):
	f.box(x,y,.062,w,1.821,.072,BASE)
	f.panel(x,y,.107,w-.087,1.704,LIGHT)
	f.panel(x,y,.119,w-.172,1.581,PANE.darkened(.20),6)
	if split:
		f.box(x,y,.143,.046,1.602,.046,LIGHT)
		f.panel(x,y-.39,.141,w-.21,.502,PANE.darkened(.38),6)
	else:
		f.panel(x,y+.064,.137,w-.205,frost,PANE.lightened(.41),6)
	f.box(x,y-.913,.151,w+.075,.083,.26,LIGHT.darkened(.09))
	if not distant:
		f.panel(x,y+.048,.139,w-.205,.025,LIGHT.darkened(.10))

static func sign_panel(f,x:float,w:float,c:Color,label:String,ink:Color):
	f.box(x,3.079,.105,w,.392,.085,c)
	f.word(x,3.083,.157,label,.278,w-.117,ink)

static func lamp(f,x:float,y:float,z:float):
	f.box(x,y,z-.039,.044,.126,.129,DARK)
	f.box(x,y+.052,z+.044,.228,.119,.115,DARK)
	f.panel(x,y+.058,z+.106,.183,.084,Color("d1d1bc"))
