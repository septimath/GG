extends RefCounted
## Address-scoped reconstruction for the built Green Park wings. See docs/greenpark.md.
# (height, first vertex, number of vertices, source colour) signatures;
# selector only succeeds when the full group is present in its compiled cell.
const SOURCES={
	Vector2i(0,6):[[41,261.6,1816.4,8,""],[44,177.8,1770.9,4,""],[44,176.1,1669.7,4,""],[44,89,1700.5,4,""],[44,87.4,1601.7,4,""],[52,209.3,1663.7,8,""],[66,217.7,1818.1,10,""],[74,174.1,1571.5,4,""],[74,86.7,1554.8,4,""],[74,118.8,1771.2,4,""],[75,117.2,1572.9,8,""],[75,89,1700.5,6,""],[75,86.7,1554.8,4,""],[75,177.8,1770.9,4,""],[81,259.9,1578.6,10,""]],
	Vector2i(1,6):[[41,319.9,1704.9,6,""],[52,273,1645.9,6,""],[66,303.5,1721,6,""],[81,296.4,1550.8,6,""]],
	Vector2i(0,7):[[41,192.9,1947.8,6,""],[66,192.9,1947.8,6,"ffffff"],
		[44,94.4,1882.8,4,""],[74,94.4,1882.8,4,"ffffff"],
		[74,48.2,1842.9,4,"ffffff"],[74,48.2,1842.9,4,""],
		[74,16.3,1847.9,4,"ffffff"],[74,16.3,1847.9,4,""]],
	Vector2i(1,7):[[41,328.3,1943.4,4,""],[66,325.6,1865.4,6,"ffffff"],[66,308.8,1865.7,4,""]]
}
# Cell-owned sections: source index for paint, storeys, height, courtyard, finish, optional outline.
# Coplanar splits use the same rounded endpoints. Different roof levels share a ground datum.
const SECTIONS={
	Vector2i(0,6):[
		[0,11,41,Vector2(267,1755),0],
		[5,14,52,Vector2(267,1611),1],
		[2,12,44,Vector2(124,1617),3],[3,12,44,Vector2(124,1730),3],[4,12,44,Vector2(124,1617),3],
		[1,12,44,Vector2(124,1730),3],[7,20,74,Vector2(124,1617),3],
		[8,20,74,Vector2(124,1617),3],[9,20,74,Vector2(124,1730),3],
	],
	Vector2i(1,6):[
		[0,11,41,Vector2(267,1755),0],
		[2,18,66,Vector2(267,1755),0,[305.5,1771.9,306.8,1815.1,323.6,1814.4,322.2,1771.2]],
		[1,14,52,Vector2(267,1611),1],
		[3,22,81,Vector2(267,1611),1,[296.4,1550.8,298.1,1594.3,313.8,1593.6,312.5,1550.4]]
	],
	Vector2i(0,7):[[0,11,41,Vector2(258,1916),2],
		[5,20,74,Vector2(40,1922),4],[7,20,74,Vector2(54,1849),6],
		[2,12,44,Vector2(39,1918),5]],
	Vector2i(1,7):[[0,11,41,Vector2(258,1916),2],[2,18,66,Vector2(258,1916),2]]
}
const PALETTE=["277375","429397","81aeb0","397c9a","5286a4","6c9dc0","a2bfce","4c548c","655d91","9680a5","a59daf","627c8b","87a3a4","5f853e","a9b658","bfc878","d3bd4d","d1a650","eba83c","b8874d","a56443","b47467","9e475a","b36179","cc778a","b57692","d4b0bc","798672","c98f6b","bd8f77","487d6a","3e697c","7491bc","8476a1","a7ae97","a4879d","d6a9a3","8d9d4c","dfa45f","527678"]
const WALL=Color("e7e8e5")
const BASE=Color("474c4b")
const COPING=Color("a9ada7")
const TERRACOTTA=Color("674337")
const WHITE_PODIUM=Color("c4c6c3")
const ESPRESSO_PODIUM=Color("494044")
const LIME=Color("9fb52f")
const BOULEVARD_BANDS=[Color("954357"),Color("c08d44"),Color("969e57"),Color("a35a47")]

