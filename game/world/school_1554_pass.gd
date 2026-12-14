extends RefCounted
## Photo-checked exterior overlays on three exact baked school footprints.
## The ground profile, wall hulls and roof tessellation remain data-driven.
const Frame=preload("res://world/street_frame.gd")
const WallProfiles=preload("res://world/school_address_pass.gd")
const SEVERNY="school1554-severny4a"
const MUSOR="school1554-musorgskogo11g"
const PESTEL="school1554-pestelya8g"
const P={
	SEVERNY:{"cell":Vector2i(-3,1),"head":[-631.,503.4,-630.3,502.4],"rings":[24],"height":11.,"floors":3,"edge":16,"view":Vector2(-611.78,483.91),"look":Vector2(-622.1,502.2),"paint":"e4dfd4","trim":"b19a91","plinth":"694d50","number":"4А"},
	MUSOR:{"cell":Vector2i(0,1),"head":[133.3,492.,114.8,497.7],"rings":[12],"height":11.,"floors":3,"edge":10,"view":Vector2(175.,483.),"look":Vector2(149.2,492.15),"paint":"dfe3dc","trim":"789d9c","plinth":"41695e","number":"11Г"},
	PESTEL:{"cell":Vector2i(-1,2),"head":[-31.9,514.4,-27.6,530.2],"rings":[12],"height":15.,"floors":4,"edge":2,"view":Vector2(-58.5,508.4),"look":Vector2(-49.35,536.2),"paint":"dde4e0","trim":"539eb8","plinth":"3794b9","number":"8Г"},
}
const PER_CELL={Vector2i(-3,1):SEVERNY,Vector2i(0,1):MUSOR,Vector2i(-1,2):PESTEL}
const LIGHT=Color("e8e8dc")
const GLAZE=Color("64818a")
const ASPHALT=Color("777a75")
const NOSING=Color("dab556")

