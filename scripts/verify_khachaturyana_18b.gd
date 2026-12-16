extends SceneTree
const Site=preload("res://world/khachaturyana_18b.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()

func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH18B FAIL ",msg)
		quit(1)
	return ok

func verify():
	var reg=Region.new()
	if not expect(reg.read(),"compiled city"):return
	var matches:Array=[]
	for poly in reg.cell(Site.CELL)[0]:
		if Site.matches(poly):matches.append(poly)
	if not expect(matches.size()==1,"single exact courtyard outline"):return
	var city=City.new()
	root.add_child(city)
	city.setup(reg)
	var near:=0
	for far in [false,true]:
		var b:=Batch.new()
		var entry={"walls":[]}
		city.building(b,entry,matches[0],far)
		if not expect(entry.walls.size()==1 and entry.walls[0][1]==Site.KEY and entry.walls[0][3]==Site.FENCE,"correct contour and fence height"):return
		var ring:PackedVector2Array=entry.walls[0][0][0]
		for i in ring.size():
			if not expect(ring[i].is_equal_approx(Vector2(Site.RING[i*2],Site.RING[i*2+1])),"old outline retained, no extension onto path"):return
		var mesh:ArrayMesh=b.mesh(city.mat)
		var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not expect(colors.count(Site.FRAME)>100 and colors.count(Site.RED)>30 and colors.count(Site.SHED)>=24,"visible enclosure and internal silhouette in both LODs"):return
		if far:
			if not expect(b.count*2<near and colors.count(Site.INK)==0,"pattern filtered entirely from distant mesh"):return
		else:
			near=b.count
			if not expect(colors.count(Site.INK)>100,"near mesh carries leaf pattern"):return
	var camera:Vector2=Walks.point(reg,"#khach18b")
	city.anchor=camera
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(-833.,1062.9),false)!=null and city.obstacle(camera,false)==null,"keeps fence solid and the existing path clear"):return
	print("EW KHACH18B OK: exact contour, visible leafy screening, clear approach")
	quit()
