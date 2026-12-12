extends RefCounted
## Дом Малевич, Отрадная 4А. One cell owns both LODs of the same façade.
const CELL=Vector2i(-4,5)
const CENTER=Vector2(-829.,1370.9)
const VIEW=Vector2(-787.6,1333.1)
const WIDE=Vector2(-480.,900.)
const LOOK=Vector2(-829.,1370.9)
const OUTLINE=[Vector2(-756.,1396.3),Vector2(-887.3,1320.6),
	Vector2(-901.7,1345.7),Vector2(-770.7,1421.4)]
# Main extrusion and the duplicate raised part / podium record. Do not
# select the adjoining orange 11 m complex on the basis of colour or bounds.
const SIGNATURES=[[107.,4,Vector2(-756.,1396.3),"808080"],
	[107.,5,Vector2(-763.,1408.4),""],[11.,7,Vector2(-871.6,1346.),""]]
const GOLD=Color("c89f64")
const FRAME=Color("c4aa83")
const PODIUM=Color("6a4640")
const HEAD=107.
const BASE=11.8
const FRAME_WIDTH=2.3
const FLOORS=27

static func apply(id:Vector2i,b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool)->Array:
	if id!=CELL: return polys
	var matched:Array=[]
	for signature in SIGNATURES:
		var found:Array=[]
		for p in polys:
			if p[0]==signature[0] and p[1]==0 and p[2]==signature[3] and p[3].size()==1 and p[3][0]==signature[1] and Vector2(p[4][0],p[4][1])==signature[2]:
				found=p
				break
		if found.is_empty(): return polys
		matched.append(found)
	var key:="%.1f,%.1f"%[matched[0][4][0],matched[0][4][1]]
	for p in matched:
		var points:=PackedVector2Array()
		for i in range(0,p[4].size(),2): points.append(Vector2(p[4][i],p[4][i+1]))
		var pk:="%.1f,%.1f"%[p[4][0],p[4][1]]
		entry.walls.append([[points],pk,Color(edits.get(pk,GOLD if p[0]==107. else PODIUM)),p[0]])
	draw(b,region,Color(edits.get(key,GOLD)),distant)
	return polys.filter(func(p): return not matched.has(p))

static func rect(b,a:Vector3,edge:Vector3,n:Vector3,from:Vector2,to:Vector2,uv0:Vector2,uv1:Vector2):
	var p:=a+edge*from.x+Vector3.UP*from.y
	var q:=a+edge*to.x+Vector3.UP*from.y
	var rise:=Vector3.UP*(to.y-from.y)
	b.quad(q,p,p+rise,q+rise,n,Vector2(uv1.x,uv0.y),Vector2(uv0.x,uv1.y))

static func draw(b,region,paint:Color,distant:bool):
	var datum:float=region.altitude(CENTER)
	for i in 4:
		var p:Vector2=OUTLINE[i]
		var q:Vector2=OUTLINE[(i+1)%4]
		var w:=p.distance_to(q)
		var side:=i%2==1
		var num:=roundi((w-FRAME_WIDTH*2.)/(3.66 if side else 3.92))
		var a:=Vector3(p.x,datum,p.y)
		var edge:=Vector3(q.x-p.x,0.,q.y-p.y).normalized()
		var n:=edge.cross(Vector3.UP)
		var lowest:float=minf(region.altitude(p),region.altitude(q))-datum-.42
		# Sockle: dark brick and brick piers around two rows of tall glazing.
		b.kind=Vector2(25.,0.)
		b.tint=PODIUM
		rect(b,a,edge,n,Vector2(0.,lowest),Vector2(w,BASE),Vector2(0.,lowest/5.06),Vector2(roundf(w/4.35),BASE/5.06))
		var upstairs:=a+n*.045
		b.kind=Vector2(23.,float(i))
		b.tint=paint
		rect(b,upstairs,edge,n,Vector2(FRAME_WIDTH,BASE),Vector2(w-FRAME_WIDTH,HEAD-3.),Vector2.ZERO,Vector2(num,FLOORS))
		# Broad champagne picture frame sits forward of the embossed surface.
		b.kind=Vector2(24.,0.)
		b.tint=FRAME
		upstairs+=n*.41
		rect(b,upstairs,edge,n,Vector2(0.,BASE-.48),Vector2(FRAME_WIDTH,HEAD),Vector2.ZERO,Vector2(1.,(HEAD-BASE)*1.15))
		rect(b,upstairs,edge,n,Vector2(w-FRAME_WIDTH,BASE-.48),Vector2(w,HEAD),Vector2.ZERO,Vector2(1.,(HEAD-BASE)*1.15))
		rect(b,upstairs,edge,n,Vector2(FRAME_WIDTH,HEAD-3.),Vector2(w-FRAME_WIDTH,HEAD),Vector2.ZERO,Vector2(w/1.45,4.))
		rect(b,upstairs,edge,n,Vector2(FRAME_WIDTH,BASE-.48),Vector2(w-FRAME_WIDTH,BASE+.18),Vector2.ZERO,Vector2(w/1.45,1.))
		var yaw:=atan2(-edge.z,edge.x)
		b.box(a+edge*w*.5+n*.08+Vector3.UP*(BASE-.38),Vector3(w+.7,.48,1.17),Color("90908a"),yaw)
		b.box(a+edge*w*.5+n*.16+Vector3.UP*(HEAD-.02),Vector3(w+.8,.26,.95),FRAME,yaw)
		if distant: continue
		# Physical folds where the lower gold courses meet the façade frame.
		# Higher courses use the same screen-filtered triangle pattern at both LODs.
		for j in range(0,num,2):
			var bay:float=(w-2.*FRAME_WIDTH)/num
			var x:=FRAME_WIDTH+(j+.22)*bay
			for floor_id in [0,1,2,3]:
				var y:float=BASE+(.05+float(floor_id))*(HEAD-3.-BASE)/FLOORS
				var v:=upstairs-n*.40+edge*x+Vector3.UP*y
				b.kind=Vector2(4.,0.)
				b.tint=paint.darkened(.18)
				b.tri(v,v+edge*bay*.52,v+edge*bay*.28+n*.24+Vector3.UP*.34)
				b.tint=paint.lightened(.13)
				b.tri(v,v+edge*bay*.28+n*.24+Vector3.UP*.34,v+Vector3.UP*.72)
		if not side:
			for j in [0.17,.50,.83]:
				var lobby:=a+edge*w*float(j)+n*.95
				b.box(lobby+Vector3.UP*5.25,Vector3(5.1,.27,2.5),Color("8e7958"),yaw)
				for s in [-2.27,2.27]:
					b.box(lobby+edge*float(s)+Vector3.UP*2.68,Vector3(.18,5.04,.25),PODIUM,yaw)
	# Match the shared façade top across both detail levels, not the terrain slope.
	b.kind=Vector2(4.,0.)
	b.tint=Color("77736b")
	var r:Array[Vector3]=[]
	for p in OUTLINE: r.append(Vector3(p.x,datum+HEAD,p.y))
	b.quad(r[3],r[2],r[1],r[0],Vector3.UP)
