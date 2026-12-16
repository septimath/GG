extends RefCounted
## Severny boulevard 7B; verified 2025 south storefront, rear unsurveyed.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,1)
const RING=[-831.,260.8,-836.4,244.,-876.6,257.4,-871.2,273.9]
const HIGH=8.0
const HIGH_BAY=8.62
const CREAM=Color("c6c5b6")
const TAUPE=Color("8e8779")
const STONE=Color("a39a8b")
const MORTAR=Color("797468")
const SILVER=Color("e2e0d5")
const GLASS=Color("657f87")
const SHADE=Color("3d4f51")
const ROOF=Color("595d58")
const TREAD=Color("aaa9a3")
const PAVING=Color("868782")
const BLUE=Color("317daa")
const MAROON=Color("6b3f48")
const VIOLET=Color("74536b")

static func matches(p)->bool:
	if p[0]!=HIGH or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p):continue
		var ring:=PackedVector2Array()
		var center:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var v:=Vector2(RING[i],RING[i+1])
			ring.append(v)
			center+=v
		center/=ring.size()
		var ground:float=region.altitude(center)
		var paint:=Color(edits.get("-831.0,260.8",CREAM))
		entry.walls.append([[ring],"-831.0,260.8",paint,HIGH])
		for i in 4:
			var a:=ring[i]
			var e:=ring[(i+1)%4]
			var mid:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(mid.x,ground,mid.y),atan2(n.x,n.y),letters if not distant else null)
			var w:=a.distance_to(e)
			f.panel(0.,3.42,.006,w,HIGH+1.16,paint)
			f.box(0.,HIGH-.068,.049,w+.065,.149,.149,ROOF)
			if i==3:
				front(f,w,region,paint,distant)
			else:
				service_side(f,w,i,distant)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var c:=ring[p[5][i+1]]
			var d:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HIGH,a.y),Vector3(c.x,ground+HIGH,c.y),Vector3(d.x,ground+HIGH,d.y))
		return polys.filter(func(other):return not matches(other))
	return polys

static func front(f,w:float,region,paint:Color,distant:bool):
	var bay1:float=-w*.315
	var bay2:float=w*.350
	var bay:=4.16
	for bounds in [Vector2(-w*.5,bay1-bay*.5),Vector2(bay1+bay*.5,bay2-bay*.5),Vector2(bay2+bay*.5,w*.5)]:
		var l:float=bounds.x+.20
		var r:float=bounds.y-.20
		var span:=r-l
		ribbon(f,l,r,5.66,1.78,.066,GLASS,distant)
		if not distant:
			for j in range(1,ceili(span/.20)):
				var x:=lerpf(l,r,float(j)/ceili(span/.20))
				f.panel(x,7.316,.024,.016,1.30,paint.darkened(.125))
				f.panel(x,4.25,.025,.016,1.00,paint.darkened(.115))
	stone(f,0.,w,.35,.69,.046,distant)
	var landing:=.53
	var sample:Vector3=f.at(0.,0.,2.84)
	landing+=region.altitude(Vector2(sample.x,sample.z))-f.origin.y
	var xs:=[-w*.48,bay1-bay*.5-.19,bay1+bay*.5+.13,-w*.085,w*.105,w*.229,bay2-bay*.5-.12,bay2+bay*.5+.16,w*.48]
	for k in [0,2,3,4,5,7]:
		var l:float=xs[k]+.04
		var r:float=xs[k+1]-.04
		var x:=(l+r)*.5
		f.panel(x,1.82,.060,r-l+.09,2.69,MORTAR)
		ribbon(f,l,r,1.82,2.47,.11,GLASS.lightened(.06) if k==0 else SHADE,distant)
		var dx:=l+(r-l)*(.15 if k!=0 else .85)
		f.panel(dx,1.75,.184,.94,2.34,MAROON if k==2 else SILVER.darkened(.24))
		f.panel(dx,1.83,.196,.76,1.98,GLASS.darkened(.32),6)
		if not distant:
			f.box(dx-.23,1.54,.21,.027,.18,.05,SILVER)
	bay_panel(f,bay1,bay,landing,true,distant)
	bay_panel(f,bay2,bay,landing,false,distant)
	f.box(-w*.422,3.26,.106,w*.12,.32,.126,CREAM.lightened(.12))
	f.word(-w*.421,3.262,.174,"БОЛЬШЕВИЧКА",.228,w*.118,BLUE)
	f.box(-w*.099,3.24,.112,w*.141,.362,.111,ROOF)
	f.word(-w*.099,3.24,.171,"МУЖСКИЕ СТРИЖКИ",.213,w*.134,SILVER)
	f.box(w*.091,3.259,.111,w*.135,.346,.124,GLASS.lightened(.13))
	f.word(w*.091,3.266,.178,"САЛОН КРАСОТЫ",.220,w*.126,SILVER)
	f.word(w*.229,3.261,.168,"WILDBERRIES",.210,w*.115,VIOLET)
	for k in range(1,11):
		if distant:continue
		var x:=w*(float(k)/11.-.5)
		f.tube(Vector3(x,HIGH-.13,-.17),Vector3(x,HIGH+.36,.34),.024,ROOF)
		f.box(x,HIGH+.365,.367,.203,.096,.135,SILVER.darkened(.24))
	plaza(f,w,region,landing,bay1,bay2,distant)