static func apply(id:Vector2i,b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	if not PER_CELL.has(id): return polys
	var name:String=PER_CELL[id]
	var cfg:Dictionary=P[name]
	for poly in polys:
		if not WallProfiles.matches(poly,cfg): continue
		var ring:=WallProfiles.ring_points(poly)
		var key:="%.1f,%.1f"%[ring[0].x,ring[0].y]
		var paint:=Color(edits.get(key,cfg.paint))
		var datum:float=region.altitude(cfg.look)
		entry.walls.append([[ring],key,paint,poly[0]])
		for i in ring.size():
			face(name,b,region,ring,i,datum,paint,cfg,distant,letters)
		var roof:Array=poly[5]
		b.kind=Vector2(4,0)
		b.tint=Color("646c6d") if name!=PESTEL else Color("687b82")
		for j in range(0,roof.size(),3):
			var a:=ring[roof[j]]
			var c:=ring[roof[j+1]]
			var d:=ring[roof[j+2]]
			b.tri(Vector3(a.x,datum+poly[0],a.y),Vector3(c.x,datum+poly[0],c.y),Vector3(d.x,datum+poly[0],d.y))
		return polys.filter(func(other):return other!=poly)
	return polys

static func face(name:String,b,region,ring:PackedVector2Array,i:int,datum:float,paint:Color,cfg:Dictionary,distant:bool,letters):
	var a:=ring[i-1]
	var d:=ring[i]
	var delta:=d-a
	var w:=delta.length()
	if w<.14: return
	var n:=Vector2(delta.y,-delta.x)/w
	var pt:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(pt+n*.16,ring): n=-n
	var f=Frame.new(b,Vector3(pt.x,datum,pt.y),atan2(n.x,n.y),null if distant else letters)
	var lo:float=minf(region.altitude(a),region.altitude(d))-datum-.20
	var h:float=cfg.height
	var floors:int=cfg.floors
	var trim:=Color(cfg.trim)
	var plinth:=Color(cfg.plinth)
	var gate:bool=i==cfg.edge
	var arched:=name==PESTEL
	f.panel(0.,(h+lo)*.5,0.,w,h-lo,paint)
	f.panel(0.,(lo+.88)*.5,.031,w,.88-lo,plinth)
	f.box(0.,h-.09,.047,w,.17,.16,paint.lightened(.09))
	if w<3.2: return
	var count:=maxi(1,roundi(w/(2.55 if not arched else 3.25)))
	var bay:=w/count
	var step:float=(h-.82)/floors
	for j in count:
		var x:=bay*(j+.5-count*.5)
		var side:bool=name==MUSOR and i in [3,5,9,11]
		if side and j!=0 and j!=count-1: continue
		if arched:
			f.panel(x-bay*.45,h*.5+.37,.080,.24,h-.85,paint.lightened(.10))
		for k in floors:
			var y:=.79+(k+.49)*step
			if gate and absf(x)<(7.5 if arched else 3.2) and k==0: continue
			if name==SEVERNY and i in [1,4,6,12,14,17] and j>0: continue
			var width:=bay*(.72 if arched else .60)
			var color:=GLAZE.lightened(.085) if (i*3+j*2+k)%5==0 else GLAZE
			if arched:
				f.panel(x,y-1.29,.053,width+.22,.56,trim)
				f.panel(x,y+1.14,.055,width+.23,.32,trim.darkened(.10))
			elif k>0 or name==MUSOR:
				f.panel(x,y-1.13,.063,width+.08,.60,trim)
			if distant:
				f.panel(x,y,.120,width,1.69 if not arched else 1.95,color,6)
			else:
				WallProfiles.bands(f,x,y,width,1.70 if not arched else 1.96,3 if arched else 2,color)
	if gate: portal(f,name,cfg,region,distant)

static func portal(f,name:String,cfg:Dictionary,region,distant:bool):
	var market:=name==PESTEL
	var s:=name==SEVERNY
	var green:=Color("3d6d63") if not s else Color("554848")
	var rail:=Color("3d817a")
	var deck:=.79 if market else .69
	var depth:=2.15 if market else 1.82
	var stairs:=7.45 if market else (6.05 if s else 7.15)
	var door_color:=Color("503f39") if s else Color("dadfd4")
	if market:
		var front:=3.35
		f.box(0.,3.21,front*.5,15.13,.24,front+.24,LIGHT)
		for i in 4:
			var x:float=(i-1.5)*4.90
			f.box(x,1.47,front,.38,2.95,.48,LIGHT)
			f.box(x,.35,front,.47,.72,.56,Color("5ca7bb"))
		for n in [-1,0,1]:
			var cx:float=n*4.90
			for t in 10:
				var a:=PI*t/10.
				var c:=PI*(t+1)/10.
				var left:Vector3=f.at(cx+2.28*cos(a),2.4+.77*sin(a),front+.026)
				var right:Vector3=f.at(cx+2.28*cos(c),2.4+.77*sin(c),front+.026)
				f.b.kind=Vector2(4,0)
				f.b.tint=LIGHT
				f.b.quad(left,right,Vector3(right.x,f.origin.y+3.18,right.z),Vector3(left.x,f.origin.y+3.18,left.z),f.normal)
				f.bar(cx+2.28*cos(a),2.40+.77*sin(a),cx+2.28*cos(c),2.40+.77*sin(c),front+.07,.30,LIGHT)
		f.box(0.,1.95,.20,5.14,3.86,.42,Color("4b9fb3"))
	else:
		f.box(0.,1.82,.45,stairs-.82,3.65,.92,green.darkened(.32) if s else LIGHT)
		f.box(0.,3.75,1.59,stairs+.76,.32,3.22,green)
		f.box(0.,3.56,1.59,stairs+.58,.073,3.16,Color("777871"))
		if not distant:
			for j in 17: f.box((j-8)*.38,3.50,1.62,.045,.041,3.06,green)
	var z:=.49 if market else .94
	for j in [-1.,1.]:
		f.panel(j*.99,deck+1.09,z,1.90,2.18,door_color)
		f.panel(j*.99,deck+1.50,z+.03,1.78,.85,GLAZE,6)
		f.box(j*.99,deck+1.12,z+.07,.064,2.15,.06,LIGHT if not s else door_color.darkened(.18))
		f.box(j*.64,deck+1.09,z+.10,.036,.205,.095,LIGHT)
	f.panel(0.,deck+2.48,z,3.91,.39,GLAZE,6)
	for j in 6:
		var y:float=deck*(1.-j/6.)
		var p:=depth+j*.32
		f.box(0.,y*.5,p,stairs,y,.39,ASPHALT)
		f.box(0.,y+.011,p+.202,stairs,.026,.047,NOSING)
	f.box(0.,deck*.5,depth*.5,stairs,deck,depth,ASPHALT)
	f.panel(0.,4.04 if not market else 3.70,(3.26 if not market else 3.52),1.21,.35,Color("356287"))
	f.word(0.,4.04 if not market else 3.70,3.29 if not market else 3.55,"ШКОЛА № 1554",.156,1.16,LIGHT)
	if distant: return
	f.plate(3.18,2.50,.108,cfg.number)
	for side in [-1.,1.]:
		var x:float=side*(stairs*.48)
		f.tube(Vector3(x,deck+.87,depth),Vector3(x,.90,depth+1.86),.034,rail)
		for j in 4:
			var u:=j/3.
			f.box(x,lerpf(deck,0.,u)+.43,depth+u*1.86,.051,.86,.051,rail)
	# A short approach uses the existing pavement atlas and does not add collision walls.
	for j in 4:
		var a:Vector3=f.at(-stairs*.51,0.,depth+1.99+j*1.62)
		var c:Vector3=f.at( stairs*.51,0.,depth+1.99+j*1.62)
		var d:Vector3=f.at( stairs*.51,0.,depth+1.99+(j+1)*1.62)
		var e:Vector3=f.at(-stairs*.51,0.,depth+1.99+(j+1)*1.62)
		f.b.kind=Vector2(22,0)
		f.b.tint=ASPHALT
		f.b.quad(region.point(Vector2(a.x,a.z),.10),region.point(Vector2(c.x,c.z),.10),region.point(Vector2(d.x,d.z),.10),region.point(Vector2(e.x,e.z),.10),Vector3.UP)
