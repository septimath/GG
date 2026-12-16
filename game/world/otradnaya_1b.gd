extends RefCounted
## Observed courtyard wall only; no replacement for the three unseen faces.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,4)
const KEY="-1035.7,1097.8"
const RING=[-1035.7,1097.8,-1049.1,1090.1,-1059.5,1109.8,-1046.1,1117.2]
const EDGE=2
const BASE=Color("b2a07f")
const OCHRE=Color("9e7d4a")
const SEAM=Color("777774")
const TEAL=Color("39736f")
const ROOF=Color("343237")

static func matches(p)->bool:
	if p[0]!=4. or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for j in RING.size():
		if not is_equal_approx(p[4][j],RING[j]):return false
	return true

static func face(b,p:Vector2,q:Vector2,base:float,bottom:float,h:float,paint:Color,distant:bool):
	const DIVIDE=2.45
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var mid:=(p+q)*.5
	var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.y))
	var w:=p.distance_to(q)
	var lo:=bottom-base
	var lower:=paint
	f.panel(0.,(DIVIDE+lo)*.5,0.,w,DIVIDE-lo,lower,8,1.,Vector2(w,DIVIDE-lo))
	f.panel(0.,(.5+lo)*.5,.019,w,.5-lo,lower.darkened(.12),8,1.,Vector2(w,.5-lo))
	f.panel(0.,(h+DIVIDE)*.5,0.,w,h-DIVIDE,OCHRE,26,4.,Vector2(w*2.,3.))
	f.box(0.,DIVIDE,.064,w+.035,.073,.143,TEAL)
	f.panel(0.,DIVIDE-.069,.019,w,.025,TEAL.darkened(.45))
	f.box(0.,h-.052,.062,w+.09,.069,.257,ROOF)
	for j in 10:
		var x:float=(float(j)/9.-.5)*(w-.116)
		f.panel(x,(DIVIDE+h)*.5,.017,.075,h-DIVIDE-.07,SEAM)
		if not distant and j<9:
			var bay:=w/9.
			f.panel(x+bay*.47,h-.44,.016,bay-.12,.117,OCHRE.darkened(.25),26,4.,Vector2(bay*4.,1.))
	if distant:return
	# Small folded profile, not a replacement or a projection of the hidden roof.
	var folds:=roundi(w/.21)
	var d:=w/float(folds)
	for j in folds:
		var x:float=-w*.5+float(j)*d
		var a:=f.at(x,h-.024,.177)
		var crest:=f.at(x+d*.50,h+.015,.177)
		var end:=f.at(x+d,h-.024,.177)
		f.b.kind=Vector2(4,0)
		f.b.tint=ROOF.lightened(.06)
		f.b.tri(a,crest,end)
