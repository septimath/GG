extends RefCounted
## Address gallery + 2025 panorama: the three-storey street elevation only.
const F=preload("res://world/street_frame.gd")
const KEY="-212.2,2061.0"
const CELL=Vector2i(-1,7)
const EDGE=1
const OUTLINE=[-212.2,2061.0,-190.7,2022.2,-200.1,2017.1,-194.8,2007.8,-236.6,1984.6,-242.0,1994.0,-252.1,1988.3,-273.5,2027.2,-263.4,2032.6,-266.8,2038.9,-224.9,2062.0,-221.6,2055.7,-226.3,2044.3,-254.1,2028.9,-240.7,2004.7,-212.9,2020.5]
const WALL=Color("dfdfd3")
const BEAM=Color("ecece2")
const GROUT=Color("b5b9ad")
const BRICK=Color("a56851")
const SILL=Color("b7bcad")
const GLASS=Color("7d766a")
const BLIND=Color("9d9c85")
const SOCKET=Color("858e82")
const WINDOW_Y=[2.19,5.35,8.54]

static func matches(poly)->bool:
	if poly[0]!=11. or poly[1]!=0 or poly[3].size()!=2 or poly[3][0]!=12 or poly[3][1]!=4 or poly[4].size()!=OUTLINE.size():return false
	for i in OUTLINE.size():
		if not is_equal_approx(poly[4][i],OUTLINE[i]):return false
	return true

static func draw(b,a:Vector2,d:Vector2,base:float,bottom:float,h:float,distant:bool,wall:Color):
	var m:=(a+d)*.5
	var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y))
	var w:=a.distance_to(d)
	var low:=bottom-base
	f.panel(0.,(h+low)*.5,0.,w,h-low,wall)
	f.panel(0.,(.71+low)*.5,.018,w,.71-low,SOCKET)
	f.box(0.,h-.24,.071,w+.065,.27,.27,BEAM)
	f.panel(0.,h-.405,.028,w-.04,.069,GROUT)
	var side:=2.46
	for sign_x in [-1.,1.]:
		var x:float=sign_x*(w*.5-side*.5)
		f.panel(x,(h+.55)*.5,.027,side, h-1.00,BRICK)
		for floor_y in WINDOW_Y:
			var yy:float=floor_y+.14
			f.panel(x,yy,.043,1.59,1.49,SOCKET.darkened(.13))
			f.panel(x,yy,.049,1.39,1.30,GLASS.darkened(.22),6)
			f.panel(x,yy+.22,.066,1.39,.058,BEAM)
			f.panel(x,yy,.069,.054,1.30,BEAM)
			if not distant:
				f.box(x,yy-.765,.068,1.73,.084,.124,SILL)
				f.panel(x,yy-.91,.040,side-.08,.037,BRICK.darkened(.17))
	var span:=w-2.*side
	var step:=span/10.
	for i in 10:
		var x:float=-span*.5+(i+.5)*step
		for j in WINDOW_Y.size():
			var y:float=WINDOW_Y[j]
			var window_width:=step-.96
			var shade:=GLASS.lightened(.045*float(posmod(i*7+j*3,5)-2))
			f.panel(x,y,.026,window_width+.19,2.34,BEAM)
			f.panel(x,y,.042,window_width,2.15,SOCKET)
			f.panel(x,y,.054,window_width-.12,1.99,shade,6)
			if posmod(i*7+j*3,8)==1:
				f.panel(x+.535,y-.23,.057,.79,1.36,BLIND.darkened(.16))
			f.panel(x,y+.56,.070,window_width-.12,.108,BEAM)
			f.panel(x-.03,y,.071,.125,1.99,BEAM)
			if not distant:
				f.panel(x+.69,y+.49,.072,.033,1.11,BEAM.darkened(.11))
				f.box(x,y-1.097,.058,window_width+.13,.092,.186,SILL)
		if not distant and i>0:
			f.panel(x-step*.5,5.75,.020,.018,9.61,GROUT)
	for y_ in [3.39,6.57,9.76]:
		var y:float=y_
		f.panel(0.,y,.025,span,.125,BEAM)
		if not distant:f.panel(0.,y-.087,.027,span,.029,GROUT)
