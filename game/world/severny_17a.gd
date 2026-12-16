extends RefCounted
## Additional-education centre, Северный бульвар 17А (not Дикси 17Б).
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-2,-1)
const RING=[-255.1,3.8,-262.4,5.8,-276.5,-45.8,-268.8,-47.8,-271.5,-57.2,-306.,-47.8,-303.3,-38.4,-286.2,-43.1,-280.5,-22.3,-297.6,-17.6,-295.3,-8.2,-278.2,-12.9,-272.2,8.5,-289.2,13.2,-286.9,22.2,-252.4,12.9]
const UPPER=7.5
const LOWER=3.94
const MINT=Color("9ec7bc")
const TRIM=Color("ddd8b7")
const BASE=Color("667971")
const ROOF=Color("546360")
const WHITE=Color("dce3dd")
const PANE=Color("728587")
const BROWN=Color("574e40")
const IVY=Color("40563b")
const PAVER=Color("968b7a")

static func matches(p)->bool:
	if p[0]!=5 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=16 or p[4].size()!=RING.size(): return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]): return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool)->Array:
	for p in polys:
		if not matches(p): continue
		var points:=PackedVector2Array()
		var center:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var v:=Vector2(RING[i],RING[i+1])
			points.append(v)
			center+=v
		center/=points.size()
		var y:float=region.altitude(center)
		var mint:=Color(edits.get("-255.1,3.8",MINT))
		var anchor:=points.duplicate()
		points.append(points[8].lerp(points[9],.20))
		points.append(points[11].lerp(points[10],.20))
		# Two dominant end volumes and the middle classroom wing are visible;
		# the low spine between them includes the main entrance in its recess.
		var pieces:=[[0,1,2,7,8,16,17,11,12,15],[2,3,4,5,6,7],[16,9,10,17],[12,13,14,15]]
		entry.walls.append([[anchor],"-255.1,3.8",mint,UPPER])
		for section in pieces.size():
			var outline:=PackedVector2Array()
			var h:=LOWER if section==0 else UPPER
			for i in pieces[section]: outline.append(points[i])
			var faces:=Geometry2D.triangulate_polygon(outline)
			b.kind=Vector2(4,0)
			b.tint=ROOF
			for i in range(0,faces.size(),3):
				var a:=outline[faces[i]]
				var c:=outline[faces[i+1]]
				var d:=outline[faces[i+2]]
				b.tri(Vector3(a.x,y+h,a.y),Vector3(c.x,y+h,c.y),Vector3(d.x,y+h,d.y))
			for j in pieces[section].size():
				var i:int=pieces[section][j]
				var k:int=pieces[section][(j+1)%pieces[section].size()]
				var a:=points[i]
				var d:=points[k]
				var mid:=(a+d)*.5
				var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
				var w:=a.distance_to(d)
				var f=F.new(b,Vector3(mid.x,y,mid.y),atan2(n.x,n.y))
				var joint:bool=(i==2 and k==7) or (i==16 and k==17) or (i==12 and k==15) or (i==7 and k==2) or (i==17 and k==16) or (i==15 and k==12)
				if joint:
					if section==0: continue
					f.panel(0.,(h+LOWER)*.5,.009,w,h-LOWER,mint)
				else:
					wall(f,w,h,mint,distant,i,k)
				f.box(0.,h-.050,.046,w+.026,.122,.126,ROOF.lightened(.17))
		var a:=points[10]
		var d:=points[11]
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var landing:=a.lerp(d,.882)
		var front=F.new(b,Vector3(landing.x,y,landing.y),atan2(n.x,n.y))
		door(front,region,distant)
		return polys.filter(func(other):return not matches(other))
	return polys

static func wall(f,w:float,h:float,mint:Color,distant:bool,i:int,k:int):
	f.panel(0.,(h-1.16)*.5,.005,w,h+1.16,mint)
	f.panel(0.,.10,.016,w,1.26,BASE)
	var blank:bool=(i==4 and k==5) or (i==9 and k==10) or (i==13 and k==14)
	var small_door:bool=i==17 and k==11
	if blank or small_door: return
	var count:=maxi(1,floori(w/2.79))
	for j in count:
		var x:=w*((j+.5)/count-.5)
		if not distant and j>0 and j%3==0:
			f.panel(x-1.16,h*.5,.027,.079,h-.25,TRIM)
		for y in ([2.05] if h<=LOWER else [2.05,5.27]):
			win(f,x,y,distant,i==10)
	if not distant:
		f.panel(0.,3.58,.018,w,.017,mint.darkened(.16))
		f.panel(0.,.74,.024,w,.032,mint.darkened(.19))

