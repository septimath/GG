extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Shop=preload("res://world/otradnaya_17.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW OTRADNAYA17 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Shop.CELL)[0]
	if not expect(Shop.replaces_label(Vector2(-80.5,1699.5),"Авокадо") and not Shop.replaces_label(Vector2(-82.7,1698.),"Авокадо"),"only retire this stale label"): return
	var reference:Array=[]
	var near_count:=0
	for distant in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry:={"walls":[]}
		var remaining:=Shop.apply(b,entry,polys,region,{},distant,null)
		if not expect(remaining.size()==polys.size()-1 and entry.walls.size()==1,"replace exactly one polygon"): return
		if not expect(entry.walls[0][0][0].size()==8 and b.paving.size()==3,"original recessed contour plus three paving slabs"): return
		if not expect(reference.is_empty() or reference==entry.walls,"identical collision at both LODs"): return
		reference=entry.walls
		if distant:
			if not expect(b.count<near_count*.72,"far tier drops eave ribbing and cabinet seams"): return
		else: near_count=b.count
		var mesh:Mesh=b.mesh(city.mat)
		var data=mesh.surface_get_arrays(0)
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		if not expect(colors.has(Shop.FASCIA) and colors.has(Shop.BRICK) and colors.has(Shop.SILVER) and colors.has(Shop.LIME) and colors.has(Shop.YELLOW),"colour and material groups"): return
	city.anchor=Walks.point(region,"#otradnaya17-front")
	city.queue=[Shop.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(-81.3,1699.5),false)!=null and city.obstacle(city.anchor,false)==null,"building solid, viewpoint outside"): return
	print("EW OTRADNAYA17 OK: exact outline, one-level recessed storefront, near/far folded fascia")
	quit()