static func ribbon(f,l:float,r:float,y:float,h:float,z:float,glass:Color,distant:bool):
	var width:=r-l
	var mid:=(l+r)*.5
	f.panel(mid,y,z,width,h,SILVER)
	f.panel(mid,y,z+.013,width-.09,h-.103,glass,6,0.,Vector2(maxf(1.,width*.29),1.))
	var n:=maxi(2,roundi(width/(1.33 if distant else .805)))
	for j in range(1,n):
		var x:=lerpf(l,r,float(j)/n)
		if not distant and j%4!=0:
			f.panel(x+width/n*.213,y,z+.02,width/n*.439,h-.135,glass.lightened(float((j*47)%7)*.028),6)
		f.panel(x,y,z+.035,.038 if distant else .049,h,SILVER)
	if not distant:
		f.box(mid,y-h*.5+.04,z+.038,width,.049,.153,SILVER)

static func stone(f,x:float,w:float,y:float,h:float,z:float,distant:bool):
	f.panel(x,y,z,w,h,STONE)
	if distant:return
	var rows:=ceili(h/.282)
	var cols:=ceili(w/.462)
	for j in rows:
		var hh:=h/rows
		var cy:=y-h*.5+(j+.5)*hh
		f.panel(x,cy-hh*.5,z+.016,w,.023,MORTAR)
		for k in cols:
			var left:=maxf(-w*.5,-w*.5+w/cols*(k+float(j%2)*.52))
			var right:=minf(w*.5,left+w/cols-.021)
			if k==0 and j%2==1:
				f.panel(x+(left-w*.5)*.5,cy,z+.021,left+w*.5-.019,hh-.019,STONE.lightened(.076))
			if right>left:
				var ink:=STONE.lightened(float((k*7+j*3)%8)*.017-.035)
				f.panel(x+(left+right)*.5,cy,z+.025,right-left,hh-.028,ink)

static func bay_panel(f,x:float,w:float,landing:float,clinic:bool,distant:bool):
	f.box(x,(HIGH_BAY+3.03)*.5,.125,w,HIGH_BAY-3.03,.26,TAUPE)
	f.box(x,HIGH_BAY-.046,.169,w+.12,.112,.44,ROOF)
	f.panel(x,2.22,.311,w,4.44,STONE)
	stone(f,x,w,1.81,3.62,.322,distant)
	ribbon(f,x+w*.115-w*.174,x+w*.115+w*.174,5.50,2.92,.395,GLASS,distant)
	var dx:=x+w*.178
	f.panel(dx,landing+1.12,.392,1.32,2.13,SILVER)
	f.panel(dx,landing+1.193,.409,1.10,1.90,SHADE,6)
	f.panel(dx-.25,landing+1.159,.421,.051,2.0,SILVER)
	if clinic:
		f.box(x,3.52,.405,w+.037,.45,.123,BLUE)
		f.word(x,3.53,.469,"ПЕРВЫЙ ДОКТОР",.286,w*.90,SILVER)
	if not distant:
		for j in range(15):
			f.panel(x,3.93+float(j)*.308,.263,w,.019,TAUPE.darkened(.225))
		f.box(dx-.205,landing+1.02,.445,.057,.236,.049,SILVER)

