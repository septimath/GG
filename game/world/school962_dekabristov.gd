extends RefCounted
## Address-specific exterior, Декабристов 8к4. The original courtyard footprint
## and bridge height are kept. Reference photos are not bundled.
const Frame=preload("res://world/street_frame.gd")
const Solids=preload("res://world/street_solids.gd")
const SHELL=Color("dfdfd5")
const FRAME=Color("eeeee8")
const SEAM=Color("acafa6")
const TILE=Color("8aa8af")
const GLASS=Color("657574")
const PLINTH=Color("303638")
const ASPHALT=Color("888881")
const METAL=Color("333c36")
const ENTRY_X=-1477.35
const COURT_VIEW=Vector2(-1486.8,720.4)
const COURT_LOOK=Vector2(ENTRY_X,705.7)

static func build(b,entry,body,bridge,polys,region,edits,config:Dictionary,distant:bool,letters)->Array:
	var vertices:=PackedVector2Array()
	for j in range(0,body[4].size(),2): vertices.append(Vector2(body[4][j],body[4][j+1]))
	var outer:=vertices.slice(0,int(body[3][0]))
	var court:=vertices.slice(outer.size())
	var key:="%.1f,%.1f"%[outer[0].x,outer[0].y]
	var paint:=Color(edits.get(key,SHELL))
	var datum:float=region.altitude(config.base)
	var bridge_ring:=PackedVector2Array()
	for j in range(0,bridge[4].size(),2): bridge_ring.append(Vector2(bridge[4][j],bridge[4][j+1]))
	# Use actual mapped bridge ends (they differ on each side), not a stencil
	# centered by eye. Subtract the ground opening but keep the two floors above.
	skin(b,region,outer,datum,paint,false,distant,letters,bridge_ring)
	skin(b,region,court,datum,paint,true,distant,letters,bridge_ring)
	var extension:=Vector2(0.,.55)
	var cut:=PackedVector2Array([
		bridge_ring[0]-extension,bridge_ring[1]-extension,bridge_ring[2]+extension,bridge_ring[3]+extension
	])
	var merged:=Geometry2D.merge_polygons(court,cut)
	var walls:Array=[outer,court]
	if merged.size()==1:
		var split:=Geometry2D.clip_polygons(outer,merged[0])
		if split.size()==1: walls=[split[0]]
	entry.walls.append([walls,key,paint,body[0]])
	var roof_height:float=datum+body[0]
	b.kind=Vector2(4,0)
	b.tint=Color("717877")
	for j in range(0,body[5].size(),3):
		var a:=vertices[int(body[5][j])]
		var c:=vertices[int(body[5][j+1])]
		var d:=vertices[int(body[5][j+2])]
		b.tri(Vector3(a.x,roof_height,a.y),Vector3(c.x,roof_height,c.y),Vector3(d.x,roof_height,d.y))
	gallery(b,entry,region,datum,bridge_ring,distant)
	entrance(b,region,datum,distant,letters)
	if not distant:
		courtyard(b,region,court)
		approach(b,region,bridge_ring)
	return polys.filter(func(p):return p!=body and p!=bridge)

static func skin(b,region,ring:PackedVector2Array,datum:float,paint:Color,inside:bool,distant:bool,letters,bridge_ring:PackedVector2Array)->void:
	for i in ring.size():
		var a:=ring[i-1]
		var c:=ring[i]
		# The only opening is on the south edge, on both sides of the body.
		if (inside and i==0) or (not inside and i==3):
			var ends:=passage_ends(a,c,bridge_ring[1] if inside else bridge_ring[2],bridge_ring[0] if inside else bridge_ring[3])
			face(b,region,a,ends[0],ring,datum,paint,inside,false,false,distant,letters)
			face(b,region,ends[0],ends[1],ring,datum,paint,inside,true,false,distant,letters)
			face(b,region,ends[1],c,ring,datum,paint,inside,false,false,distant,letters)
		else:
			var end_panel:=not inside and i in [2,4,8,10]
			face(b,region,a,c,ring,datum,paint,inside,false,end_panel,distant,letters,i==4 and not inside)

static func passage_ends(a:Vector2,c:Vector2,p:Vector2,q:Vector2)->PackedVector2Array:
	# The inner ring is wound in the opposite direction. Sort on each
	# face's own axis so opaque side spans cannot overlap the opening.
	var start:=Geometry2D.get_closest_point_to_segment(p,a,c)
	var finish:=Geometry2D.get_closest_point_to_segment(q,a,c)
	if a.distance_squared_to(start)>a.distance_squared_to(finish):
		return PackedVector2Array([finish,start])
	return PackedVector2Array([start,finish])

