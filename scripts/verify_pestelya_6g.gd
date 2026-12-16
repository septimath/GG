extends SceneTree
const Shop=preload("res://world/pestelya_6g.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Batch=preload("res://world/batch.gd")
const Walks=preload("res://world/walks.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW PEST6G FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Shop.CELL)[0]
	var near_count:=0
	var outline:Array=[]
	for far in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry={"walls":[]}
		var result:=Shop.apply(b,entry,polys,region,{},far,null)
		if not expect(result.size()==polys.size()-1 and entry.walls.size()==1,"one retail outline replaced, not residential #6"):return
		if not expect(outline.is_empty() or outline==entry.walls,"collision stable"):return
		if not expect(b.paving.size()>=10,"asphalt margin follows DEM and excludes grass"):return
		outline=entry.walls
		var mesh:Mesh=b.mesh(city.mat)
		var rows:=mesh.surface_get_arrays(0)
		var coords:PackedVector3Array=rows[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=rows[Mesh.ARRAY_COLOR]
		var ribbon:=false
		var south:=false
		var curb:=false
		for j in coords.size():
			var v:=coords[j]
			ribbon=ribbon or (colors[j]==Shop.GLASS and v.x>-318. and v.z>571. and v.z<574.)
			south=south or (colors[j]==Shop.GREEN and v.z>575.5)
			curb=curb or (colors[j]==Shop.AMBER and v.x>-315. and v.z>573.)
		if not expect(ribbon and south and curb,"east glazing, south sign and southeast steps"):return
		if far:
			if not expect(b.count<near_count*.55,"far trims joints, letters and fine framing"):return
		else:near_count=b.count
	city.anchor=Walks.point(region,"#pestelya6g-front")
	city.queue=[Shop.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-320.4,565.9),false)!=null,"camera out, pavilion solid"):return
	print("EW PEST6G OK: exact pavilion, 2026 east frontage, sign and both LODs")
	quit()
