extends SceneTree

const Model=preload("res://world/icebird.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Seams=preload("res://world/building_seams.gd")
const Support=preload("res://world/walk_surface.gd")
const OWNER=Vector2i(-5,-1)

func _initialize():
	run.call_deferred()

func check(ok:bool,reason:String)->bool:
	if ok: return true
	printerr("EW ICEBIRD FAILED ",reason)
	quit(1)
	return false

func run():
	var g:=preload("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var polys:Array=g.region.cell(OWNER)[0]
	var matches:=polys.filter(Model.matches)
	if not check(matches.size()==1,"one compiled building, not не соседний жилой дом"): return
	var poly:Array=matches[0]
	var ring:=Seams.ring(poly)
	var near:=Batch.new()
	near.paving=[]
	near.support=Batch.Support.new()
	var far:=Batch.new()
	var close_entry:={"walls":[]}
	var far_entry:={"walls":[]}
	var user_finish:=Color("a7755a")
	if not check(Model.build(near,close_entry,ring,poly,g.region,"old id",{"old id":user_finish.to_html(false)},null,false),"detailed model"): return
	if not check(Model.build(far,far_entry,ring,poly,g.region,"old id",{"old id":user_finish.to_html(false)},null,true),"simplified model"): return
	if not check(close_entry.walls.size()==2 and close_entry.walls[1]==[[ring],"old id",user_finish,Model.TOP] and far_entry.walls==close_entry.walls,"same source shape, stored paint and obstruction height"): return
	if not check(far.count<750 and far.count<near.count*.82 and near.count<4800,"geometry budget %d / %d"%[far.count,near.count]): return
	if not check(not near.support.faces.is_empty(),"actual roof support"): return
	var m:=StandardMaterial3D.new()
	var close_mesh:Mesh=near.mesh(m)
	var far_mesh:Mesh=far.mesh(m)
	if not check(is_equal_approx(close_mesh.get_aabb().end.y,far_mesh.get_aabb().end.y),"exact tallest roof height at both LODs"): return
	var colors:PackedColorArray=close_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var expected:=user_finish
	if not check(Array(colors).any(func(c:Color): return Vector3(c.r,c.g,c.b).distance_to(Vector3(expected.r,expected.g,expected.b))<.009),"material receives user wall paint"): return
	for name_ in ["#icebird"]:
		var point:=Walks.point(g.region,name_)
		g.enter(point)
		Walks.face(g,name_)
		for i in 440:
			await process_frame
			if g.ready_ms>=0: break
		if not check(g.ready_ms>=0 and g.p.distance_to(point)<.35 and not g.city.obstacle(point),name_+" clear"): return
		var cell:Dictionary=g.city.loaded.get(OWNER,{})
		if not check(not cell.is_empty() and g.city.obstacle(Model.CENTER),"live route and site collision"): return
		if not check(cell.walls.filter(func(w):return w[0][0]==ring).size()==1,"no duplicate stock shell"): return
	var entry_edge:=(ring[4]+ring[5])*.5
	var entry_axis:=(ring[5]-ring[4]).normalized()
	var entry_out:=Vector2(-entry_axis.y,entry_axis.x)
	if not check(not g.city.obstacle(entry_edge+entry_axis+entry_out*1.20) and g.city.obstacle(entry_edge+entry_axis-entry_out*.43), "public doorstep is open, closed interior wall blocks entry"): return
	if not check(not g.city.obstacle(Model.TOWER+Vector2(0.,14.0)) and g.city.obstacle(Model.TOWER+Vector2(0.,7.0)), "tower pedestal is solid and outside forecourt remains clear"): return
	var datum:float=g.region.altitude(Model.CENTER)
	var roof:=Support.level(g.city,Model.CENTER,datum+2.,datum+17.)
	if not check(absf(roof-datum-Model.TOP)<.045,"walk support matches arena roof"): return
	var tower_datum:float=g.region.altitude(Model.TOWER)
	var tower_support:=Support.level(g.city,Model.TOWER,tower_datum+10.,tower_datum+24.)
	if not check(absf(tower_support-tower_datum-Model.TOWER_TOP)<.05 and g.city.obstacle(Model.TOWER)[3]==Model.TOWER_TOP,"independent tapered roof support and obstruction"): return
	g.enter(Vector2(-645.,700.))
	for i in 1350:
		await process_frame
		if g.city.loaded.has(OWNER) and g.city.loaded[OWNER].far: break
	var far_cell:Dictionary=g.city.loaded.get(OWNER,{})
	if not check(not far_cell.is_empty() and far_cell.far and g.city.obstacle(Model.CENTER) and g.city.obstacle(Model.TOWER),"actual streamer switched to distant LOD with original collision"): return
	var far_walls:Array=far_cell.walls.filter(func(w):return w[0][0]==ring)
	if not check(far_walls.size()==1 and far_walls[0][2]==Model.FINISH,"same arena facade owner after streaming"): return
	print("EW ICEBIRD OK dated ice arena and independent tapered annex, original footprint, roof support, preserved paint, %d near / %d far vertices"%[near.count,far.count])
	quit()
