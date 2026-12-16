extends SceneTree
const Shops=preload("res://world/severny_7b.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SEVER7B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Shops.CELL)[0]
	var count:=0
	var footprint:Array=[]
	for far in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry:={"walls":[]}
		var remain:=Shops.apply(b,entry,polys,region,{},far,null)
		if not expect(remain.size()==polys.size()-1 and entry.walls.size()==1,"only exact 7B contour replaced"):return
		if not expect(footprint.is_empty() or footprint==entry.walls,"same silhouette footprint/collision at both LODs"):return
		footprint=entry.walls
		if not expect(b.paving.size()>=21,"front apron masks grass and ties to DEM"):return
		var ramps:=0
		for i in range(0,b.support.faces.size(),3):
			var a:Vector3=b.support.faces[i]
			var c:Vector3=b.support.faces[i+1]
			var d:Vector3=b.support.faces[i+2]
			if maxf(absf(a.y-c.y),absf(a.y-d.y))>.26 and a.z>262. and d.z>262. and (c-a).distance_to(d-a)<4.1:
				ramps+=1
		if not expect(ramps>=2,"walkable local graded approach, not just a painted ramp"):return
		var mesh:Mesh=b.mesh(city.mat)
		var rows:=mesh.surface_get_arrays(0)
		var positions:PackedVector3Array=rows[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=rows[Mesh.ARRAY_COLOR]
		var blue:=false
		var west:=false
		var east:=false
		var ribbon:=false
		for i in positions.size():
			var p:=positions[i]
			blue=blue or (colors[i]==Shops.BLUE and p.z>269.)
			west=west or (colors[i]==Shops.TAUPE and p.x<-860. and p.z>270.)
			east=east or (colors[i]==Shops.TAUPE and p.x>-841. and p.z>262.)
			ribbon=ribbon or (colors[i]==Shops.GLASS and p.x>-860. and p.z>263.)
		if not expect(blue and west and east and ribbon,"two projecting bays, clinic blue and upper ribbon survive far"):return
		if far:
			if not expect(b.count<count*.42,"far drops masonry tooling and roof lamps"):return
		else:count=b.count
	city.anchor=Walks.point(region,"#sever7b-front")
	city.queue=[Shops.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-853.8,258.9),false)!=null,"both active preview point and solid footprint"):return
	print("EW SEVER7B OK: exact 7B footprint, two frontage bays, glass ribbon and graded plaza in both LODs")
	quit()
