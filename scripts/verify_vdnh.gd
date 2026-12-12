extends SceneTree
const CITY=preload("res://world/city.gd")
const REGION=preload("res://world/region.gd")
const VD=preload("res://world/vdnh_landmarks.gd")
const BATCH=preload("res://world/batch.gd")

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if not ok:
		printerr("EW VDNH FAILED ",msg)
		quit(1)
	return ok

func run():
	var region=REGION.new()
	if not check(region.read(),"world source"): return
	var city=CITY.new()
	root.add_child(city)
	city.setup(region)
	var tower_count=0
	for id in [Vector2i(-3,21),Vector2i(-2,21)]:
		for poly in region.cell(id)[0]:
			if VD.kind_of(id,poly)=="tower": tower_count+=1
	if not check(tower_count>40,"replace generic full-height extrusion and its concentric parts"): return
	var site_data=[
		[Vector2i(-3,21),VD.TOWER,540.,11.],
		[Vector2i(4,19),VD.GATE,31.4,12.],
		[Vector2i(3,17),VD.PAVILION,97.,8.],
		[Vector2i(2,17),VD.FOUNTAIN,9.9,1.],
	]
	var all_counts=[]
	for loc in site_data:
		var pack=[]
		for far:bool in [false,true]:
			var walls={"walls":[],"node":city}
			var b=BATCH.new()
			VD.own(loc[0],b,walls,region,far)
			var mesh=b.mesh(city.mat)
			if not check(mesh!=null and mesh.get_surface_count()==1,"one mesh surface per landmark"): return
			var dx=mesh.get_aabb()
			var top=dx.end.y-region.altitude(loc[1])
			if not check(absf(top-loc[2])<.65 and walls.walls.size()>=loc[3],"mapped landmark form and collider"):return
			pack.append(b.count)
		if not check(pack[1]<pack[0] or loc[0]==Vector2i(3,17),"distant simplification with same scale"):return
		all_counts.append(pack)
	for route: Array in VD.ROUTES.values():
		if not check(region.contains(route[0]),"start inside game region"):return
		if not check(route[0].distance_to(route[1])<590.,"start within initial build radius"):return
	city.anchor=VD.GATE
	city.queue=[Vector2i(4,19),Vector2i(4,18)]
	city.pump()
	city.pump()
	if not check(not city.obstacle(VD.GATE),"central arch opening remains passable"): return
	if not check(city.obstacle(VD.GATE+Vector2(7.1,5.7).rotated(-VD.ORIENTATION)),"arch pier blocks collision"): return
	print("EW VDNH TEST OK ",all_counts)
	quit()
