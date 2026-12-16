extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Pavilion=preload("res://world/yurlovskiy_17b.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YURLOV17B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Pavilion.CELL)[0]
	if not expect(Pavilion.replaces_label(Vector2(-95.6,-114.8),"Магнит") and not Pavilion.replaces_label(Vector2(-93.,-116.),"Магнит"),"retire only this stale grocery label"): return
	var reference:Array=[]
	var near_count:=0
	for distant in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		var entry:={"walls":[]}
		var remaining:=Pavilion.apply(b,entry,polys,region,{},distant,null)
		if not expect(remaining.size()==polys.size()-1 and entry.walls.size()==1,"exact frontage only"): return
		if not expect(entry.walls[0][0][0].size()==6,"inset footprint retained"): return
		if not expect(reference.is_empty() or reference==entry.walls,"same collision shell in each LOD"): return
		reference=entry.walls
		if distant:
			if not expect(b.count<near_count*.66,"distant profile removes rail and panel joins"): return
		else: near_count=b.count
		var mesh:Mesh=b.mesh(city.mat)
		var data=mesh.surface_get_arrays(0)
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		if not expect(colors.has(Pavilion.GREEN) and colors.has(Pavilion.RED) and colors.has(Pavilion.SIGN) and colors.has(Pavilion.TILE),"door colors, awning, sign and grey panel mass"): return
		var alt:float=region.altitude(Vector2(-99.,-118.))
		var high:=false
		for v in verts: high=high or v.y>alt+7.7
		if not expect(high,"height of the separate upper slab"): return
		var has_ramp:=false
		for k in range(0,b.support.faces.size(),3):
			var a:Vector3=b.support.faces[k]
			var d:Vector3=b.support.faces[k+1]
			var e:Vector3=b.support.faces[k+2]
			if absf(a.y-d.y)>.6 and absf((e-a).cross(d-a).normalized().y)>.94 and a.y<alt+1.7 and d.y<alt+1.7:
				has_ramp=true
		if not expect(has_ramp,"real sloped standing surface outside the hull"): return
	city.anchor=Walks.point(region,"#yurlov17b-front")
	city.queue=[Pavilion.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(-102.,-118.),false)!=null,"mapped pavilion remains solid"): return
	if not expect(city.obstacle(Walks.point(region,"#yurlov17b-front"),false)==null and city.obstacle(Walks.point(region,"#yurlov17b-corner"),false)==null,"both photo view positions are outdoors"): return
	print("EW YURLOV17B OK: inset retail volume, grey walls, true walking ramp and far LOD")
	quit()