# Built Olonetskaya 4 towers facing the dry fountain, Yandex Panorama (2024).
const FOUNTAIN_BANDS={0:"bfcd27",1:"ce3c62",3:"9c943e",5:"8c8882",6:"555a57",8:"aa2446",10:"e2951a",14:"d6aa13",16:"89875c",18:"7d8173"}
const FOUNTAIN_TOWER_BANDS={0:"c1ce27",1:"cb3254",2:"9c9640",4:"817f78",6:"a92e4d",7:"da891b",9:"9a9a88",11:"c0a52d",13:"96934b",15:"b53853",17:"69736b",18:"becb25"}
# Painted reveals on the low Olonetskaya 4 bar measured by visible colour family,
# not randomized across the full complex. Dark burgundy dominates the upper rows.
const OLONETSKAYA_ACCENTS=["962d53","ab3957","a79931","c3a038","746a74","d98e26"]
const PATTERN=19.
const SHOP=20.
const INSET=21.

static func is_cell(id:Vector2i)->bool:
	return SOURCES.has(id)

static func ring(src:Array)->PackedVector2Array:
	var points:=PackedVector2Array()
	for i in range(0,src.size(),2): points.append(Vector2(src[i],src[i+1]))
	return points

static func match_rows(id:Vector2i,polys:Array)->Array:
	var matches=[]
	for spec in SOURCES.get(id,[]):
		var chosen=[]
		for p in polys:
			if p[0]==spec[0] and p[1]==0 and p[2]==spec[4] and p[3].size()==1 and p[3][0]==spec[3] and p[4][0]==spec[1] and p[4][1]==spec[2]:
				chosen=p
				break
		if chosen.is_empty(): return []
		matches.append(chosen)
	return matches

static func paint_key(p:Array)->String:
	return "%.1f,%.1f"%[p[4][0],p[4][1]]

static func apply(id:Vector2i,b,entry,polys:Array,region,edits:Dictionary,distant:bool)->Array:
	var matches=match_rows(id,polys)
	if matches.is_empty(): return polys
	for i in matches.size():
		# The 74 m duplicate of the low bar and both duplicate tower rows
		# share rings. Keep one physical wall per footprint.
		if id==Vector2i(0,7) and i in [3,4,6]: continue
		var original:Array=matches[i]
		var k:=paint_key(original)
		entry.walls.append([[ring(original[4])],k,Color(edits.get(k,WALL)),original[0]])
	for section in SECTIONS[id]:
		var orig:Array=matches[section[0]]
		var outline:=ring(section[5] if section.size()>5 else orig[4])
		var key:=paint_key(orig)
		section_mesh(b,outline,section[1],section[2],section[3],section[4],region,Color(edits.get(key,WALL)),distant)
	return polys.filter(func(p): return not matches.has(p))

static func face(b,p:Vector3,q:Vector3,h:float,n:Vector3,col:Color,kind:float,style:float,u:float,u2:float,v:float,v2:float):
	b.tint=col
	b.kind=Vector2(kind,style)
	b.quad(p,q,q+Vector3.UP*h,p+Vector3.UP*h,n,Vector2(u,v),Vector2(u2,v2))

