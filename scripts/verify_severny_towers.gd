extends SceneTree
const Model=preload("res://world/severny_towers.gd")
const Frame=preload("res://world/street_frame.gd")
const Batch=preload("res://world/batch.gd")
const Seams=preload("res://world/building_seams.gd")
const Walks=preload("res://world/walks.gd")
const IDS={1:[27506018,Vector2i(-5,1),"-1135.3,473.6"],3:[27505445,Vector2i(-5,1),"-1029.0,352.3"],7:[27505444,Vector2i(-4,1),"-960.4,294.0"]}
var totals:={}
func _initialize(): run.call_deferred()
func check(ok:bool,why:String)->bool:
	if ok: return true
	printerr("EW SEVERNY TOWERS FAILED: ",why)
	quit(1)
	return false
func close_color(a:Color,b:Color)->bool:
	return absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)<.025
func probe(g,number:int)->bool:
	var osm:int=IDS[number][0]
	var cell:Vector2i=IDS[number][1]
	var key:String=IDS[number][2]
	var polys:Array=g.region.cell(cell)[0].filter(func(p):return Seams.key(p)==key)
	if not check(polys.size()==1,"unique compiled footprint №%d"%number): return false
	var poly:Array=polys[0]
	var ring:=Seams.ring(poly)
	var fronts:Dictionary=g.region.district_data(cell).fronts
	var meta:Dictionary=g.city.facades.lookup({"fronts":fronts},key,poly[4])
	if not check(int(meta.osm)==osm and int(meta.floors)==16,"exact address / floor count"): return false
	var outward:Vector2=Model.NORMAL[number]
	var matched:=0
	for i in ring.size():
		var d=ring[i]-ring[i-1]
		var n=Vector2(d.y,-d.x).normalized()
		if Geometry2D.is_point_in_polygon((ring[i]+ring[i-1])*.5+n*.15,ring): n=-n
		if Model.street_face(osm,Vector3(n.x,0,n.y),d.length())==number: matched+=1
	if not check(matched==1 and Model.street_face(osm,Vector3(-outward.x,0,-outward.y),35.)==0,"exactly one street elevation"):return false
	var local_counts:=[]
	var custom:=Color("6c9780")
	for far in [false,true]:
		var wall:=Batch.new()
		var trim:=Batch.new()
		var support:=Batch.Support.new()
		wall.support=support
		Model.draw(Frame.new(wall),null if far else Frame.new(trim),number,35.,59.,-.5,0.,16,Color.WHITE,false,far)
		var mesh:ArrayMesh=wall.st.commit()
		var aabb:=mesh.get_aabb()
		if not check(absf(aabb.end.y-59.)<.005 and aabb.position.x>=-17.51 and aabb.end.x<=17.51,"roofline and bounds"): return false
		if not check(wall.support==support and support.faces.is_empty(),"decorative balcony did not add support"):return false
		if not check((aabb.position.z<-.88 and trim.count>0) if not far else (aabb.position.z>-.04 and aabb.end.z<.2 and trim.count==0),"LOD depth"): return false
		var attrs:=mesh.surface_get_arrays(0)
		var ps:PackedVector3Array=attrs[Mesh.ARRAY_VERTEX]
		var ns:PackedVector3Array=attrs[Mesh.ARRAY_NORMAL]
		for j in range(0,ps.size(),4):
			var measured:=(ps[j+3]-ps[j]).cross(ps[j+1]-ps[j]).normalized()
			if not check(measured.dot(ns[j])>.99,"face winding at %d"%j): return false
		local_counts.append(wall.count+trim.count)
		for painted in [false,true]:
			g.city.edits.clear()
			if painted: g.city.edits[key]=custom.to_html(false)
			var full:=Batch.new()
			var entry={"fronts":fronts,"detail":Batch.new(),"walls":[],"kits":{},"paving":[],"balconies":[]}
			g.city.building(full,entry,poly,far)
			if not check(entry.walls.size()==1 and entry.walls[0][0][0]==ring and entry.walls[0][1]==key,"unchanged footprint / paint key"):return false
			var data:Array=full.st.commit().surface_get_arrays(0)
			var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
			var uvs:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
			var nn:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var cols:={}
			for k in colors.size():
				if Vector2(nn[k].x,nn[k].z).dot(outward)<.995: continue
				if uvs[k]!=(Vector2(27,0) if far else Vector2(8,3)):continue
				cols[colors[k]]=true
			for col in 5:
				var expected:=Model.fascia(number,col,custom,painted)
				if not check(cols.keys().any(func(c):return close_color(c,expected)),"real street palette №%d far=%s painted=%s: %s/%s"%[number,far,painted,expected,cols.keys()]): return false
	if not check(local_counts[0]<2250 and local_counts[1]*8<local_counts[0] and local_counts[1]<=110,"one-elevation geometry budget"):return false
	totals[number]=local_counts
	g.city.edits.clear()
	var route:="#severny%d"%number
	var p:Vector2=Walks.point(g.region,route)
	g.enter(p)
	Walks.face(g,route)
	for i in 600:
		await process_frame
		if g.ready_ms>=0: break
	return check(g.ready_ms>=0 and g.p.distance_to(p)<.35 and not g.city.obstacle(p),"live on-foot arrival "+route)
func run():
	var g:=preload("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for n in IDS:
		if not await probe(g,n):return
	print("EW SEVERNY TOWERS OK: 3 exact elevations, default and custom paint at both LODs, bounds/winding/collision, 3 walking starts; near/far vertices: ",totals)
	quit()
