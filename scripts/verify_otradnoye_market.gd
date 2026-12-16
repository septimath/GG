extends SceneTree

const Model=preload("res://world/otradnoye_market.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Seams=preload("res://world/building_seams.gd")
const Letters=preload("res://world/lettering.gd")
const OWNER=Vector2i(-4,1)

func _initialize():
	run.call_deferred()

func check(ok:bool, reason:String)->bool:
	if ok: return true
	printerr("EW OTRADNOYE MARKET FAILED ",reason)
	quit(1)
	return false

func run():
	var g:=preload("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var polys:Array=g.region.cell(OWNER)[0]
	var sites:=polys.filter(Model.matches)
	if not check(sites.size()==1,"single exact-address source ring"): return
	var poly:Array=sites[0]
	var ring:=Seams.ring(poly)
	var letters:=Letters.new()
	letters.setup()
	var near:=Batch.new()
	near.paving=[]
	near.support=Batch.Support.new()
	var entry:={"walls":[],"solids":{}}
	var tone:=Color("486784")
	if not check(Model.build(near,entry,ring,poly,g.region,"market",{"market":tone.to_html(false)},letters,false),"near meshing"): return
	if not check(near.count>1300 and near.count<3400 and letters.written==2,"bounded batched facade and one two-line sign"): return
	if not check(near.paving.size()==2 and not entry.solids.is_empty() and not near.support.faces.is_empty(),"apron mask, supported roof and columns"): return
	if not check(entry.walls==[[[ring],"market",tone,Model.HEIGHT]],"same footprint and user paint ID"): return
	var distant:=Batch.new()
	var far_entry:={"walls":[],"solids":{}}
	letters.begin()
	if not check(Model.build(distant,far_entry,ring,poly,g.region,"market",{"market":tone.to_html(false)},letters,true),"distant meshing"): return
	if not check(distant.count<185 and distant.count>45 and far_entry.walls==entry.walls and letters.written==0,"matching low-cost LOD and paint"): return
	var mat:=StandardMaterial3D.new()
	var close_mesh:Mesh=near.mesh(mat)
	var far_mesh:Mesh=distant.mesh(mat)
	if not check(is_equal_approx(close_mesh.get_aabb().end.y,far_mesh.get_aabb().end.y),"roof and tower silhouette across LOD"): return
	for route in ["#market-otradnoye","#market-otradnoye-yard"]:
		var camera:=Walks.point(g.region,route)
		g.enter(camera)
		Walks.face(g,route)
		for i in range(440):
			await process_frame
			if g.ready_ms>=0: break
		if not check(g.ready_ms>=0 and not g.city.obstacle(camera) and g.p.distance_to(camera)<.3,"clear viewpoint "+route): return
		var cell:Dictionary=g.city.loaded.get(OWNER,{})
		if not check(not cell.is_empty() and g.city.obstacle(Model.ANCHOR),"compiled live cell retains collision"): return
		var actual:Array=cell.walls.filter(func(w):return w[0][0]==ring)
		if not check(actual.size()==1 and actual[0][3]==Model.HEIGHT,"no old generic duplicate"): return
	print("EW OTRADNOYE MARKET OK footprint, both cameras, canopy, signage, LOD")
	quit()
