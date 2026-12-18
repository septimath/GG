extends RefCounted
## Separate named records and architectural profiles. No globally guessed school.
const F=preload("res://world/street_frame.gd")
const Dekabristov=preload("res://world/school962_dekabristov.gd")
const B25="school1411-bestuzhevyh25b"
const O11="school950-otradnaya11b"
const S33="school962-sannikova"
const Sannikova=preload("res://world/school962_sannikova.gd")
const D84="school962-dekabristov8k4"
const B1="school1411-bestuzhevyh1"
const B23="school1411-bestuzhevyh23"
const A42="school1411-altufyevskoye42b"
const P={
	B25:{"cell":Vector2i(-2,-1),"head":[-406.2,-215.0,-400.5,-193.9],"rings":[12],"height":11.,"base":Vector2(-394.4,-179.),"view":Vector2(-386.9,-151.0),"look":Vector2(-394.4,-179.),"door":4,"floors":3,"profile":0,"body":"deded3","trim":"934f44","plinth":"9b6973"},
	O11:{"cell":Vector2i(-2,5),"head":[-361.3,1447.9,-359.6,1454.3],"rings":[16],"height":11.,"base":Vector2(-356.,1453.2),"view":Vector2(-365.50,1480.20),"look":Vector2(-356.,1453.2),"door":2,"floors":3,"profile":1,"body":"e6dbc3","trim":"ba7771","plinth":"7d6a62"},
	S33:{"cell":Vector2i(-7,4),"head":[-1725.6,1164.8,-1715.2,1164.8],"rings":[12,4],"height":11.,"base":Vector2(-1690.,1166.),"view":Vector2(-1690.,1190.),"look":Vector2(-1690.,1166.),"door":-1,"floors":3,"profile":2,"body":"d1d3c8","trim":"c8bf77","plinth":"424944","bridge":[-1682.4,1161.8,-1697.5,1162.1],"bridge_x":Vector2(-1697.5,-1682.4),"bridge_z":Vector2(1161.8,1172.)},
	D84:{"cell":Vector2i(-6,2),"head":[-1508.8,746.0,-1499.1,745.6],"rings":[12,4],"height":11.,"base":Vector2(-1474.,746.),"view":Vector2(-1473.,780.),"look":Vector2(-1473.,746.),"door":-1,"floors":3,"profile":2,"body":"dce2dd","trim":"77aab8","plinth":"444d50","bridge":[-1466.,741.3,-1481.4,741.3],"bridge_x":Vector2(-1481.4,-1466.),"bridge_z":Vector2(741.,751.7)},
	B1:{"cell":Vector2i(-6,0),"head":[-1475.3,89.3,-1512.9,128.8],"rings":[12],"height":11.,"base":Vector2(-1462.78,149.93),"view":Vector2(-1439.7,172.0),"look":Vector2(-1462.78,149.93),"door":7,"door_x":-4.87,"floors":3,"profile":0,"body":"e1e3de","trim":"974d42","plinth":"a6b5aa","portico":"464d4b","portal_brick":"9b5142","rails":"4a7c68","ramp_sign":1.,"sill":"d9aa2d","gate_number":"1","gate_style":1},
	B23:{"cell":Vector2i(-3,-1),"head":[-648.8,-249.5,-646.1,-227.7],"rings":[12],"height":11.,"base":Vector2(-639.79,-212.12),"view":Vector2(-636.0,-179.2),"look":Vector2(-639.79,-212.12),"door":4,"door_x":1.43,"floors":3,"profile":0,"body":"e0e2dc","trim":"a95547","plinth":"9b5b58","portico":"8e3d3b","portal_brick":"dedfd8","rails":"b8a260","ramp_sign":-1.,"sill":"e1b747","gate_number":"23","gate_style":2},
	A42:{"cell":Vector2i(-8,-2),"head":[-1898.5,-301.4,-1897.8,-317.2],"rings":[24],"height":11.,"base":Vector2(-1933.,-303.3),"view":Vector2(-1935.2,-268.5),"look":Vector2(-1933.,-303.3),"door":0,"door_x":-1.01,"floors":3,"profile":0,"body":"e0ded2","trim":"bdafa0","plinth":"a57369","portico":"4d3e34","portal_brick":"a28963","rails":"a99d68","sill":"e0b738","gate_number":"42Б","gate_street":"Алтуфьевское ш.","gate_style":3,"upper_trim":false},
}
const PER_CELL={
	Vector2i(-6,0):B1,Vector2i(-3,-1):B23,Vector2i(-8,-2):A42,
	Vector2i(-2,-1):B25,Vector2i(-2,5):O11,Vector2i(-7,4):S33,Vector2i(-6,2):D84
}
const O11_PARTS=[
	[4.,4,[-352.6,1452.2,-354.2,1446.2],1,0],
	[4.,4,[-362.6,1432.5,-367.0,1415.7],1,-1],
	[8.,8,[-374.0,1414.4,-373.0,1417.4],2,-1],
	[11.,4,[-327.8,1439.2,-331.8,1424.1],3,-1],
]
const WHITE=Color("e7e8df")
const GLASS=Color("688389")
const GRAPHITE=Color("3b494a")
const GREEN=Color("518577")
const PAVING=Color("838079")