static func service_side(f,w:float,i:int,distant:bool):
	# No confirmed layout of the rear/service doors; keep a restrained,
	# nondistinct elevation rather than mirroring the visible shopfront.
	stone(f,0.,w,.40,.82,.028,distant)
	if i!=1:return
	for k in range(4):
		var x:=w*(float(k+1)/5.-.5)
		ribbon(f,x-1.56,x+1.56,5.56,1.34,.03,GLASS.darkened(.148),distant)

static func altitude(f,region,x:float,z:float)->float:
	var v:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(v.x,v.z))-f.origin.y

static func slab(f,x0:float,x1:float,z0:float,z1:float,h0:float,h1:float,color:Color,kind:=4.):
	f.b.kind=Vector2(kind,0)
	f.b.tint=color
	f.b.quad(f.at(x0,h0,z0),f.at(x1,h0,z0),f.at(x1,h1,z1),f.at(x0,h1,z1),Vector3.UP,Vector2.ZERO,Vector2(x1-x0,z1-z0)*.5)

static func plaza(f,w:float,region,landing:float,bay1:float,bay2:float,distant:bool):
	var ramp_x:=bay1+5.89
	for j in range(0,ceili(w/2.)):
		var n:=ceili(w/2.)
		var l:=w*(float(j)/n-.5)
		var r:=w*(float(j+1)/n-.5)
		var z0:=2.62
		var z1:=4.28
		var a:Vector3=f.at(l,altitude(f,region,l,z0)+.032,z0)
		var b:Vector3=f.at(r,altitude(f,region,r,z0)+.032,z0)
		var c:Vector3=f.at(r,altitude(f,region,r,z1)+.032,z1)
		var d:Vector3=f.at(l,altitude(f,region,l,z1)+.032,z1)
		f.b.kind=Vector2(1,0)
		f.b.tint=PAVING
		f.b.quad(a,b,c,d,Vector3.UP,Vector2(l,0.)*.5,Vector2(r,z1-z0)*.5)
	slab(f,-w*.5,w*.5,.015,1.0,landing,landing,TREAD,10.)
	slab(f,ramp_x-.90,ramp_x+.90,1.,3.22,landing,altitude(f,region,ramp_x,3.22)+.04,PAVING,10.)
	for side in [Vector2(-w*.5,ramp_x-.90),Vector2(ramp_x+.90,w*.5)]:
		for j in 3:
			var z:=1.05+float(j)*.32
			var sample:float=altitude(f,region,(side.x+side.y)*.5,2.19)
			var h:=lerpf(landing,sample+.043,float(j+1)/3.4)
			f.box((side.x+side.y)*.5,(h+sample-.62)*.5,z+.194,side.y-side.x,maxf(.1,h-sample+.62),.40,TREAD.darkened(j*.04))
	if distant:return
	for x in [bay1+.56,bay1+1.04,bay2+.29]:
		var low:=altitude(f,region,x,2.35)+.078
		f.tube(Vector3(x,landing+.038,.95),Vector3(x,low,2.35),.030,SILVER.darkened(.19))
	for x in [bay1-1.66,bay1+1.83,bay2+1.36]:
		var low:=altitude(f,region,x,2.11)
		f.tube(Vector3(x,landing+.82,.95),Vector3(x,low+.87,2.11),.031,ROOF)
		f.tube(Vector3(x,low+.038,2.11),Vector3(x,low+.88,2.11),.029,ROOF)