static func section_mesh(b,p:PackedVector2Array,levels:int,h:float,court:Vector2,style:int,region,wall:Color,distant:bool):
	var base:float=region.altitude(court)
	var finish_y:=base+h
	var podium:=4.36 if style==2 else 4.62
	var cap:=.73
	var floor_h:=(h-podium-cap)/(levels-1)
	var ids:=Geometry2D.triangulate_polygon(p)
	b.kind=Vector2(4,0)
	b.tint=Color("696e70")
	for i in range(0,ids.size(),3):
		var a:=p[ids[i]]
		var c:=p[ids[i+1]]
		var d:=p[ids[i+2]]
		b.tri(Vector3(a.x,finish_y,a.y),Vector3(c.x,finish_y,c.y),Vector3(d.x,finish_y,d.y))
	for i in p.size():
		var a:=p[i-1]
		var q:=p[i]
		var t:=a.direction_to(q)
		var len_:=a.distance_to(q)
		if len_<.05: continue
		var right:=Vector2(t.y,-t.x)
		var mid:=(a+q)*.5
		var sign_:=1. if not Geometry2D.is_point_in_polygon(mid+right*.15,p) else -1.
		var n:=Vector3(right.x,0,right.y)*sign_
		# Keep front winding consistent for the shared double-sided material.
		if sign_<0.:
			var swap:=a
			a=q
			q=swap
			t=-t
		var axis:=Vector3(t.x,0,t.y)
		var start:=Vector3(a.x,base,a.y)
		var end:=Vector3(q.x,base,q.y)
		var exterior:bool=Vector2(n.x,n.z).dot(court-mid)<0.
		var brick_north:=style==2 and levels==11 and n.z<-.90 and len_>20. and mid.y<1875.
		var olonetskaya_relief:=style==5 and n.x>.65 and len_>30.
		var pitch:=4.00 if brick_north else (3.8 if style in [4,6] else 3.45)
		var bays:=maxi(1,roundi(len_/pitch))
		var step_width:=len_/float(bays)
		var ground:float=minf(base,minf(region.altitude(a),region.altitude(q)))-.38
		var plinth:=podium_color(style,exterior)
		face(b,Vector3(a.x,ground,a.y),Vector3(q.x,ground,q.y),base+podium-ground,n,plinth,4.,0.,0.,1.,0.,1.)
		if style==0 and exterior and len_>6.:
			var yband:=Vector3.UP*(podium-.23)+n*.049
			face(b,start+yband,end+yband,.245,n,LIME,4.,0.,0.,1.,0.,1.)
		var top_start:=start+Vector3.UP*(h-cap)
		var parapet:=Color("b83b5b") if style==4 else (Color("c1cd2e") if style==6 else wall)
		face(b,top_start,end+Vector3.UP*(h-cap),cap,n,parapet,4.,0.,0.,1.,0.,1.)
		for row in range(levels-1):
			var y:=podium+row*floor_h
			var color:=wall
			color=upper_color(style,levels,row,color)
			var b0:=start+Vector3.UP*y
			var b1:=end+Vector3.UP*y
			var tag:=0.
			if style in [2,3,4,5,6]: tag=5.
			elif style==1: tag=4.
			elif not exterior: tag=1.
			if len_<2.2: tag=2.
			if not distant and ((brick_north and row>=3) or olonetskaya_relief):
				for j in bays:
					var l:=b0+axis*(j*step_width)
					var r:=l+axis*step_width
					var c:Vector3=(l+r)*.5+Vector3.UP*(floor_h*.20)
					var loggia_slot:=posmod(j-row*2,4)
					if brick_north and (loggia_slot==0 or (row in [5,7] and loggia_slot==1)):
						face(b,l,r,floor_h,n,color,4.,0.,0.,1.,0.,1.)
						loggia(b,c,n,axis,minf(2.36,step_width*.64),floor_h*.66)
					elif brick_north or posmod(j*3+row*5,8)<3:
						var reveal:=color
						if olonetskaya_relief:
							var pick:=posmod(j*2+row,4)
							if row>=4: pick=posmod(j+row,2)
							reveal=Color(OLONETSKAYA_ACCENTS[pick])
						revealed_bay(b,l,r,n,axis,step_width,floor_h,color,reveal,brick_north,(j+row)%2==0)
					else:
						face(b,l,r,floor_h,n,color,PATTERN,5.,0.,1.,0.,1.)
			elif not distant and exterior and style==1 and row>=4 and row%3!=0 and len_>22. and absf(n.x)>.66:
				var sill:=.28
				var window_h:=floor_h-.57
				face(b,b0,b1,sill,n,color,4.,0.,0.,1.,0.,1.)
				var upper:=Vector3.UP*(floor_h-.29)
				face(b,b0+upper,b1+upper,.29,n,color,4.,0.,0.,1.,0.,1.)
				for bay in bays:
					var l:=b0+axis*(step_width*bay)
					var r:=l+axis*step_width
					var depth:=minf(.97,step_width*.31)
					var kink:=l+axis*(step_width*.67)+n*depth
					var ll:=l+Vector3.UP*sill
					var rr:=r+Vector3.UP*sill
					var kk:=kink+Vector3.UP*sill
					var norm1:=(Vector3.UP.cross(kk-ll)).normalized()
					var norm2:=(Vector3.UP.cross(rr-kk)).normalized()
					face(b,ll,kk,window_h,norm1,color,PATTERN,0.,0.,1.,.06,.94)
					var shade_id:=posmod(bay*3+i*7,PALETTE.size())
					var recess:=Color(PALETTE[shade_id]).lerp(wall,.58)
					face(b,kk,rr,window_h,norm2,recess,PATTERN,3.,0.,1.,.06,.94)
					b.kind=Vector2(4,0)
					b.tint=color.darkened(.11)
					b.tri(ll,rr,kk)
					b.tri(ll+Vector3.UP*window_h,kk+Vector3.UP*window_h,rr+Vector3.UP*window_h)
			else:
				face(b,b0,b1,floor_h,n,color,PATTERN,tag,0.,float(bays),0.,1.)
				if not distant and style==2 and row>=3 and len_>11. and row%3!=1:
					for j in range(posmod(row+i,3),bays,3):
						var balcony_center:=b0+axis*((j+.5)*step_width)+Vector3.UP*.63
						loggia(b,balcony_center,n,axis,minf(2.13,step_width*.66),floor_h*.56)
				if not distant and style<=1 and not exterior and len_>13. and row%3==0:
					for j in range((i+row)%3,bays,3):
						var box_pos:=b0+axis*((j+.51)*step_width)+Vector3.UP*.99+n*.23
						face(b,box_pos-axis*.61-Vector3.UP*.46+n*.19,box_pos+axis*.61-Vector3.UP*.46+n*.19,.92,n,Color("c8ccc6"),INSET,0.,0.,1.,0.,1.)
						var ledge:=box_pos-Vector3.UP*.47
						var left:=ledge-axis*.66
						var right_edge:=ledge+axis*.66
						b.tint=COPING
						b.kind=Vector2(4,0)
						b.quad(left+n*.24,right_edge+n*.24,right_edge-n*.25,left-n*.25,Vector3.UP)
						face(b,left+n*.24-Vector3.UP*.08,right_edge+n*.24-Vector3.UP*.08,.08,n,COPING,4.,0.,0.,1.,0.,1.)
		if not distant and len_>=3.15: streetfront(b,start,end,n,axis,bays,step_width,style,exterior,region,podium)
		elif len_>=3.15: face(b,start+n*.02+Vector3.UP*.55,end+n*.02+Vector3.UP*.55,3.55,n,plinth,SHOP,0.,0.,float(bays),0.,1.)

