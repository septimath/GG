extends SceneTree
const Site=preload("res://world/severny_9a.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SEVER9A FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var near:=0
	var walls:Array=[]
	var art_base:=Vector2(-799.85,321.30)
	var art_normal:=Vector2(33.2,-66.3).normalized()
	for far in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		var entry={"walls":[]}
		var rest:=Site.apply(b,entry,polys,region,{},far)
		if not expect(rest.size()==polys.size()-1 and entry.walls.size()==1 and entry.walls[0][0][0].size()==9,"preserve rounded nine-point footprint with one exact replacement"):return
		if not expect(walls.is_empty() or walls==entry.walls,"same support perimeter/material in both LODs"):return
		walls=entry.walls
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var red_seen:=false
		var roof_seen:=false
		var glass_seen:=false
		var levels:Dictionary={}
		for i in points.size():
			var p:=points[i]
			var distance:float=(Vector2(p.x,p.z)-art_base).dot(art_normal)
			if colors[i]==Site.RED:
				if not expect(absf(distance)<.13,"red stencil paint exists only on the boulevard wall"):return
				red_seen=true
			if colors[i]==Site.GLASS and p.x>-789. and p.z>340.:glass_seen=true
			if colors[i]==Site.ROOF:roof_seen=roof_seen or p.x<-832.
			if colors[i]==Site.DARK and p.x<-788. and p.z>341.:
				levels[roundi(p.y/.2)]=true
		if not expect(red_seen and glass_seen and roof_seen and levels.size()>=Site.FLOORS,"mural, stepped stair glazing, flat roof and deck bands"):return
		if far:
			if not expect(b.count<near*.79,"far omits window grids and fine vent screens"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#sever9a-corner")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-790.2,346.9),false)!=null,"external camera and existing parkade context"):return
	print("EW SEVER9A OK: exact rounded parkade footprint, eight decks and original northeast graphics")
	quit()
