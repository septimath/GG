extends RefCounted
## Courtyard entrance. The height of the landing is measured from the lower
## end of the flight, so the last riser and ramp both meet the sloping yard.
const F=preload("res://world/street_frame.gd")
const RAIL=Color("9da5a6")
const PALE=Color("e1e1d9")
const TILE=Color("995945")
const EDGE=Color("714536")
const DARK=Color("424849")
const YELLOW=Color("dbb339")

static func grade(f,region,x:float,z:float)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

static func build(f,dt,x:float,region,distant:bool,paint:Color,entry:Dictionary,panes):
	var y:=grade(f,region,x,4.39)+.96
	var h:=2.36
	var w:=11.32
	var tread:=.35
	var pad:=2.24
	f.box(x,y-.51,pad*.5,w,1.02,pad,TILE)
	f.panel(x,y+h*.5,.195,w,h,PALE)
	for i in 4:
		var dx:=x+(i-1.5)*2.56
		f.panel(dx,y+1.111,.23,2.018,2.237,Color("9a9c95"))
		for dir in [-1.,1.]:
			var xx:float=dx+dir*.466
			f.panel(xx,y+1.094,.249,.914,2.188,PALE)
			f.panel(xx,y+1.637,.267,.666,.913,Color("43505a"),6)
			if dt:
				dt.panel(xx,y+1.64,.273,.59,.856,Color("67716d"),6)
				dt.panel(xx,y+.099,.267,.893,.114,RAIL)
				dt.box(dx+dir*.096,y+1.038,.30,.041,.32,.064,DARK)
				dt.box(dx+dir*.096,y+1.038,.34,.023,.316,.024,RAIL)
				dt.panel(xx,y+1.501,.279,.17,.092,Color("e6d790"))
				for j in 3: dt.box(xx+dir*.435,y+.26+.813*j,.268,.026,.11,.029,RAIL)
		if dt: dt.box(dx,y+2.183,.292,.45,.074,.091,RAIL)
	for k in 6:
		var sy:=y-.142*k
		var back:=pad+tread*k
		f.box(x,sy-.45,back+tread*.5,w,.90,tread,TILE.lightened(.026*(k%3)))
		if dt:
			var edge:=back+tread
			dt.panel(x,sy-.031,edge+.004,w,.049,EDGE)
			dt.box(x,sy+.002,edge-.021,w,.012,.041,Color("c59378"))
			for j in range(-9,10):
				dt.panel(x+j*.58,sy-.082,edge+.005,.012,.115,EDGE)
				dt.box(x+j*.58,sy+.002,back+tread*.5,.009,.006,tread,EDGE)
	if distant:return
	# Textured warning tiles on the asphalt at the foot of the stairs.
	for j in 19:
		var xx:=x+(j-9)*.592
		var ty:=grade(f,region,xx,4.57)+.111
		f.box(xx,ty,4.57,.583,.036,.42,YELLOW)
		if dt:
			for n in 5: dt.box(xx+n*.101-.202,ty+.019,4.57,.034,.009,.38,Color("e3c24d"))
	var slab:=y+h+.02
	f.box(x,slab,.983,w+.44,.21,2.24,paint)
	var ramp0:Vector3=f.at(x+w*.5,y,1.42)
	var ramp1:Vector3=f.at(x+w*.5+7.4,grade(f,region,x+w*.5+7.4,1.42)+.106,1.42)
	var side:Vector3=f.normal*.718
	f.b.kind=Vector2(4,0)
	f.b.tint=Color("a4998b")
	f.b.quad(ramp0-side,ramp1-side,ramp1+side,ramp0+side,Vector3.UP)
	if not dt:return
	for n in 4:
		dt.box(x,slab+.005+n*.089,2.05+n*.042,w+.52,.064,.224,PALE)
	for i in 5:
		var xx:=x+(i-2)*2.56
		dt.box(xx,y+1.17,.283,.255,2.34,.229,PALE)
		dt.box(xx,slab-.205,1.122,.166,.233,1.909,paint)
		if i<4:
			dt.box(xx+1.28,slab-.13,1.29,.70,.057,.237,Color("ffe9c6"),true)
	dt.box(x-w*.5+.161,y+1.41,.441,.273,.415,.1,DARK)
	for n in 4: dt.panel(x-w*.5+.161,y+1.28+.056*n,.498,.16,.022,RAIL)
	for sign_ in [-1.,1.]:
		var a:Vector3=ramp0+side*sign_
		var c:Vector3=ramp1+side*sign_
		var bottom:=Vector3.DOWN*1.03
		dt.b.tint=EDGE
		dt.b.kind=Vector2(4,0)
		dt.b.quad(a,c,c+bottom,a+bottom,f.normal*sign_)
		for ry in [.48,.926]:
			F.Models.limb(dt.b,a+Vector3.UP*ry,c+Vector3.UP*ry,.026,.026,RAIL)
		for k in 7:
			var p:Vector3=a.lerp(c,k/6.)
			dt.b.box(p+Vector3.UP*.463,Vector3(.046,.932,.046),RAIL)
		var sx:float=x+sign_*(w*.5-.085)
		for k in [0,3,5]:
			dt.box(sx,y-.142*k+.44,pad+.149+tread*k,.054,.884,.054,RAIL)
		dt.tube(Vector3(sx,y+.91,pad+.086),Vector3(sx,y+.16,4.23),.032,RAIL)
	dt.tube(Vector3(x+4.42,slab+.1,.31),Vector3(x+4.42,slab+1.56,1.32),.023,DARK)
	for i in 3:
		dt.panel(x+4.96,slab+1.493-float(i)*.187,1.31,1.066,.19,[Color("dedbd4"),Color("3d5c9b"),Color("a34543")][i])