static func face(b,region,a:Vector2,c:Vector2,ring:PackedVector2Array,datum:float,paint:Color,inside:bool,on_bridge:bool,end_panel:bool,distant:bool,letters,number:=false)->void:
	var delta:=c-a
	var width:=delta.length()
	if width<.20: return
	var mid:=(a+c)*.5
	var n:=Vector2(delta.y,-delta.x)/width
	if Geometry2D.is_point_in_polygon(mid+n*.16,ring)!=inside: n=-n
	var f=Frame.new(b,Vector3(mid.x,datum,mid.y),atan2(n.x,n.y),letters if not distant else null)
	var grade:float=minf(region.altitude(a),region.altitude(c))-datum-.24
	var bottom:=3.12 if on_bridge else grade
	f.panel(0.,(11.+bottom)*.5,0.,width,11.-bottom,paint)
	if not on_bridge: f.panel(0.,(grade+.74)*.5,.022,width,.74-grade,PLINTH)
	f.box(0.,10.91,.009,width,.15,.22,paint.lightened(.06))
	var count:=maxi(1,roundi(width/(3.25 if end_panel else 2.91)))
	var pitch:=width/count
	for j in count:
		var x:=pitch*(j+.5-count*.5)
		# A separate tile frieze and lightly shaded seam at each factory module.
		f.panel(x,10.39,.044,pitch*.75,.32,TILE.lightened(.08))
		if not distant and j>0: f.panel(x-pitch*.5,6.4 if on_bridge else 5.42,.047,.025,7.59 if on_bridge else 9.64,SEAM)
		for k in range(1 if on_bridge else 0,3):
			var y:=1.97+k*3.15
			if inside and absf(mid.y-705.)<1.5 and k==0 and absf(f.at(x,0.,0.).x-ENTRY_X)<2.65: continue
			var infill:=TILE if end_panel else GLASS.lightened([0.,.075,.028,.09][(j+k*2)%4])
			cell(f,x,y,pitch*.97,2.28,paint,infill,end_panel,distant)
	if number and f.letters:
		f.plate(width*.23,1.87,.065,"8к4")

static func cell(f,x:float,y:float,width:float,height:float,paint:Color,infill:Color,tile:bool,distant:bool)->void:
	var inner_w:=width*.786
	var inner_h:=height*.77
	var surround:=paint.lightened(.075)
	if distant:
		f.panel(x,y,.052,width,height,surround)
		f.panel(x,y,.062,inner_w,inner_h,infill,4 if tile else 6)
		return
	# Four tapered sides visibly recess the window/tile into the concrete.
	var a:Vector3=f.at(x-width*.5,y-height*.5,.178)
	var c:Vector3=f.at(x+width*.5,y-height*.5,.178)
	var d:Vector3=f.at(x+width*.5,y+height*.5,.178)
	var e:Vector3=f.at(x-width*.5,y+height*.5,.178)
	var p:Vector3=f.at(x-inner_w*.5,y-inner_h*.5,.060)
	var q:Vector3=f.at(x+inner_w*.5,y-inner_h*.5,.060)
	var r:Vector3=f.at(x+inner_w*.5,y+inner_h*.5,.060)
	var s:Vector3=f.at(x-inner_w*.5,y+inner_h*.5,.060)
	f.b.kind=Vector2(4,0)
	f.b.tint=surround.darkened(.07)
	f.b.quad(c,a,p,q,f.normal)
	f.b.tint=surround.lightened(.085)
	f.b.quad(e,d,r,s,f.normal)
	f.b.tint=surround.darkened(.036)
	f.b.quad(a,e,s,p,f.normal)
	f.b.tint=surround
	f.b.quad(d,c,q,r,f.normal)
	f.panel(x,y,.064,inner_w,inner_h,infill,4 if tile else 6)
	if tile:
		# Small-format tile, represented with a restrained line grid on the
		# short return faces only. No extra texture requests.
		var grout:=infill.darkened(.14)
		for n in range(1,13): f.panel(x+inner_w*(n/13.-.5),y,.083,.013,inner_h,grout)
		for n in range(1,9): f.panel(x,y+inner_h*(n/9.-.5),.083,inner_w,.012,grout)
		return
	f.panel(x,y+inner_h*.22,.101,inner_w,.077,FRAME)
	for n in [-.215,.216]:
		f.panel(x+inner_w*n,y-.016,.105,.071,inner_h-.033,FRAME)
	for n in [-1.,1.]:
		f.panel(x+n*(inner_w*.5-.025),y,.102,.05,inner_h,FRAME)
		f.panel(x,y+n*(inner_h*.5-.024),.048,inner_w,.048,FRAME)

