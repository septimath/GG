extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Shop=preload("res://world/yurlovskiy_5.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YURLOV5 FAIL ",msg)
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
		if not expect(remaining.size()==polys.size()-1 and entry.walls.size()==1,"matched exact four-vertex store"): return
		if not expect(entry.walls[0][0][0].size()==4 and b.paving.size()==2,"outline and public approach"): return
		if not expect(reference.is_empty() or reference==entry.walls,"both LODs keep collision"): return
		reference=entry.walls
		if distant:
			if not expect(b.count<near_count*.62,"simplified far screen, no railings or thin joints"): return
		else: near_count=b.count
		var mesh:Mesh=b.mesh(city.mat)
		var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not expect(colors.has(Shop.GREEN) and colors.has(Shop.TILE) and colors.has(Shop.RED) and colors.has(Shop.YELLOW),"green cap, glazing, tile and entrance"): return
		var walkable:=false
		for k in range(0,b.support.faces.size(),3):
			var a:Vector3=b.support.faces[k]
			var d:Vector3=b.support.faces[k+1]
			var e:Vector3=b.support.faces[k+2]
			if absf(a.y-d.y)>.45 and absf(a.y-d.y)<.84 and absf((e-a).cross(d-a).normalized().y)>.96:
				var foot:=a if a.y<d.y else d
				walkable=absf(foot.y-region.altitude(Vector2(foot.x,foot.z)))<.13
		if not expect(walkable,"actual sloped standing faces"): return
	city.anchor=Walks.point(region,"#yurlov5-front")
	city.queue=[Shop.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(357.,508.),false)!=null and city.obstacle(city.anchor,false)==null and city.obstacle(Walks.point(region,"#yurlov5-east"),false)==null,"original obstacle with outdoor views"): return
	print("EW YURLOV5 OK: north entry, east shop side, ramp, near/far shell")
	quit()
