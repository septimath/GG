extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Shop=preload("res://world/yurlovskiy_13.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YURLOV13 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Shop.CELL)[0]
	if not expect(Shop.replaces_label(Vector2(155.,209.2),"Горздрав") and not Shop.replaces_label(Vector2(159.1,210.),"Горздрав"),"only replace the on-building duplicate label"): return
	var reference:Array=[]
	var near_count:=0
	for distant in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry:={"walls":[]}
		var remaining:=Shop.apply(b,entry,polys,region,{},distant,null)
		if not expect(remaining.size()==polys.size()-1 and entry.walls.size()==1 and b.paving.size()==1,"one exact commercial footprint and apron"): return
		if not expect(entry.walls[0][0][0].size()==4 and is_equal_approx(entry.walls[0][3],Shop.HIGH),"outline and roof collision height"): return
		if not expect(reference.is_empty() or reference==entry.walls,"fixed footprint at both LODs"): return
		reference=entry.walls
		if distant:
			if not expect(b.count<near_count*.44,"far omits upper ribs, thin frames and guide rails"): return
		else: near_count=b.count
		var holds:=false
		for a in b.support.faces:
			var p:=Vector2(a.x,a.z)
			var elevation:float=a.y-region.altitude(p)
			if a.x>163.1 and a.z<217. and elevation>.60 and elevation<1.22: holds=true
		if not expect(holds,"raised entrance platform has a standing surface"): return
		var mesh:Mesh=b.mesh(city.mat)
		var arrays=mesh.surface_get_arrays(0)
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var east:=Vector2(53.3,-14.1).normalized()
		var front:=Vector2(165.45,225.15)
		var exposed_green:=false
		var exposed_red:=false
		for k in vertices.size():
			var v:=vertices[k]
			if (Vector2(v.x,v.z)-front).dot(east)<.714: continue
			exposed_green=exposed_green or colors[k]==Shop.GREEN
			exposed_red=exposed_red or colors[k]==Shop.RED
		if not expect(exposed_green and exposed_red,"coloured marquee faces protrude beyond charcoal backing"): return
		if not expect(colors.has(Shop.BLUE) and colors.has(Shop.GREEN) and colors.has(Shop.RED) and colors.has(Shop.YELLOW) and colors.has(Shop.DARK),"different fronts, upper curtain cap and yellow steps"): return
	city.anchor=Walks.point(region,"#yurlov13-front")
	city.queue=[Shop.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(152.46,231.98),false)!=null and city.obstacle(city.anchor,false)==null and city.obstacle(Walks.point(region,"#yurlov13-rear"),false)==null,"obstacle retained and cameras outside"): return
	print("EW YURLOV13 OK: distinct front and rear, fixed two-storey shell, raised entrance")
	quit()
