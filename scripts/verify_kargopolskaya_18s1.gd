extends SceneTree

const Model=preload("res://world/kargopolskaya_18s1.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Seams=preload("res://world/building_seams.gd")
const Support=preload("res://world/walk_surface.gd")
const OWNER=Vector2i(-7,2)

func _initialize():
	run.call_deferred()

func check(ok:bool,reason:String)->bool:
	if ok: return true
	printerr("EW KARG18S1 FAILED ",reason)
	quit(1)
	return false

func run():
	var g:=preload("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var polys:Array=g.region.cell(OWNER)[0]
	var matches:=polys.filter(Model.matches)
	if not check(matches.size()==1,"one compiled building, not Каргопольская 14 or 16к2с2"): return
	var poly:Array=matches[0]
	var ring:=Seams.ring(poly)
	var near:=Batch.new()
	near.paving=[]
	near.support=Batch.Support.new()
	var far:=Batch.new()
	var close_entry:={"walls":[]}
	var far_entry:={"walls":[]}
	var user_finish:=Color("a7755a")
	if not check(Model.build(near,close_entry,ring,poly,g.region,"old id",{"old id":user_finish.to_html(false)},false),"detailed model"): return
	if not check(Model.build(far,far_entry,ring,poly,g.region,"old id",{"old id":user_finish.to_html(false)},true),"simplified model"): return
	if not check(close_entry.walls==[[[ring],"old id",user_finish,8.]] and far_entry.walls==close_entry.walls,"same source shape, stored paint and obstruction height"): return
	if not check(far.count<1250 and far.count<near.count*.45 and near.count<5700,"geometry budget %d / %d"%[far.count,near.count]): return
	if not check(not near.support.faces.is_empty(),"actual roof and ramp support"): return
	var m:=StandardMaterial3D.new()
	var close_mesh:Mesh=near.mesh(m)
	var far_mesh:Mesh=far.mesh(m)
	if not check(is_equal_approx(close_mesh.get_aabb().end.y,far_mesh.get_aabb().end.y),"exact tallest roof height at both LODs"): return
	var colors:PackedColorArray=close_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var expected:=user_finish
	if not check(Array(colors).any(func(c:Color): return Vector3(c.r,c.g,c.b).distance_to(Vector3(expected.r,expected.g,expected.b))<.009),"material receives user wall paint"): return
	for name_ in ["#karg18s1"]:
		var point:=Walks.point(g.region,name_)
		g.enter(point)
		Walks.face(g,name_)
		for i in 440:
			await process_frame
			if g.ready_ms>=0: break
		if not check(g.ready_ms>=0 and g.p.distance_to(point)<.35 and not g.city.obstacle(point),name_+" clear"): return
		var cell:Dictionary=g.city.loaded.get(OWNER,{})
		if not check(not cell.is_empty() and g.city.obstacle(Model.CENTER),"live route and old collision"): return
		if not check(cell.walls.filter(func(w):return w[0][0]==ring).size()==1,"no duplicate stock shell"): return
	var datum:float=g.region.altitude(Model.CENTER)
	var roof:=Support.level(g.city,Model.CENTER,datum+2.,datum+10.)
	if not check(absf(roof-datum-Model.TOP)<.045,"walk support matches preserved roof"): return
	var a:=ring[3]
	var z:=ring[0]
	var dir:=(z-a).normalized()
	var normal:=Vector2(-dir.y,dir.x)
	var x_axis:=Vector2(normal.y,-normal.x)
	var origin:=(a+z)*.5
	var ramp_high:=origin-x_axis*.35+normal*.79
	var terrain:float=g.region.altitude(ramp_high)
	var surface:=Support.level(g.city,ramp_high,terrain-.12,terrain+.60)
	if not check(surface>terrain+.12 and surface<terrain+.38 and not g.city.obstacle(ramp_high),"real accessible ramp rises toward door outside collision"): return
	g.enter(Vector2(-900.,700.))
	for i in 1350:
		await process_frame
		if g.city.loaded.has(OWNER) and g.city.loaded[OWNER].far: break
	var far_cell:Dictionary=g.city.loaded.get(OWNER,{})
	if not check(not far_cell.is_empty() and far_cell.far and g.city.obstacle(Model.CENTER),"actual streamer switched to distant LOD with original collision"): return
	var far_walls:Array=far_cell.walls.filter(func(w):return w[0][0]==ring)
	if not check(far_walls.size()==1 and far_walls[0][2]==Model.FINISH,"same pale gray facade owner after streaming"): return
	print("EW KARG18S1 OK dated retail exterior route, OSM collision, west facade and original flat roof, preserved paint, %d near / %d far vertices"%[near.count,far.count])
	quit()