# 35's brick is concentrated on three low residential rows and a high cap;
# 37 has the lime fascia but quiet white pair-window panels; 39 keeps dark
# retail and angled white bays. 6 is recognizable by uninterrupted bands.
static func podium_color(style:int,exterior:bool)->Color:
	if style in [4,5,6]: return Color("525450")
	return ESPRESSO_PODIUM if style==1 and exterior else WHITE_PODIUM

static func upper_color(style:int,levels:int,row:int,wall:Color)->Color:
	if style==4 and FOUNTAIN_BANDS.has(row):
		return Color(FOUNTAIN_BANDS[row]).lerp(wall,.05)
	if style==6 and FOUNTAIN_TOWER_BANDS.has(row):
		return Color(FOUNTAIN_TOWER_BANDS[row]).lerp(wall,.05)
	if style==2 and (row<3 or (levels==18 and row>=14)):
		return TERRACOTTA.lerp(wall,.055)
	if style==3 and levels==20 and (row%4==2 or row==levels-2):
		return BOULEVARD_BANDS[(row/4)%BOULEVARD_BANDS.size()].lerp(wall,.07)
	return wall

# Window surface is behind the rim, not on the front of a colored cube.
# All the returns and glass are emitted in the shared building mesh.
static func revealed_bay(b,l:Vector3,r:Vector3,n:Vector3,axis:Vector3,pitch:float,h:float,wall:Color,reveal:Color,fold:bool,invert:bool):
	var c:=(l+r)*.5
	var half:=pitch*(.255 if fold else .267)
	var sill:=h*.205
	var rise:=h*(.586 if fold else .575)
	var a:=c-axis*half+Vector3.UP*sill
	var e:=c+axis*half+Vector3.UP*sill
	var up:=Vector3.UP*rise
	var d:=n*(.41 if fold else .56)
	var flat:=Vector3.UP*sill
	face(b,l,r,sill,n,wall,4.,0.,0.,1.,0.,1.)
	face(b,l+flat+up,r+flat+up,h-sill-rise,n,wall,4.,0.,0.,1.,0.,1.)
	face(b,l+flat,a,rise,n,wall,4.,0.,0.,1.,0.,1.)
	face(b,e,r+flat,rise,n,wall,4.,0.,0.,1.,0.,1.)
	face(b,a+n*.018,e+n*.018,rise,n,BASE,SHOP,0.,0.,1.,0.,1.)
	var west:=d*(.32 if fold and invert else 1.)
	var east:=d*(.32 if fold and not invert else 1.)
	face(b,a+west,a,rise,axis,reveal.darkened(.11),4.,0.,0.,1.,0.,1.)
	face(b,e,e+east,rise,-axis,reveal.darkened(.20),4.,0.,0.,1.,0.,1.)
	b.kind=Vector2(4,0)
	b.tint=reveal
	b.quad(a,e,e+east,a+west,Vector3.UP)
	b.quad(a+up,a+west+up,e+east+up,e+up,Vector3.DOWN)
	b.quad(a+west-Vector3.UP*.10,e+east-Vector3.UP*.10,e+east,a+west,n)
	b.quad(a+west+up,e+east+up,e+east+up+Vector3.UP*.10,a+west+up+Vector3.UP*.10,n)

