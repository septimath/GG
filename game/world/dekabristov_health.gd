extends RefCounted
## Small park pavilion distinct from FORT, metro and the main clinic.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,3)
const KEY="-1248.5,807.9"
const RING=[-1248.5,807.9,-1241.1,793.9,-1249.5,789.2,-1256.9,803.6]
const H=4.
const CUT=.256
const CAP=Color("d6d9d7")
const WHITE=Color("d5d9d4")
const GREEN=Color("47624d")
const RED=Color("9b4547")
const GLASS=Color("829da0")
const COLUMN=Color("a2afac")
const DECK=Color("7d716b")

static func matches(p)->bool:
	if p[0]!=H or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func frame(b,a:Vector2,c:Vector2,base:float,letters):
	var center:=(a+c)*.5
	var outside:=Vector2(a.y-c.y,c.x-a.x).normalized()
	return F.new(b,Vector3(center.x,base,center.y),atan2(outside.x,outside.y),letters)

static func build(b,entry,ring:PackedVector2Array,p,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if key!=KEY or not matches(p):return false
	var base:float=region.altitude((ring[0]+ring[3])*.5)
	var cap:=Color(edits.get(key,CAP))
	var a:=ring[3].lerp(ring[2],CUT)
	var c:=ring[0].lerp(ring[1],CUT)
	var walls:=PackedVector2Array([c,ring[1],ring[2],a])
	entry.walls.append([[walls],key,cap,H])
	for i in 4:
		var j:=(i+1)%4
		var f=frame(b,ring[i],ring[j],base,letters)
		var w:=ring[i].distance_to(ring[j])
		f.panel(0.,3.524,0.,w,.952,cap)
		f.box(0.,3.982,.036,w+.035,.036,.114,cap.lightened(.10))
		f.box(0.,3.039,.052,w+.028,.078,.132,cap.darkened(.1))
		if i in [2,3]:
			var x:=1.16 if i==2 else 0.
			mark(f,x,3.53,.094,distant)
		f=frame(b,walls[i],walls[j],base,letters)
		w=walls[i].distance_to(walls[j])
		var low:=minf(region.altitude(walls[i]),region.altitude(walls[j]))-base-.22
		f.panel(0.,(.23+low)*.5,0.,w,.23-low,CAP.darkened(.19))
		f.panel(0.,1.65,.004,w,2.86,WHITE)
		if i in [2,3]: glazing(f,w,i==3,distant)
		elif not distant:
			for k in range(1,ceili(w/1.25)):
				f.panel((float(k)/ceili(w/1.25)-.5)*w,1.65,.012,.027,2.86,WHITE.darkened(.12))
	roof(b,ring,base+H,cap.darkened(.22),p[5])
	porch(b,ring,base,a,c,region,distant,entry)
	return true

static func glazing(f,w:float,door:bool,distant:bool):
	var div:=8 if door else 10
	var dx:=w/float(div)
	var a:=.297
	var m:=2.352
	var top:=2.989
	for i in div:
		var x:=(float(i)+.5)*dx-w*.5
		var pane:=GLASS.darkened(.047) if i%3==2 else GLASS
		f.panel(x,(a+m)*.5,.031,dx-.094,m-a,pane,6)
		f.panel(x,(m+top)*.5,.031,dx-.094,top-m-.058,pane.lightened(.12),6)
		if i>0: f.box(x-dx*.5,1.641,.037,.047,2.72,.075,WHITE)
	f.box(0.,m,.045,w,.083,.084,WHITE)
	f.box(0.,a,.04,w,.089,.075,COLUMN)
	if door:
		var x:=-dx*.5
		f.panel(x,1.336,.098,2.*dx-.04,2.11,WHITE)
		for sign_ in [-1.,1.]:
			var xx:float=x+sign_*dx*.5
			f.panel(xx,1.332,.105,dx-.12,1.95,GLASS.darkened(.15),6)
			f.box(x+sign_*.144,1.15,.14,.037,.205,.063,COLUMN.darkened(.25))
		if not distant:
			f.panel(x+dx*.5,1.539,.108,.20,.22,Color("ddddce"))

static func mark(f,x:float,y:float,z:float,distant:bool):
	var heart=[Vector2(0,-.34),Vector2(-.302,.008),Vector2(-.339,.161),Vector2(-.247,.296),Vector2(-.10,.291),Vector2(0,.179),Vector2(.10,.291),Vector2(.247,.296),Vector2(.339,.161),Vector2(.302,.008),Vector2(0,-.34)]
	for i in range(1,heart.size()):
		var a:Vector2=heart[i-1]+Vector2(x-1.60,y)
		var c:Vector2=heart[i]+Vector2(x-1.60,y)
		f.bar(a.x,a.y,c.x,c.y,z,.052,RED)
	if not distant:
		f.bar(x-1.85,y,x-1.72,y,z,.040,GREEN)
		f.bar(x-1.72,y,x-1.62,y+.104,z,.04,GREEN)
		f.bar(x-1.62,y+.104,x-1.54,y-.10,z,.04,GREEN)
		f.bar(x-1.54,y-.10,x-1.44,y,z,.04,GREEN)
	f.word(x+.205,y+.16,z,"ЗДОРОВАЯ",.266,2.63,GREEN)
	f.word(x+.025,y-.185,z,"МОСКВА",.266,2.52,RED)

static func xy(q:Vector2,h:float)->Vector3:
	return Vector3(q.x,h,q.y)

static func roof(b,ring:PackedVector2Array,h:float,col:Color,ids):
	b.kind=Vector2(4,0)
	b.tint=col
	for k in range(0,ids.size(),3):
		b.tri(xy(ring[ids[k]],h),xy(ring[ids[k+1]],h),xy(ring[ids[k+2]],h))

static func porch(b,ring:PackedVector2Array,base:float,a:Vector2,c:Vector2,region,distant:bool,entry):
	var f=frame(b,ring[3],ring[0],base,null)
	var w:=ring[3].distance_to(ring[0])
	var d:=((a+c)*.5-(ring[3]+ring[0])*.5).length()
	roof(b,PackedVector2Array([ring[0],ring[3],a,c]),base+3.067,CAP,[0,1,2,0,2,3])
	f.box(0.,.090,-d*.475,w-.09,.181,d+.028,DECK)
	for side in [-1.,1.]:
		var x:float=(w*.5-.212)*side
		f.box(x,1.62,-.174,.136,2.858,.148,COLUMN)
		var q:Vector3=f.at(x,.0,-.174)
		var pol:=PackedVector2Array()
		for k in 4:
			pol.append(Vector2(q.x,q.z)+Vector2.RIGHT.rotated(PI*.25+k*PI*.5)*.13)
		entry.walls.append([[pol],KEY+"-column-"+str(side),COLUMN,3.07])
	if distant:
		f.box(0.,.193,-d*.475,w-.09,.026,d+.028,DECK)
		return
	# Planar deck boards end tiny gaps, so seams don't cast flickering
	# subpixel shadows on a second overlapping surface.
	var width:=(w-.09)/24.
	for j in 24:
		var x:=(float(j)+.5-12.)*width
		var x_lo:=x-width*.5+.008
		var x_hi:=x+width*.5-.008
		var z:=-d*.974
		b.kind=Vector2(4,0)
		b.tint=DECK.lightened(.022*float(j%4))
		b.quad(f.at(x_lo,.205,z),f.at(x_hi,.205,z),f.at(x_hi,.205,.012),f.at(x_lo,.205,.012),Vector3.UP)
	for j in 9:
		var x:=((float(j)+.5)/9.-.5)*(w-.4)
		f.tube(Vector3(x-.39,2.79,-.16),Vector3(x,2.98,-.16),.018,COLUMN)
		f.tube(Vector3(x,2.98,-.16),Vector3(x+.39,2.79,-.16),.018,COLUMN)
	f.box(0.,2.797,-.15,w-.31,.046,.067,COLUMN)
	var z_out:=1.05
	for x in [-.18,1.47]:
		for z in [.025,.51,1.03]:
			var q:=f.at(float(x),0.,float(z))
			var y:float=region.altitude(Vector2(q.x,q.z))-base
			f.tube(Vector3(x,y,z),Vector3(x,.885,z),.029,COLUMN.darkened(.18))
		f.tube(Vector3(x,.885,-.05),Vector3(x,.885,1.04),.030,COLUMN.darkened(.18))
	var hi:=.198
	var low_l:=f.at(-.15,0.,z_out)
	var low_r:=f.at(1.44,0.,z_out)
	low_l.y=region.altitude(Vector2(low_l.x,low_l.z))+.028
	low_r.y=region.altitude(Vector2(low_r.x,low_r.z))+.028
	b.tint=DECK
	b.kind=Vector2(4,0)
	b.quad(f.at(-.15,hi,-.024),f.at(1.44,hi,-.024),low_r,low_l,Vector3.UP)