static func win(f,x:float,y:float,distant:bool,grille:bool):
	f.panel(x,y,.021,1.714,1.704,BASE.darkened(.08))
	f.panel(x,y,.029,1.577,1.559,WHITE)
	f.panel(x,y,.035,1.428,1.429,PANE,6)
	if distant: return
	f.box(x,y-.80,.059,1.77,.049,.109,WHITE)
	f.panel(x,y,.045,.056,1.44,WHITE)
	f.panel(x,y+.329,.046,1.479,.047,WHITE)
	if grille:
		for s in [-.51,-.32,-.15,.15,.32,.51]:
			f.box(x+s,y-.15,.102,.021,1.15,.021,WHITE.darkened(.20))

static func door(f,region,distant:bool):
	var foot:Vector3=f.at(0.,0.,3.02)
	var step:float=region.altitude(Vector2(foot.x,foot.z))-f.origin.y+.035
	f.panel(.13,step+1.15,.041,1.64,2.23,BROWN.darkened(.53))
	f.box(.13,step+1.13,.054,.051,2.20,.074,WHITE.darkened(.15))
	var e:=step+2.69
	var p:=step+3.40
	var v00:Vector3=f.at(-2.08,e,-.14)
	var v01:Vector3=f.at(-2.08,e,3.09)
	var v10:Vector3=f.at(2.08,e,-.14)
	var v11:Vector3=f.at(2.08,e,3.09)
	var ridge0:Vector3=f.at(.08,p,-.12)
	var ridge1:Vector3=f.at(.08,p,3.09)
	f.b.kind=Vector2(4,0)
	f.b.tint=BROWN
	f.b.quad(v00,v01,ridge1,ridge0,(v01-v00).cross(ridge0-v00).normalized())
	f.b.quad(ridge0,ridge1,v11,v10,(ridge1-ridge0).cross(v10-ridge0).normalized())
	f.b.tint=IVY
	f.b.tri(v01,ridge1,v11)
	f.b.tri(v11,ridge1,v01)
	for x in [-1.85,1.82]:
		f.box(x,step+1.35,2.79,.115,2.71,.127,TRIM)
	if not distant:
		for j in 47:
			var t:=float((j*37)%53)/53.
			var x:=lerpf(-1.92,1.93,t)
			var h:float=.71*(1.-absf(x-.08)/2.17)
			f.panel(x,e+h*float(j%7)/7.-.06,3.11+float(j%2)*.013,.115,.078,IVY.lightened(float(j%5)*.034))
	for i in 5:
		var start:=.27+float(i)*1.83
		var end:=start+1.83
		var a:=paver(f,region,-1.10,start)
		var b:=paver(f,region,1.10,start)
		var c:=paver(f,region,1.10,end)
		var d:=paver(f,region,-1.10,end)
		f.b.kind=Vector2(4,0)
		f.b.tint=PAVER.lightened(float(i%2)*.027)
		f.b.quad(a,b,c,d,Vector3.UP)
		if not distant:
			for j in 9:
				var zz:=start+float(j)*.203
				var l:=paver(f,region,-1.10,zz)+Vector3.UP*.0025
				var r:=paver(f,region,1.10,zz)+Vector3.UP*.0025
				f.b.tint=PAVER.darkened(.15)
				f.b.quad(l,r,r+f.normal*.011,l+f.normal*.011,Vector3.UP)
				for m in 7:
					var x:=-.95+float(m)*.278+float(j%2)*.108
					var a0:=paver(f,region,x,zz)+Vector3.UP*.0025
					var a1:=paver(f,region,x,zz+.203)+Vector3.UP*.0025
					f.b.quad(a0,a0+f.right*.011,a1+f.right*.011,a1,Vector3.UP)

static func paver(f,region,x:float,z:float)->Vector3:
	var v:Vector3=f.at(x,0.,z)
	v.y=region.altitude(Vector2(v.x,v.z))+.027
	return v
