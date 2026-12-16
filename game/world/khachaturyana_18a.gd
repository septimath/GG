extends RefCounted
## The 2025 south display and the separately confirmed 2022 west entry.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,3)
const KEY="-1012.0,949.3"
const RING=[-1012.0,949.3,-1007.6,941.3,-1016.0,936.6,-1030.4,964.7,-1029.0,966.4,-1016.6,973.8,-1009.6,968.4,-1001.9,955.0]
const WALL=Color("939ca3")
const WHITE=Color("c3c7c8")
const DARK=Color("465154")
const GLASS=Color("6c7c6d")
const BLIND=Color("727f56")
const GREEN=Color("23513b")
const METAL=Color("777e80")

static func matches(poly)->bool:
	if poly[0]!=4. or poly[1]!=0 or poly[3].size()!=1 or poly[3][0]!=8 or poly[4].size()!=RING.size():return false
	for j in RING.size():
		if not is_equal_approx(poly[4][j],RING[j]):return false
	return true

static func face(b,p:Vector2,q:Vector2,base:float,bottom:float,h:float,edge:int,letters,distant:bool,color:Color):
	var m:=(p+q)*.5
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
	var w:=p.distance_to(q)
	var low:=bottom-base
	f.panel(0.,(h+low)*.5,0.,w,h-low,color)
	f.panel(0.,(.72+low)*.5,.025,w,.72-low,color.darkened(.13))
	f.box(0.,h-.06,.036,w+.05,.108,.126,WHITE.darkened(.095))
	if not distant:
		for j in range(1,maxi(2,roundi(w/1.65))):
			var x:=(float(j)/maxi(2,roundi(w/1.65))-.5)*w
			f.panel(x,(h+low)*.5,.036,.029,h-low,color.darkened(.18))
		for z in [.72,1.94,2.9]:
			f.panel(0.,float(z),.039,w,.029,color.darkened(.15))
	if edge==5:
		var wx:=-w*.210
		for j in 4:
			window(f,wx+(float(j)-1.5)*1.31,1.26,distant)
		f.box(wx,.741,.124,5.24,.077,.24,WHITE.darkened(.19))
		f.word(wx-.98,3.456,.087,"ВкусВилл",.555,3.60,GREEN)
		f.plate(wx+2.24,3.43,.062,"18А")
		hvac(f,w*.311,distant)
	elif edge==3:
		var x:=w*.344
		f.panel(x,1.372,.052,1.55,2.684,DARK)
		f.panel(x,1.301,.068,1.35,2.544,GLASS.darkened(.37),6)
		f.panel(x,1.372,.083,.077,2.61,WHITE)
		f.panel(x,2.66,.098,1.55,.11,WHITE)
		f.box(x,2.76,.126,1.64,.102,.22,WHITE)
		f.panel(x+.13,1.31,.105,.046,.36,METAL)
		for dx in [-2.55,-1.27,1.28,2.56]:
			window(f,x+float(dx),1.20,distant)
		f.word(x-1.34,3.47,.09,"ВкусВилл",.59,3.79,GREEN)

static func window(f,x:float,w:float,distant:bool):
	f.panel(x,1.798,.050,w,2.095,DARK)
	f.panel(x,1.798,.063,w-.061,1.978,WHITE)
	f.panel(x,1.797,.075,w-.174,1.859,GLASS,6)
	f.panel(x,1.790,.082,w-.251,1.708,BLIND)
	if not distant:
		for j in range(1,11):
			var col:=BLIND.lightened(.12) if j%3==0 else BLIND.darkened(.15)
			f.panel(x+(float(j)/11.-.5)*(w-.251),1.793,.095,.021,1.642,col)
	f.panel(x,2.716,.103,w-.141,.059,WHITE)
	f.panel(x,.870,.103,w-.141,.058,WHITE)

static func hvac(f,x:float,distant:bool):
	var z:=.74
	f.box(x,1.76,z,3.07,.102,1.36,METAL)
	f.box(x,.86,z,3.02,.055,1.22,DARK)
	for i in [-1.48,0.,1.48]:
		f.box(x+float(i),.91,.83,.055,1.70,.047,METAL)
	if distant:
		f.box(x,.877,z,2.76,1.51,.61,WHITE.darkened(.16))
		return
	for i in [-.713,.713]:
		for y in [.483,1.255]:
			var u:=x+float(i)
			f.box(u,float(y),z,1.31,.68,.66,WHITE.darkened(.135))
			f.disc(u-.22,float(y),z+.341,.257,DARK,16)
			for j in range(-3,4):
				var dy:=j*.056
				var span:=2.*sqrt(.235*.235-dy*dy)
				f.panel(u-.22,float(y)+dy,z+.35,span,.013,METAL)

const APPROACH=Color("7d7977")
const WEST_DEPTH=4.35
const SOUTH_DEPTH=7.10

# Preserve the grass strip next to the street sidewalk. These are just the
# two hard surfaces immediately against the shop, with a short bevel join.
static func paving(b,ring:PackedVector2Array,region,distant:bool):
	var n_w:=outward(ring[2],ring[3])
	var n_s:=outward(ring[4],ring[5])
	var p_w:=ring[3]+n_w*WEST_DEPTH
	var p_s:=ring[4]+n_s*SOUTH_DEPTH
	strip(b,ring[2],ring[3],ring[2]+n_w*WEST_DEPTH,p_w,region,distant)
	strip(b,ring[3],ring[4],p_w,p_s,region,distant)
	strip(b,ring[4],ring[5],p_s,ring[5]+n_s*SOUTH_DEPTH,region,distant)

static func outward(a:Vector2,d:Vector2)->Vector2:
	return Vector2(a.y-d.y,d.x-a.x).normalized()

static func strip(b,a:Vector2,d:Vector2,e:Vector2,f:Vector2,region,distant:bool):
	var segments:=maxi(1,ceili(a.distance_to(d)/(8. if distant else 2.65)))
	var depth:=maxi(1,ceili(maxf(a.distance_to(e),d.distance_to(f))/(8. if distant else 2.55)))
	for i in segments:
		var x:=float(i)/segments
		var xx:=float(i+1)/segments
		var aa:=a.lerp(d,x)
		var bb:=a.lerp(d,xx)
		var cc:=e.lerp(f,xx)
		var dd:=e.lerp(f,x)
		for j in depth:
			var y:=float(j)/depth
			var yy:=float(j+1)/depth
			var p:=aa.lerp(dd,y)
			var q:=bb.lerp(cc,y)
			var r:=bb.lerp(cc,yy)
			var s:=aa.lerp(dd,yy)
			# 4 m variant stays in the asphalt shader branch without a lane
			# stripe. Constant cross-UV avoids a seam at each terrain quad.
			b.kind=Vector2(1,4)
			b.tint=APPROACH
			b.quad(ground(p,region),ground(q,region),ground(r,region),ground(s,region),Vector3.UP,Vector2(.46,0.),Vector2(.46,1.))

static func ground(p:Vector2,region)->Vector3:
	return Vector3(p.x,region.altitude(p)+.049,p.y)