static func gallery(b,entry,region,datum:float,bridge:PackedVector2Array,distant:bool)->void:
	var mid:=(bridge[0]+bridge[1]+bridge[2]+bridge[3])*.25
	var width:float=bridge[0].distance_to(bridge[1])
	var deep:float=((bridge[2]+bridge[3])*.5-(bridge[0]+bridge[1])*.5).length()
	b.box(Vector3(mid.x,datum+3.025,mid.y),Vector3(width,.23,deep),Color("a8aaa3"))
	# One front and one rear row of the plainly visible white square columns.
	for z in [mid.y-deep*.5+.54,mid.y+deep*.5-.51]:
		for u in [-.475,-.162,.153,.471]:
			var x:float=mid.x+u*width
			var ground:float=region.altitude(Vector2(x,z))-.08
			var head:=datum+3.13
			b.box(Vector3(x,(ground+head)*.5,z),Vector3(.42,head-ground,.42),FRAME)
			if not distant: Solids.put(entry.solids,Vector2(x,z),.26)
	if distant: return
	var z:float=mid.y+deep*.5-.48
	var f=Frame.new(b,Vector3(mid.x,datum,z),0.)
	for side in [-1.,1.]:
		var center:float=side*width*.326
		var span:=width*.285
		# A central gate bay is left open so the mapped passage remains usable.
		for k in 20: f.box(center+span*(k/19.-.5),1.34,.08,.028,2.60,.029,METAL)
		for y in [.20,1.44,2.61]: f.box(center,y,.08,span,.041,.043,METAL)
		f.bar(center-span*.49,.22,center+span*.49,1.42,.108,.032,METAL)
		f.bar(center+span*.49,.22,center-span*.49,1.42,.109,.032,METAL)

static func entrance(b,region,datum:float,distant:bool,letters)->void:
	# Mapped address entrance is on the north courtyard wall, faces south.
	var f=Frame.new(b,Vector3(ENTRY_X,datum,705.0),0.,letters if not distant else null)
	var ground:float=region.altitude(Vector2(ENTRY_X,706.3))-datum
	for x in [-1.58,1.58]:
		f.box(x,ground+1.30,.15,2.75,2.55,.63,FRAME)
		f.panel(x,ground+1.30,.479,2.56,2.45,FRAME)
		for u in [-.78,0.,.78]:
			f.panel(x+u,ground+1.40,.495,.53,1.61,GLASS,6)
			f.panel(x+u,ground+.38,.498,.57,.49,Color("bfc3bb"))
		f.box(x,ground+2.72,.65,2.84,.56,1.43,SHELL)
		f.box(x,ground+3.02,.65,2.89,.043,1.5,PLINTH)
	f.box(0.,ground+.025,.96,6.30,.13,1.06,Color("786758"))
	if not distant:
		f.panel(1.60,ground+2.72,1.379,1.04,.41,Color("3f6599"))
		f.word(1.60,ground+2.72,1.386,"ШКОЛА № 962",.14,.95,FRAME)

static func courtyard(b,region,ring:PackedVector2Array)->void:
	# Terrain-following asphalt keeps the court open without a floating slab.
	for i in 6:
		var ap:=ring[0].lerp(ring[1],i/6.)
		var bp:=ring[0].lerp(ring[1],(i+1)/6.)
		var cp:=ring[3].lerp(ring[2],(i+1)/6.)
		var dp:=ring[3].lerp(ring[2],i/6.)
		for j in 6:
			var a:=ap.lerp(dp,j/6.)
			var c:=bp.lerp(cp,j/6.)
			var d:=bp.lerp(cp,(j+1)/6.)
			var e:=ap.lerp(dp,(j+1)/6.)
			b.kind=Vector2(22,0)
			b.tint=ASPHALT
			b.quad(region.point(a,.128),region.point(c,.128),region.point(d,.128),region.point(e,.128),Vector3.UP)
	if b.paving!=null:
		var center:=(ring[0]+ring[2])*.5
		b.paving.append([center,Vector2(ring[0].distance_to(ring[3]),ring[0].distance_to(ring[1]))*.505,0.])

static func approach(b,region,bridge:PackedVector2Array)->void:
	# The exact-address summer view shows an asphalt path arriving at the
	# lifted gallery. OSM records the entry at the south campus fence;
	# the short bend from that gate to the photographed apron is estimated.
	var center:=(bridge[2]+bridge[3])*.5
	var nodes:=PackedVector2Array([center-Vector2(0.,.9),center+Vector2(.05,5.4),
		center+Vector2(.15,10.8),Vector2(-1472.5,771.),Vector2(-1473.6,782.),
		Vector2(-1475.45,793.0),Vector2(-1475.45,801.65)])
	var width:=[7.92,7.40,2.18,1.86,1.77,1.73,1.73]
	for i in range(1,nodes.size()):
		var a:=nodes[i-1]
		var c:=nodes[i]
		var x:float=width[i-1]
		var y:float=width[i]
		b.kind=Vector2(22,0)
		b.tint=ASPHALT.darkened(.04)
		b.quad(region.point(a-Vector2(x,0.),.154),region.point(a+Vector2(x,0.),.154),
			region.point(c+Vector2(y,0.),.154),region.point(c-Vector2(y,0.),.154),Vector3.UP)
		if b.paving!=null:
			var middle:=(a+c)*.5
			# Mask only the paved core where the path widens gradually.
			b.paving.append([middle,Vector2(minf(x,y)*.99,(c.y-a.y)*.51),0.])