static func loggia(b,c:Vector3,n:Vector3,axis:Vector3,w:float,h:float):
	var yaw:=atan2(n.x,n.z)
	var depth:=1.16
	var d:=n*depth
	var lo:=c-axis*w*.5
	var hi:=c+axis*w*.5
	var frame:=Color("465155")
	var slab:=Color("d8d5c8")
	b.box(c+d*.5-Vector3.UP*.18,Vector3(w+.11,.36,depth+.055),slab,yaw)
	b.box(c+d*.51+Vector3.UP*h,Vector3(w+.10,.14,depth+.14),slab,yaw)
	face(b,lo+d,hi+d,h,n,frame,SHOP,3.,0.,1.,0.,1.)
	face(b,lo,lo+d,h,-axis,frame,SHOP,3.,0.,1.,0.,1.)
	face(b,hi+d,hi,h,axis,frame,SHOP,3.,0.,1.,0.,1.)

static func streetfront(b,start:Vector3,end:Vector3,n:Vector3,axis:Vector3,bays:int,pitch:float,style:int,exterior:bool,region,podium:float):
	var yaw:=atan2(n.x,n.z)
	var offset:=Vector2(n.x,n.z)
	var direction:=Vector2(axis.x,axis.z)
	var origin:=Vector2(start.x,start.z)
	# The paved apron is joined to the base, subdivided per bay to follow DEM.
	# It uses the existing short-grass exclusions; no new object nodes.
	if bays>=4:
		for k in bays:
			var p:=origin+direction*(float(k)*pitch)
			var q:=p+direction*pitch
			var low:=offset*.06
			var far:=offset*(2.20 if exterior else 1.40)
			b.kind=Vector2(10,0)
			b.tint=Color("8d8e87") if exterior else Color("a29d8e")
			b.quad(region.point(p+low,.095),region.point(q+low,.095),
				region.point(q+far,.095),region.point(p+far,.095),Vector3.UP)
	for k in bays:
		var center:=start+axis*((float(k)+.5)*pitch)
		var grade:float=region.altitude(Vector2(center.x,center.z)+offset*.55)
		var door:bool=k%5==1 or bays==1
		var shop:bool=exterior and (k%5!=0 or door)
		var opening:=pitch*(.58 if style==0 else .69) if shop else minf(1.62,pitch*.63)
		var sill:=maxf(grade+.09,start.y+.04) if door else maxf(grade+.29,start.y+.18)
		var lintel:=minf(start.y+podium-.43,sill+(3.78 if shop else 3.0))
		if lintel-sill<.85: continue
		var c:=Vector3(center.x,sill,center.z)+n*.035
		var tint:=LIME if style==0 or style==3 else (Color("b17844") if style==2 else ESPRESSO_PODIUM)
		if style in [4,5,6]: tint=Color("66735b")
		var is_louver:bool=style==1 and exterior and shop
		face(b,c-axis*(opening*.5),c+axis*(opening*.5),lintel-sill,n,BASE,SHOP,2. if is_louver else (1. if door else 0.),0.,1.,0.,1.)
		if style==0 and shop and k%3!=0:
			var slit:=c+axis*(pitch*.38)
			face(b,slit-axis*.17,slit+axis*.17,lintel-sill,n,BASE,SHOP,1.,0.,1.,0.,1.)
		if door:
			for d in [-1.,1.]:
				b.box(c+axis*(d*opening*.5)+Vector3.UP*((lintel-sill)*.5)+n*.08,Vector3(.12,lintel-sill,.22),tint,yaw)
			if (style==0 or style==2) and k%10==1:
				b.box(c+Vector3.UP*(lintel-sill+.12)+n*.63,Vector3(opening+.56,.18,1.30),tint,yaw)
			elif style==3:
				b.box(c+axis*(opening*.31)+Vector3.UP*((lintel-sill)*.5)+n*.08,Vector3(.17,lintel-sill,.16),tint,yaw)
			# Local threshold: follow the DEM rather than lifting the entire walk.
			b.box(Vector3(c.x,grade+.045,c.z)+n*.54,Vector3(opening+.35,.10,1.06),COPING,yaw)
