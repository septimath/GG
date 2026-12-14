extends RefCounted
## School 950, Otradnaya 11A. Matched OSM parts, never a nearby campus.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-2,5)
const CAMPUS=Vector2(-438.8,1387.)
const VIEW=Vector2(-427.5,1422.)
const LOOK=Vector2(-439.3,1398.8)
const PARTS=[
	[11.,16,[-443.0,1400.0,-442.4,1403.3]],
	[8.,8,[-428.0,1346.7,-478.2,1360.4]],
	[11.,4,[-406.5,1389.6,-410.5,1375.2]],
	[4.,4,[-435.0,1401.3,-436.0,1398.0]],
	[4.,4,[-438.3,1382.9,-443.0,1366.1]],
]
const BONE=Color("e1e1d9")
const TURQUOISE=Color("62aeb1")
const DARK=Color("29363e")
const GLASS=Color("547987")
const METAL=Color("b0b6b5")
const GROUND=Color("676b69")

static func part(poly)->int:
	if poly[1]!=0 or poly[3].size()!=1: return -1
	var signature:Array=poly[4].slice(0,4)
	for i in PARTS.size():
		var expected:Array=PARTS[i]
		if poly[0]==expected[0] and poly[3][0]==expected[1] and signature==expected[2]: return i
	return -1

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var found:Dictionary={}
	for poly in polys:
		var which:=part(poly)
		if which>=0: found[which]=poly
	if found.size()!=PARTS.size(): return polys
	var base:float=region.altitude(LOOK)
	var main_key:="%.1f,%.1f"%[PARTS[0][2][0],PARTS[0][2][1]]
	var paint=Color(edits.get(main_key,BONE))
	for i in PARTS.size():
		var p:Array=found[i]
		var ring:=PackedVector2Array()
		for j in range(0,p[4].size(),2): ring.append(Vector2(p[4][j],p[4][j+1]))
		var key:="%.1f,%.1f"%[p[4][0],p[4][1]]
		entry.walls.append([[ring],key,paint,p[0]])
		# The aggregate outline preserves the map's collision ownership but
		# does not become a second, taller building behind the same windows.
		if i in [1,2,4]: wing(b,region,ring,p[5],base,p[0],i,paint,distant)
	entrance(b,region,base,letters,distant)
	return polys.filter(func(p): return part(p)<0)

static func wing(b,region,ring:PackedVector2Array,indices:Array,base:float,h:float,which:int,paint:Color,distant:bool):
	for i in ring.size():
		var p:=ring[i-1]
		var q:=ring[i]
		var delta:=q-p
		var w:=delta.length()
		if w<.08: continue
		var normal:=Vector2(delta.y,-delta.x)/w
		var mid:=(p+q)*.5
		if Geometry2D.is_point_in_polygon(mid+normal*.16,ring): normal=-normal
		var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(normal.x,normal.y))
		var front:bool=which==2 and normal.y>.75 and w>35.
		var bottom:float=minf(region.altitude(p),region.altitude(q))-base-.19
		var n:=maxi(1,roundi(w/3.33))
		var cells:=n if w>7. else 0
		var floors:=3 if which==2 else (2 if which==1 else 1)
		var finish:=paint if which!=3 else paint.lerp(TURQUOISE,.68)
		f.panel(0.,(h+bottom)*.5,0.,w,h-bottom,finish)
		f.panel(0.,(.45+bottom)*.5,.035,w,.45-bottom,DARK)
		f.box(0.,h-.12,.033,w,.18,.31,Color("b7c2bf"))
		if cells==0: continue
		var bay_w:=w/cells
		for j in cells:
			var x:=bay_w*(j+.5-cells*.5)
			var teal:bool=(j>=int(cells*.17) and j<int(cells*.55)) if front else (j<maxi(1,floori(float(cells)*.25)) or j>=ceili(cells*.83))
			if teal:
				f.panel(x,(h+.45)*.5,.021,bay_w-.018,h-.45,TURQUOISE)
			for k in floors:
				var y:=.55+(k+.47)*(h-.76)/floors
				var ww:=minf(2.05,bay_w*.71)
				var hh:=1.73 if which in [1,2] else 1.50
				if front and k==0 and absf(x)<4.7: continue
				f.panel(x,y,.043,ww+.14,hh+.126,DARK)
				f.panel(x,y,.061,ww-.067,hh-.092,GLASS,6,0.)
				f.panel(x+.098,y,.076,.061,hh,DARK)
				if not distant:
					f.panel(x-ww*.223,y-.281,.077,ww*.485,.049,DARK)
					f.panel(x,y-hh*.51,.178,ww+.19,.091,Color("949f9d"))
	b.kind=Vector2(4,0)
	b.tint=Color("515d62")
	for i in range(0,indices.size(),3):
		var a:=ring[int(indices[i])]
		var c:=ring[int(indices[i+1])]
		var d:=ring[int(indices[i+2])]
		b.tri(Vector3(a.x,base+h,a.y),Vector3(c.x,base+h,c.y),Vector3(d.x,base+h,d.y))

