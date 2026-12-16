extends SceneTree
const Site=preload("res://world/yurlov_6_ice.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YURLOV6ICE FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"city pack"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var match_poly=[]
	var red_hall:=false
	for p in polys:
		if Site.matches(p):match_poly.append(p)
		if p[0]==8. and p[4][0]==372.5:
			red_hall=not Site.matches(p)
	if not expect(match_poly.size()==1 and red_hall,"only the mapped barrel-roof structure selected, keep adjacent gabled hall"):return
	var near_count:=0
	var walls:Array=[]
	var base:float=region.altitude(Site.CENTRE)
	for far in [false,true]:
		var b=Batch.new()
		var e={"walls":[]}
		city.building(b,e,match_poly[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][0][0].size()==12 and e.walls[0][3]==Site.TOP,"original 12-corner footprint with raised roof"):return
		if not expect(walls.is_empty() or walls==e.walls,"near/far collision data match"):return
		walls=e.walls
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var ridge:=0
		var roof_steps:Dictionary={}
		var entrance:=0
		for i in pts.size():
			var p:=pts[i]
			var y:=p.y-base
			if not expect(p.is_finite(),"roof positions finite"):return
			if colors[i]==Site.RED:
				if not expect(p.x<306. and p.z>218. and p.z<236.,"red frontage restricted to documented west entry"):return
				entrance+=1
			if y>Site.EAVES+.02 and p.x>321. and p.z<266.:
				roof_steps[roundi(y*20.)]=true
			if absf(y-Site.TOP)<.016:
				if not expect(p.x>327. and p.x<340.,"peak is in the middle of the hollow span"):return
				ridge+=1
		if not expect(roof_steps.size()>=5 and ridge>=8 and entrance==4,"arched silhouette and single red entrance in both meshes"):return
		if far:
			if not expect(b.count<near_count*.55,"far roof profile retains rise without trim"):return
		else:near_count=b.count
	city.anchor=Walks.point(region,"#yurlov6-ice")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Walks.point(region,"#yurlov6-ice-entry"),false)==null and city.obstacle(Site.CENTRE,false)!=null,"both viewpoints outside footprint and closed arena solid"):return
	print("EW YURLOV6ICE OK: isolated 12-corner rink, vaulted white roof, one west entrance")
	quit()
