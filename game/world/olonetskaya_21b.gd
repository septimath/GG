extends RefCounted
## The one-storey timber pavilion, not the neighboring garages or apartment tower.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-1,6)
const RING=[6.6,1590.0,-11.2,1589.6,-11.5,1601.7,6.3,1602.]
const CENTER=Vector2(-2.45,1595.825)
const KEY="6.6,1590.0"
const EAVES=3.19
const TOP=4.40
const WOOD=Color("9d6b41")
const PLINTH=Color("776d60")
const TRIM=Color("644c39")
const ROOF=Color("95623c")
const GLASS=Color("596665")
const GABLE=Color("523e33")
const BRICK=Color("a15d46")
const MORTAR=Color("d0bca4")
const LETTER=Color("d8dfca")

static func matches(poly)->bool:
	if poly[0]!=4. or poly[1]!=0 or poly[3].size()!=1 or poly[3][0]!=4 or poly[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(poly[4][i],RING[i]):return false
	return true

static func build(b,entry:Dictionary,pts:PackedVector2Array,poly,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if key!=KEY or not matches(poly):return false
	var base:float=region.altitude(CENTER)
	var wood:=Color(edits.get(key,WOOD))
	entry.walls.append([[pts],key,wood,TOP])
	for i in 4:
		var a:=pts[i]
		var d:=pts[(i+1)%4]
		var m:=(a+d)*.5
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
		var w:=a.distance_to(d)
		var bottom:=minf(base,minf(region.altitude(a),region.altitude(d)))-base-.34
		f.panel(0.,(EAVES+bottom)*.5,0.,w,EAVES-bottom,wood)
		f.panel(0.,(.21+bottom)*.5,.021,w,.21-bottom,PLINTH)
		f.box(0.,EAVES-.026,.10,w+.055,.141,.264,TRIM)
		boards(f,w,wood,distant)
		if i==3:street(f,w,distant)
	roof(b,pts,base,distant)
	return true

static func boards(f,w:float,wood:Color,distant:bool):
	var step:=.24 if not distant else .50
	var count:=floori(w/step)
	for i in range(1,count):
		var x:=(float(i)/count-.5)*w
		var tint:=wood.darkened(.065+float(i%5)*.022)
		f.panel(x,1.67,.022,.022 if not distant else .032,2.90,tint)
		if not distant and i%4==0:
			f.panel(x-.080,1.673,.023,.104,2.88,wood.lightened(.032))

static func street(f,w:float,distant:bool):
	# The window starts toward the south end. The door is the single known entrance, north of centre.
	var left:=-w*.212
	var ww:=w*.443
	f.box(left,1.42,.057,ww+.16,1.62,.144,TRIM)
	f.panel(left,1.42,.133,ww,1.47,GLASS,6,0.,Vector2(2.41,1.1))
	f.box(left,.622,.137,ww+.27,.074,.301,TRIM.darkened(.19))
	if not distant:
		for k in [-.32,-.09,.16,.34]:
			f.panel(left+ww*k,1.42,.142,.086,1.47,TRIM)
		f.panel(left,2.046,.147,ww,.071,TRIM)
	var door:=w*.229
	var portal_w:=2.26
	var z:=.30
	f.box(door,1.319,.143,portal_w+.69,2.66,.315,MORTAR.darkened(.14))
	f.panel(door,1.32,z,portal_w,2.58,GABLE)
	f.panel(door,1.30,z+.014,portal_w-.26,2.49,GABLE.darkened(.15))
	for side in [-1.,1.]:
		var x:float=door+side*(portal_w*.50+.158)
		f.box(x,1.32,.212,.363,2.65,.39,BRICK)
		if not distant:
			for row in 17:
				var y:=.08+float(row)*.144
				f.panel(x,y,.415,.36,.019,MORTAR)
				f.panel(x+(-.067 if row%2==0 else .054),y+.072,.417,.018,.144,MORTAR)
			f.box(x,.109,.215,.413,.219,.43,PLINTH)
		f.panel(door+side*.485,1.42,z+.024,.828,1.38,GLASS.darkened(.37),6)
		f.panel(door+side*.501,.325,z+.029,.684,.586,GABLE.lightened(.10))
		if not distant:
			f.panel(door+side*.485,1.62,z+.032,.827,.054,TRIM)
			f.panel(door+side*.12,1.19,z+.041,.036,.28,LETTER.darkened(.32))
	f.box(door,.045,.48,portal_w+.21,.09,.88,PLINTH)
	canopy(f,door,distant)

static func canopy(f,x:float,distant:bool):
	var w:=1.54
	var h:=.73
	var y:=2.63
	var front:=.89
	var back:=.030
	var a:Vector3=f.at(x-w,y,front)
	var d:Vector3=f.at(x+w,y,front)
	var top:Vector3=f.at(x,y+h,front)
	var ab:Vector3=f.at(x-w,y,back)
	var db:Vector3=f.at(x+w,y,back)
	var tb:Vector3=f.at(x,y+h,back)
	f.b.kind=Vector2(4,0)
	f.b.tint=GABLE
	f.b.tri(a,d,top)
	f.b.tint=ROOF.darkened(.21)
	f.b.tri(a,top,tb)
	f.b.tri(a,tb,ab)
	f.b.tri(top,d,db)
	f.b.tri(top,db,tb)
	f.bar(x-w,y,x,y+h,front+.017,.10,TRIM.lightened(.18))
	f.bar(x,y+h,x+w,y,front+.017,.10,TRIM.lightened(.18))
	f.bar(x-w,y,x+w,y,front+.037,.092,TRIM)
	var arc:=[[-1.11,0.],[-.76,.29],[-.38,.44],[0.,.50],[.38,.44],[.76,.29],[1.11,0.]]
	for i in range(1,arc.size()):
		f.bar(x+arc[i-1][0],y+arc[i-1][1],x+arc[i][0],y+arc[i][1],front+.041,.040,TRIM.lightened(.23))
	if not distant:
		f.word(x,y+.231,front+.046,"Mr. Mangal",.222,1.61,LETTER)

static func roof(b,ring:PackedVector2Array,base:float,distant:bool):
	var p:=PackedVector3Array()
	for i in 4:
		var xy:=ring[i]+(ring[i]-CENTER).normalized()*.36
		p.append(Vector3(xy.x,base+EAVES,xy.y))
	var east:=(p[0]+p[3])*.5
	var west:=(p[1]+p[2])*.5
	var run:=(east-west).normalized()
	var r:=east-run*2.55+Vector3.UP*(TOP-EAVES)
	var l:=west+run*2.55+Vector3.UP*(TOP-EAVES)
	b.kind=Vector2(4,0)
	b.tint=ROOF
	b.tri(p[0],p[1],r)
	b.tri(p[1],l,r)
	b.tri(p[1],p[2],l)
	b.tint=ROOF.darkened(.074)
	b.tri(p[2],p[3],r)
	b.tri(p[2],r,l)
	b.tri(p[3],p[0],r)
	if distant:return
	# Fine standing courses only on the documented street-facing hip.
	for k in range(1,6):
		var s:=float(k)/6.
		var a:=p[3].lerp(r,s)+Vector3.UP*.007
		var d:=p[0].lerp(r,s)+Vector3.UP*.007
		var ab:=p[3].lerp(r,s+.009)+Vector3.UP*.007
		var db:=p[0].lerp(r,s+.009)+Vector3.UP*.007
		b.tint=ROOF.darkened(.105)
		b.quad(a,d,db,ab,(d-a).cross(ab-a).normalized())
