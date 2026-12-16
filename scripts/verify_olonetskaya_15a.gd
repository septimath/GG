extends SceneTree
const Site=preload("res://world/olonetskaya_15a.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW OLON15A FAIL ",msg)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not check(region.read(),"world data"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var matched:Dictionary={}
	for poly in region.cell(Site.CELL)[0]:
		var mode:=Site.kind(poly)
		if mode==0:continue
		if not check(not matched.has(mode),"each wing matches exactly once"):return
		matched[mode]=poly
	if not check(matched.size()==2,"main and annex remain distinct"):return
	for mode in [1,2]:
		var base_poly:Array=matched[mode]
		var ring_data=base_poly[4]
		var rings:Array=[]
		var near_count:=0
		var face_normal:=Vector2(float(ring_data[1])-ring_data[3],float(ring_data[2])-ring_data[0]).normalized()
		var face_point:=Vector2(ring_data[0],ring_data[1])
		for far in [false,true]:
			var b=Batch.new()
			var e={"walls":[],"fronts":{}}
			city.building(b,e,base_poly,far)
			if not check(e.walls.size()==1 and e.walls[0][0][0].size()==(7 if mode==1 else 4) and e.walls[0][3]==(8. if mode==1 else 4.),"each existing perimeter and height unchanged"):return
			if not check(rings.is_empty() or e.walls[0][0]==rings,"consistent near/far perimeter"):return
			rings=e.walls[0][0]
			var mesh:Mesh=b.mesh(city.mat)
			var arrays:=mesh.surface_get_arrays(0)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var portals:=0
			var skin:=0
			for i in points.size():
				var xy:=Vector2(points[i].x,points[i].z)
				var offset:float=(xy-face_point).dot(face_normal)
				if colors[i]==Site.ROOF:
					if not check(offset>=-.015 and offset<=1.17,"roof accent only over the photographed eastern door"):return
					if offset>.40:portals+=1
				if colors[i]==(Site.LIGHT if mode==1 else Site.ANNEX_LIGHT):
					if absf(offset)<.050:skin+=1
			if not check(portals>=4 and skin>=4,"each facade gets its own gabled canopy"):return
			if far:
				if not check(b.count<near_count,"far sheds fine window and threshold detail"):return
			else:near_count=b.count
	city.anchor=Walks.point(region,"#olon15a-corner")
	city.queue=[Site.CELL]
	city.pump()
	if not check(city.obstacle(city.anchor,false)==null,"shared exterior walk remains available"):return
	print("EW OLON15A OK: independent east walls, two proven gables, unchanged roofs and volumes")
	quit()
