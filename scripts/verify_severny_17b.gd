extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Shop=preload("res://world/severny_17b.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SEVER17B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Shop.CELL)[0]
	var reference:Array=[]
	var near_count:=0
	for distant in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry:={"walls":[]}
		var remaining:=Shop.apply(b,entry,polys,region,{},distant,null)
		if not expect(remaining.size()==polys.size()-1 and entry.walls.size()==1 and b.paving.size()==4,"single polygon matched and local park footpath"): return
		if not expect(entry.walls[0][0][0].size()==4 and is_equal_approx(entry.walls[0][3],Shop.HIGH),"mapped collision and single-storey roof"): return
		if not expect(reference.is_empty() or reference==entry.walls,"stable obstacle at both LODs"): return
		reference=entry.walls
		if distant:
			if not expect(b.count<near_count*.46,"far omits ribs and railings"): return
		else: near_count=b.count
		var ramp:=false
		var joins_park:=false
		for k in range(0,b.support.faces.size(),3):
			var a:Vector3=b.support.faces[k]
			var d:Vector3=b.support.faces[k+1]
			var e:Vector3=b.support.faces[k+2]
			var edge:=Vector2(d.x+e.x,d.z+e.z)*.5
			joins_park=joins_park or edge.distance_squared_to(Shop.PARK_JOIN)<.001
			if absf(a.y-d.y)>.22 and absf(a.y-d.y)<.53 and absf((e-a).cross(d-a).normalized().y)>.96:
				var foot:=a if a.y<d.y else d
				ramp=ramp or absf(foot.y-region.altitude(Vector2(foot.x,foot.z)))<.13
		if not expect(ramp and joins_park,"graded ramp and physical connection to the mapped park path"): return
		var mesh:Mesh=b.mesh(city.mat)
		var data=mesh.surface_get_arrays(0)
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var orange_s:=false
		var orange_n:=false
		var wood_n:=false
		for k in verts.size():
			var v:Vector3=verts[k]
			orange_s=orange_s or (colors[k]==Shop.ORANGE and v.z>186.9)
			orange_n=orange_n or (colors[k]==Shop.ORANGE and v.z<182.)
			wood_n=wood_n or (colors[k]==Shop.TIMBER and v.z<181.)
		if not expect(orange_s and not orange_n and wood_n,"orange on the park side, timber only where observed north"): return
	city.anchor=Walks.point(region,"#sever17b-front")
	city.queue=[Shop.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(-407.29,183.56),false)!=null and city.obstacle(city.anchor,false)==null and city.obstacle(Walks.point(region,"#sever17b-road"),false)==null,"building solid with both camera positions outside"): return
	print("EW SEVER17B OK: park entrance, road timber, graded ramp, matched polygon and LOD")
	quit()