static func matches(poly,record:Dictionary)->bool:
	if poly[0]!=record.height or poly[1]!=0. or poly[3].size()!=record.rings.size(): return false
	for i in poly[3].size():
		if int(poly[3][i])!=record.rings[i]: return false
	return poly[4].slice(0,4)==record.head

static func bands(f,x:float,y:float,w:float,h:float,count:int,shade:Color):
	f.panel(x,y,.079,w+.065,h+.068,WHITE)
	f.panel(x,y,.120,w,h-.079,shade,6)
	for j in range(1,count):
		f.panel(x+w*(float(j)/count-.5),y,.173,.056,h-.04,WHITE)
	f.panel(x,y+h*.224,.173,w,.054,WHITE)

static func apply(id:Vector2i,b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	if not PER_CELL.has(id): return polys
	var config:Dictionary=P[PER_CELL[id]]
	var body:=[]
	var bridge:=[]
	for p in polys:
		if matches(p,config): body=p
		elif config.has("bridge") and p[0]==11. and p[1]==3. and p[3].size()==1 and p[3][0]==4 and p[4].slice(0,4)==config.bridge:
			bridge=p
	if body.is_empty() or (config.has("bridge") and bridge.is_empty()): return polys
	if PER_CELL[id]==D84: return Dekabristov.build(b,entry,body,bridge,polys,region,edits,config,distant,letters)
	if PER_CELL[id]==O11: return o11_wings(b,entry,body,polys,region,edits,config,distant,letters)
	if PER_CELL[id]==A42: return alt42_wings(b,entry,body,polys,region,edits,config,distant,letters)
	var points:=PackedVector2Array()
	for j in range(0,body[4].size(),2): points.append(Vector2(body[4][j],body[4][j+1]))
	var rings:Array=[points.slice(0,int(body[3][0]))]
	if body[3].size()>1: rings.append(points.slice(int(body[3][0])))
	var key:="%.1f,%.1f"%[points[0].x,points[0].y]
	var paint:=Color(edits.get(key,config.body))
	var trim:=Color(config.trim)
	var datum:float=region.altitude(config.base)
	for ring_id in rings.size():
		var ring:PackedVector2Array=rings[ring_id]
		for i in ring.size():
			if PER_CELL[id]==S33: Sannikova.face(b,region,ring,i,ring_id!=0,datum,paint,config,distant,letters,entry)
			else: face(b,entry,region,ring,i,ring_id!=0,datum,paint,trim,config,distant,letters)
	if entry.has("school_panes"): Sannikova.finish_glass(entry)
	var solids:Array=rings
	if not bridge.is_empty():
		var bx:Vector2=config.bridge_x
		var bz:Vector2=config.bridge_z
		# Clip a continuous opening from the courtyard to beyond the south
		# exterior. The rendered roof remains over the two upper storeys.
		var inner:PackedVector2Array=rings[1]
		var opening:=PackedVector2Array([
			inner[0],inner[1],inner[2],inner[3]])
		var cut:=PackedVector2Array([Vector2(bx.x,bz.x-.5),Vector2(bx.x,bz.y+2.0),
			Vector2(bx.y,bz.y+2.),Vector2(bx.y,bz.x-.50)])
		var merged:=Geometry2D.merge_polygons(opening,cut)
		if merged.size()==1:
			var split:=Geometry2D.clip_polygons(rings[0],merged[0])
			if split.size()==1: solids=[split[0]]
		if PER_CELL[id]==S33:
			Sannikova.bridge(b,entry,region,config,datum,paint,distant)
			if not distant:
				# Reuse the non-shadow-casting detail batch, or the supplied standalone test batch.
				Sannikova.court(entry.get("detail",b),region,rings[1],config,b.paving)
				entry.sannikova_hedges=Sannikova.approach_hedges(config)
		else:
			var mid:=Vector2((bx.x+bx.y)*.5,(bz.x+bz.y)*.5)
			b.box(Vector3(mid.x,datum+3.02,mid.y),Vector3(bx.y-bx.x,.28,bz.y-bz.x),paint)
			for x in [bx.x+.38,bx.y-.38]:
				for z in [bz.x+.35,bz.y-.36]:
					b.box(Vector3(x,datum+1.50,z),Vector3(.42,3.04,.43),paint.darkened(.14))
					if not distant:
						preload("res://world/street_solids.gd").put(entry.solids,Vector2(x,z),.23)
			if not distant: court(b,region,rings[1])
	entry.walls.append([solids,key,paint,body[0]])
	var indices:Array=body[5]
	b.kind=Vector2(4,0)
	b.tint=Color("6b7475")
	for j in range(0,indices.size(),3):
		var a:=points[int(indices[j])]
		var c:=points[int(indices[j+1])]
		var d:=points[int(indices[j+2])]
		b.tri(Vector3(a.x,datum+body[0],a.y),Vector3(c.x,datum+body[0],c.y),Vector3(d.x,datum+body[0],d.y))
	return polys.filter(func(p):return p!=body and p!=bridge)

static func o11_wings(b,entry,body,polys,region,edits,config:Dictionary,distant:bool,letters)->Array:
	var selected:Array=[]
	for signature in O11_PARTS:
		for poly in polys:
			if poly[0]==signature[0] and poly[1]==0. and poly[3].size()==1 and int(poly[3][0])==signature[1] and poly[4].slice(0,4)==signature[2]:
				selected.append(poly)
				break
	if selected.size()!=O11_PARTS.size(): return polys
	var altitude:float=region.altitude(config.base)
	for poly in [body]+selected:
		var ring:=PackedVector2Array()
		for j in range(0,poly[4].size(),2): ring.append(Vector2(poly[4][j],poly[4][j+1]))
		var key:="%.1f,%.1f"%[ring[0].x,ring[0].y]
		var paint:=Color(edits.get(key,config.body))
		var index:=selected.find(poly)
		entry.walls.append([[ring],key,paint,poly[0]])
		if index<0: continue
		var info:=config.duplicate()
		info.height=poly[0]
		info.floors=O11_PARTS[index][3]
		info.door=O11_PARTS[index][4]
		for j in ring.size():
			face(b,entry,region,ring,j,false,altitude,paint,Color(config.trim),info,distant,letters)
		b.kind=Vector2(4,0)
		b.tint=Color("6b7475")
		var indices:Array=poly[5]
		var cap:float=altitude+poly[0]
		for j in range(0,indices.size(),3):
			var a:=ring[int(indices[j])]
			var c:=ring[int(indices[j+1])]
			var d:=ring[int(indices[j+2])]
			b.tri(Vector3(a.x,cap,a.y),Vector3(c.x,cap,c.y),Vector3(d.x,cap,d.y))
	return polys.filter(func(p):return p!=body and not selected.has(p))

static func alt42_wings(b,entry,body,polys,region,edits,config:Dictionary,distant:bool,letters)->Array:
	var rear:Array=[]
	var neck:Array=[]
	for poly in polys:
		if poly[0]==8. and poly[3].size()==1 and int(poly[3][0])==8 and poly[4].slice(0,4)==[-1933.3,-335.3,-1926.6,-334.9]: rear=poly
		if poly[0]==4. and poly[3].size()==1 and int(poly[3][0])==4 and poly[4].slice(0,4)==[-1928.3,-334.9,-1931.7,-334.9]: neck=poly
	if rear.is_empty() or neck.is_empty(): return polys
	var full:=ring_points(body)
	var front:=full.slice(0,7)
	front.append_array(full.slice(17))
	var key:="%.1f,%.1f"%[full[0].x,full[0].y]
	var paint:=Color(edits.get(key,config.body))
	var trim:=Color(config.trim)
	var datum:float=region.altitude(config.base)
	entry.walls.append([[full],key,paint,body[0]])
	for poly in [body,rear,neck]:
		var ring:=front if poly==body else ring_points(poly)
		var detail:=config.duplicate()
		detail.height=poly[0]
		detail.floors={4.:1,8.:2,11.:3}[poly[0]]
		if poly!=body: detail.door=-1
		for j in ring.size():
			face(b,entry,region,ring,j,false,datum,paint,trim,detail,distant,letters)
		var roof:=Geometry2D.triangulate_polygon(ring)
		var roof_y:float=datum+poly[0]
		b.kind=Vector2(4,0)
		b.tint=Color("6e7270")
		for j in range(0,roof.size(),3):
			var a:=ring[roof[j]]
			var c:=ring[roof[j+1]]
			var d:=ring[roof[j+2]]
			b.tri(Vector3(a.x,roof_y,a.y),Vector3(c.x,roof_y,c.y),Vector3(d.x,roof_y,d.y))
	return polys.filter(func(poly):return poly!=body and poly!=rear and poly!=neck)

static func ring_points(poly)->PackedVector2Array:
	var result:=PackedVector2Array()
	for j in range(0,poly[4].size(),2): result.append(Vector2(poly[4][j],poly[4][j+1]))
	return result

static func face(b,entry,region,ring:PackedVector2Array,i:int,inside:bool,datum:float,paint:Color,trim:Color,config:Dictionary,distant:bool,letters):
	var a:=ring[i-1]
	var d:=ring[i]
	var delta:=d-a
	var w:=delta.length()
	if w<.14: return
	var n:=Vector2(delta.y,-delta.x)/w
	var center:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(center+n*.16,ring)!=inside: n=-n
	var f=F.new(b,Vector3(center.x,datum,center.y),atan2(n.x,n.y),letters if not distant else null)
	var lo:float=minf(region.altitude(a),region.altitude(d))-datum-.20
	var h:float=config.height
	var pitch:float=h/int(config.floors)
	var plinth:=Color(config.plinth)
	var depth:=1.23 if int(config.profile)==0 else .68
	var bx:Vector2=config.get("bridge_x",Vector2.ZERO)
	var bz:Vector2=config.get("bridge_z",Vector2.ZERO)
	var gallery:bool=config.has("bridge") and absf(delta.y)<1.5 and minf(a.x,d.x)<bx.x and maxf(a.x,d.x)>bx.y and absf(center.y-(bz.x if inside else bz.y))<1.4
	var opening:float=(bx.x+bx.y)*.5
	if gallery:
		var x:float=(opening-center.x)*f.right.x
		var l:=x-(bx.y-bx.x)*.5
		var r:=x+(bx.y-bx.x)*.5
		f.panel(0.,(h+3.06)*.5,0.,w,h-3.06,paint)
		f.panel((-w*.5+l)*.5,(lo+3.06)*.5,0.,l+w*.5,3.06-lo,paint)
		f.panel((w*.5+r)*.5,(lo+3.06)*.5,0.,w*.5-r,3.06-lo,paint)
	else:
		f.panel(0.,(h+lo)*.5,0.,w,h-lo,paint)
		f.panel(0.,(lo+depth)*.5,.030,w,depth-lo,plinth)
	f.box(0.,h-.14,.033,w,.20,.28,paint.lightened(.07))
	if w<8.:
		if config.door==i and not inside: entrance(f,0.,config,region)
		elif config.profile==2 and w>2.: f.panel(0.,(h+.68)*.5,.048,w-.23,h-.68,trim)
		return
	var bay:=2.62 if config.profile==0 else (3.05 if config.profile==1 else 2.81)
	var count:=maxi(1,roundi(w/bay))
	var span:=w/count
	var is_gate:bool=i==config.door and not inside
	var offset:=float(config.get("door_x",0.))
	for j in count:
		var x:=span*(j+.5-count*.5)
		match int(config.profile):
			1: f.panel(x-span*.48,h*.5+.07,.051,.40,h-.37,trim)
			2:
				f.panel(x-span*.47,h*.5+.33,.078,.12,h-.69,paint.lightened(.075))
				if j==0 or j==count-1: f.panel(x-span*.41,h*.5+.36,.060,span*.155,h-.74,trim)
		for k in int(config.floors):
			var y:=.33+(k+.51)*pitch
			if k==0 and ((is_gate and absf(x-offset)<2.50) or (gallery and absf(f.at(x,0.,0.).x-opening)<(bx.y-bx.x)*.5)): continue
			if int(config.profile)==0 and k>0 and config.get("upper_trim",true):
				f.panel(x,y-1.14,.072,span*.58,.65,trim)
			if int(config.profile)==2:
				f.panel(x,y+.079,.061,span*.86,2.13,paint.lightened(.06))
				if k==2: f.panel(x,h-.49,.055,span*.83,.42,trim.lightened(.28))
			bands(f,x,y,span*(.61 if config.profile==0 else .72),1.75,2 if config.profile==0 else 3,GLASS)
	if is_gate: entrance(f,offset,config,region)

static func entrance(f,x:float,config:Dictionary,region):
	var style:int=config.profile
	var near:bool=f.letters!=null
	var front:float=0.94 if style==1 else .53
	var paint:=Color(config.body)
	var mantle:=Color(config.get("portico","824e43" if style==0 else "ae4643"))
	var brick:=Color(config.get("portal_brick","b1884c"))
	var gate_style:=int(config.get("gate_style",0))
	var door_w:=4.75 if style==0 else 4.3
	if style==0:
		f.box(x,1.42,.46,door_w+.32,2.88,.83,brick)
		f.panel(x,1.68,.894,door_w+.12,2.31,Color("4c5b4d") if gate_style==0 else WHITE)
	else:
		f.box(x,1.38,.56,door_w+.23,2.82,1.13,WHITE)
		f.panel(x,1.57,1.153,door_w-.14,2.18,GLASS,6)
	for j in [-1.,1.]:
		var gap:float=j*door_w*.24
		f.panel(x+gap,1.49,front+.39,1.58,2.07,GLASS,6)
		f.box(x+gap,1.50,front+.43,.073,2.04,.055,WHITE)
		f.box(x+gap,2.41,front+.44,1.66,.075,.059,WHITE)
	f.box(x,3.12,1.26,door_w+1.16,.43,2.55,mantle)
	f.box(x,3.34,1.26,door_w+1.21,.06,2.62,paint.darkened(.33))
	var edge:=Color(config.get("sill","e2a828" if style==0 else "b59d60"))
	for j in 4:
		var z:=1.18+j*.405
		var y:=.44-j*.139
		f.box(x,y-.05,z,door_w+.68,.24,.51,Color("91524a") if gate_style==2 else PAVING)
		f.box(x,y-.011,z+.264,door_w+.67,.04,.044,edge)
	if not near: return
	if style==0:
		f.panel(x,3.46,2.58,1.54,.60,Color("325489"))
		f.word(x,3.44,2.617,"№ 1411",.266,1.39,WHITE)
		if gate_style==0:
			f.word(x,2.66,1.06,"Добро пожаловать!",.225,3.67,Color("5e6e36"))
		else:
			f.plate(x-2.6,2.37,1.10,config.gate_number,config.get("gate_street","Бестужевых"))
	else:
		f.panel(x+.28,2.81,1.164,1.48,.278,Color("436aaa"))
		f.word(x+.28,2.81,1.2,"ШКОЛА № 950",.19,1.38,WHITE)
	var sign_:float=config.get("ramp_sign",1.)
	var railing:=Color(config.get("rails","518577" if style==0 else "bcb075"))
	var deck:Vector3=f.at(x+sign_*door_w*.55,.53,2.04)
	var tail:Vector3=f.at(x+sign_*(door_w*.55+5.20),0.,2.04)
	tail.y=region.altitude(Vector2(tail.x,tail.z))+.07
	var v:Vector3=f.normal*1.01
	f.b.kind=Vector2(4,0)
	f.b.tint=PAVING
	if sign_>0.: f.b.quad(deck,deck+v,tail+v,tail,Vector3.UP)
	else: f.b.quad(tail,tail+v,deck+v,deck,Vector3.UP)
	for side in [Vector3.ZERO,v]:
		var a:Vector3=deck+side
		var d:Vector3=tail+side
		F.Models.limb(f.b,a+Vector3.UP*.91,d+Vector3.UP*.91,.037,.037,railing)
		for j in 6:
			var q:Vector3=a.lerp(d,j/5.)
			f.b.box(q+Vector3.UP*.46,Vector3(.052,.93,.053),railing)
	for i in 7:
		var z:=1.75+i*2.05
		var a:Vector3=f.at(x-2.29,0.,z)
		var c:Vector3=f.at(x+2.29,0.,z)
		var d:Vector3=f.at(x+2.29,0.,z+2.07)
		var e:Vector3=f.at(x-2.29,0.,z+2.07)
		f.b.kind=Vector2(22,0)
		f.b.tint=PAVING
		f.b.quad(region.point(Vector2(a.x,a.z),.118),region.point(Vector2(c.x,c.z),.118),region.point(Vector2(d.x,d.z),.118),region.point(Vector2(e.x,e.z),.118),Vector3.UP)
		if f.b.paving!=null: f.b.paving.append([Vector2((a.x+d.x)*.5,(a.z+d.z)*.5),Vector2(2.29,1.06),f.yaw])

static func court(b,region,ring:PackedVector2Array):
	for i in 8:
		var s:=i/8.
		var t:=(i+1)/8.
		var p:=ring[0].lerp(ring[1],s)
		var q:=ring[3].lerp(ring[2],s)
		var u:=ring[3].lerp(ring[2],t)
		var v:=ring[0].lerp(ring[1],t)
		for j in 8:
			var a:=p.lerp(q,j/8.)
			var c:=p.lerp(q,(j+1)/8.)
			var d:=v.lerp(u,(j+1)/8.)
			var e:=v.lerp(u,j/8.)
			b.kind=Vector2(22,0)
			b.tint=PAVING
			b.quad(region.point(a,.126),region.point(c,.126),region.point(d,.126),region.point(e,.126),Vector3.UP)
	if b.paving!=null:
		var center:=(ring[0]+ring[2])*.5
		b.paving.append([center,Vector2(ring[0].distance_to(ring[3]),ring[0].distance_to(ring[1]))*.51,0.])
