extends SceneTree
const Site=preload("res://world/dekabristov_15_spar.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SPAR15 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var selected=[]
	for p in region.cell(Site.CELL)[0]:
		if Site.matches(p):selected.append(p)
	if not expect(selected.size()==1,"only the 16-corner grocery block matches"):return
	var walls:Array=[]
	var near_count:=0
	var front:=Vector2(-1046.8,530.85)
	var normal:=Vector2(-26.9,47.).normalized()
	var right:=Vector2(normal.y,-normal.x)
	var reference_y:float=region.altitude(Vector2(-1081.,508.7))
	for far in [false,true]:
		var b=Batch.new()
		var entry={"walls":[],"fronts":{}}
		city.building(b,entry,selected[0],far)
		if not expect(entry.walls.size()==1 and entry.walls[0][0][0].size()==16 and entry.walls[0][3]==5.,"existing side footprint and support height retained"):return
		if not expect(walls.is_empty() or walls[0][0]==entry.walls[0][0],"near and far share collision outline"):return
		walls=entry.walls
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var kinds:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var high_red_x:=INF
		var fascia_red:=false
		var window_count:=0
		var roof_vertices:=0
		for i in xyz.size():
			var xyz_i:=xyz[i]
			var offset:=Vector2(xyz_i.x,xyz_i.z)-front
			var local_y:=xyz_i.y-reference_y
			if colors[i]==Site.RED:
				if not expect(absf(offset.dot(normal))<.43,"red colors isolated to the documented street-front edge"):return
				if local_y>3.25:high_red_x=minf(high_red_x,offset.dot(right))
				fascia_red=fascia_red or (offset.dot(right)<-20. and local_y<3.)
			if kinds[i].x==6. and absf(offset.dot(normal))<.12 and local_y>0. and local_y<3.:
				window_count+=1
			if is_equal_approx(local_y,5.) and not (absf(offset.dot(normal))<.10):roof_vertices+=1
		if not expect(high_red_x>10. and high_red_x<20. and fascia_red and window_count>=32 and roof_vertices>24,"right/east red entry, thin left retail fascia above broad glass, full stock flat roof"):return
		if far:
			if not expect(b.count<near_count,"far omits fine mullions and doors"):return
		else:near_count=b.count
	city.anchor=Walks.point(region,"#spar15-front")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-1063.36,503.72),false)!=null,"public pavement outside the solid mall remains open"):return
	print("EW SPAR15 OK: preserve sixteen-corner volume, east red portal, retail glazing and both LODs")
	quit()
