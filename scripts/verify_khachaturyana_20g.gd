extends SceneTree
const Kiosk=preload("res://world/khachaturyana_20g.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH20G FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var point:Vector2=region.project(37.603936,55.861964)
	var camera:Vector2=Walks.point(region,"#khach20g")
	for p in region.cell(Kiosk.CELL)[0]:
		var ring:=PackedVector2Array()
		for j in int(p[3][0]): ring.append(Vector2(p[4][j*2],p[4][j*2+1]))
		if not expect(not Geometry2D.is_point_in_polygon(point,ring),"authored kiosk remains absent from stock outlines"):return
	var near_count:=0
	var footprint:=PackedVector2Array()
	for distant in [false,true]:
		var b=Batch.new()
		b.paving=[]
		var entry:={"walls":[]}
		Kiosk.draw(b,entry,region,distant,null)
		var wall:Array=entry.walls[0]
		var ring:PackedVector2Array=wall[0][0]
		if not expect(entry.walls.size()==1 and wall[1]==Kiosk.KEY and ring.size()==4 and wall[3]==Kiosk.HEIGHT,"one collidable exterior shell"):return
		if not expect(Geometry2D.is_point_in_polygon(point,ring) and not Geometry2D.is_point_in_polygon(camera,ring),"pin inside surveyed exterior and camera on street"):return
		if not expect(b.paving.size()==20,"terrain-following asphalt approach with grass suppression"):return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var glazing:=0
		var body:=0
		for c in colors:
			if c==Kiosk.GLASS:glazing+=1
			if c==Kiosk.WALL:body+=1
		if not expect(glazing>=4 and body>=24,"both LODs preserve slate body and street-facing glazing"):return
		if distant:
			if not expect(footprint==ring and b.count<near_count,"same silhouette footprint, fewer details remotely"):return
		else:
			near_count=b.count
			footprint=ring
	city.anchor=camera
	city.queue=[Kiosk.CELL]
	city.pump()
	if not expect(city.obstacle(point,false)!=null and city.obstacle(camera,false)==null,"streamed kiosk is solid; documented street viewpoint remains clear"):return
	print("EW KHACH20G OK: missing kiosk exterior added without replacing nearby geometry")
	quit()
