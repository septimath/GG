extends SceneTree
const Site=preload("res://world/severny_7gs1.gd")
const Neighbor=preload("res://world/severny_7gs2.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SEVER7GS1 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var same:Array=[]
	var near:=0
	for far in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry={"walls":[]}
		var rest:=Site.apply(b,entry,polys,region,{},far,null)
		if not expect(rest.size()==polys.size()-1 and entry.walls.size()==1 and entry.walls[0][0][0].size()==8,"preserve entire 8-corner footprint"):return
		if not expect(rest.any(func(p):return Neighbor.matches(p)),"nearby 7Gs2 not taken by replacement"):return
		if not expect(same.is_empty() or same==entry.walls,"same walls at both LODs"):return
		same=entry.walls
		if not expect(b.paving.size()==6,"local entrance surfaces exclude grass"):return
		var incline:=false
		for i in range(0,b.support.faces.size(),3):
			var a:Vector3=b.support.faces[i]
			var c:Vector3=b.support.faces[i+1]
			var d:Vector3=b.support.faces[i+2]
			incline=incline or (absf(a.y-d.y)>.23 and absf(a.y-d.y)<.55 and a.x>-816. and a.x<-811. and a.z>427. and a.z<432. and d.distance_to(c)<3.10)
		if not expect(incline,"physical ramp at surveyed SE entrance"):return
		var mesh:Mesh=b.mesh(city.mat)
		var arr:=mesh.surface_get_arrays(0)
		var coords:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
		var brown:=false
		var short_end:=false
		var long_side:=false
		for j in coords.size():
			var v:=coords[j]
			brown=brown or (colors[j]==Site.BRONZE and absf(v.z-428.95)<3.08 and v.x>-816. and v.x<-811.)
			short_end=short_end or (colors[j]==Site.PINK and v.z>444.)
			long_side=long_side or (colors[j]==Site.PINK and v.x>-807.)
		if not expect(brown and short_end and long_side,"brown canopy plus peach infill on both observed faces"):return
		if far:
			if not expect(b.count<near*.47,"far drops AC, sills, seams, rails"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#sever7gs1-front")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-820.,423.7),false)!=null,"camera outside, 7Gs1 solid"):return
	print("EW SEVER7GS1 OK: exact L footprint, SE clinic entrance/ramp and distinct 7Gs2")
	quit()
