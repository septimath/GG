extends SceneTree
const Site=preload("res://world/khachaturyana_18a.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Lawn=preload("res://world/lawn.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH18A FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var matches=[]
	for p in region.cell(Site.CELL)[0]:
		if Site.matches(p):matches.append(p)
	if not expect(matches.size()==1,"exact eight-vertex store separated from tower and bank"):return
	var count:=0
	for far in [false,true]:
		var e={"walls":[],"fronts":{}}
		var b=Batch.new()
		if not far: b.paving=[]
		city.building(b,e,matches[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][0][0].size()==8 and e.walls[0][3]==4.,"stock collision outline and height"):return
		var m:Mesh=b.mesh(city.mat)
		var ar:=m.surface_get_arrays(0)
		var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
		var pts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
		var south:=0
		var west:=0
		for i in pts.size():
			if colors[i]!=Site.BLIND:continue
			if pts[i].z>961 and pts[i].x>-1029:south+=1
			if pts[i].x<-1025 and pts[i].z<=965.0:west+=1
		if not expect(south>=12 and west>=12,"separate southern and western divided windows"):return
		var pavement_modes:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV2]
		var paving_vertices:=0
		for i in pts.size():
			if colors[i]!=Site.APPROACH:continue
			if not expect(pavement_modes[i]==Vector2(1,4),"continuous asphalt without painted road markings"):return
			var point:=Vector2(pts[i].x,pts[i].z)
			if not expect(absf(pts[i].y-region.altitude(point)-.049)<.004,"terrain-fitted walk without raised step"):return
			paving_vertices+=1
		if not expect(paving_vertices>=12,"apron also visible at distance"):return
		if far:
			if not expect(b.count<count,"simplified remote commercial details"):return
		else:
			count=b.count
			var ring:PackedVector2Array=e.walls[0][0][0]
			var grass=Lawn.new()
			for dims in [[2,3,Site.WEST_DEPTH],[4,5,Site.SOUTH_DEPTH]]:
				var a:=ring[dims[0]]
				var d:=ring[dims[1]]
				var c:=(a+d)*.5
				var n:=Site.outward(a,d)
				if not expect(grass.blocked(c+n*(dims[2]*.46),b.paving,[]),"grass excluded from each verified surface"):return
				if not expect(not grass.blocked(c+n*(dims[2]+2.3),b.paving,[]),"nearby sod is not broadly removed"):return
			grass.free()
	city.anchor=Walks.point(region,"#khach18a")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-1015.38,956.94),false)!=null,"clear nearby walk and intact collision"):return
	print("EW KHACH18A OK: exact shop, two documented faces, terrain-following approaches, lawn retained and stable footprint")
	quit()