static func entrance(b,region,base:float,letters,distant:bool):
	var f=F.new(b,Vector3(LOOK.x,base,LOOK.y),.276,letters)
	# Wide eggshell canopy, a glazed vestibule and broad slate steps.
	f.box(0.,1.93,1.61,7.75,3.21,3.22,DARK)
	f.panel(0.,2.05,3.233,7.48,2.64,Color("365562"),6,0.,Vector2(6.,1.))
	for i in range(-3,4):
		f.box(i*1.12,2.04,3.28,.066,2.70,.098,DARK)
	f.box(0.,2.88,3.28,7.70,.072,.095,DARK)
	f.box(0.,4.25,1.53,8.26,1.31,3.65,BONE)
	f.box(0.,4.93,1.53,8.31,.105,3.71,Color("f0efeb"))
	f.box(0.,3.56,1.56,8.20,.075,3.62,Color("9aa2a2"))
	if distant: return
	for i in range(-3,4):
		f.panel(i*1.036,4.22,3.361,.014,1.16,Color("aeb4ae"))
	f.word(.52,4.24,3.386,"Школа № 950",.514,4.6,Color("69777a"))
	# Simple geometric open-book mark. No external graphic is embedded.
	for side in [-1.,1.]:
		f.bar(-2.40+side*.025,4.49,-2.40+side*.37,4.57,3.386,.061,Color.WHITE)
		f.bar(-2.40+side*.37,4.57,-2.40+side*.37,3.99,3.386,.061,Color.WHITE)
		f.bar(-2.40+side*.37,3.99,-2.40+side*.025,3.91,3.386,.061,Color.WHITE)
	f.bar(-2.40,4.50,-2.40,3.91,3.386,.055,Color.WHITE)
	var apron_ground:float=region.altitude(Vector2(f.at(0.,0.,5.3).x,f.at(0.,0.,5.3).z))-base
	for i in 5:
		var z:=3.43+i*.39
		var y:float=lerpf(.70,apron_ground+.10,float(i)/4.)
		f.box(0.,y-.16,z,7.88+i*.16,.35,.48,GROUND.lightened(i*.016))
		f.box(0.,y+.014,z+.226,7.9+i*.16,.029,.035,Color("a5a7a2"))
	for x in [-3.7,-1.62,1.62,3.7]:
		for i in 3:
			var z:=3.46+i*.81
			var y:float=lerpf(.68,apron_ground+.15,float(i)*.5)
			f.box(x,y+.56,z,.056,1.09,.056,METAL)
		f.tube(Vector3(x,1.73,3.48),Vector3(x,apron_ground+1.20,5.10),.032,METAL)
		f.tube(Vector3(x,1.54,3.48),Vector3(x,apron_ground+.99,5.10),.024,METAL)
	# Visible accessible landing beside the porch, approximate slope and ends.
	access_ramp(f,region)
	for step in 5:
		var z:=5.15+step*2.08
		var a:Vector3=f.at(-5.,0.,z)
		var c:Vector3=f.at(5.5,0.,z)
		var d:Vector3=f.at(5.5,0.,z+2.10)
		var e:Vector3=f.at(-5.,0.,z+2.10)
		b.kind=Vector2(10,0)
		b.tint=GROUND
		b.quad(region.point(Vector2(a.x,a.z),.042),region.point(Vector2(c.x,c.z),.042),
			region.point(Vector2(d.x,d.z),.042),region.point(Vector2(e.x,e.z),.042),Vector3.UP,
			Vector2(0.,z),Vector2(10.5,z+2.10))

static func access_ramp(f,region):
	var a:Vector3=f.at(3.86,.69,3.12)
	var d:Vector3=f.at(12.25,0.,3.12)
	d.y=region.altitude(Vector2(d.x,d.z))+.10
	var inward:Vector3=f.normal*1.48
	f.b.kind=Vector2(4,0)
	f.b.tint=GROUND
	f.b.quad(a-inward,a+inward,d+inward,d-inward,Vector3.UP)
	for side in [-1.,1.]:
		for i in range(6):
			var point:Vector3=a.lerp(d,float(i)/5.)+inward*side
			f.b.box(point+Vector3.UP*.52,Vector3(.046,1.08,.046),METAL)
		F.Models.limb(f.b,a+inward*side+Vector3.UP*1.03,d+inward*side+Vector3.UP*1.03,.027,.027,METAL)
