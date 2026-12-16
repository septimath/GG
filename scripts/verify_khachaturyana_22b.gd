extends SceneTree
const Site=preload("res://world/khachaturyana_22b.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Surface=preload("res://world/walk_surface.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH22B FAIL ",msg)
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
	if not expect(matches.size()==1,"one exact 12-vertex residential outline"):return
	var base:float=region.altitude(Vector2(-820.0,938.3))
	var complexity:=0
	for far in [false,true]:
		var e={"walls":[],"fronts":{}}
		var b=Batch.new()
		city.building(b,e,matches[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][0][0].size()==12 and e.walls[0][3]==Site.H,"stock compound collision and height envelope"):return
		var m:Mesh=b.mesh(city.mat)
		var ar:=m.surface_get_arrays(0)
		var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
		var pts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV2]
		var roof:=0
		var skylights:=0
		var brick:=0
		for i in pts.size():
			if uv[i]==Vector2(8.,2.) and pts[i].y>base+7.8:roof+=1
			if uv[i].x==6. and pts[i].y>base+5.25:skylights+=1
			if colors[i]==Site.BRICK:brick+=1
		if not expect(roof>=6 and skylights==28 and brick>=48,"split tile roof silhouette and seven visible skylights"):return
		if far:
			if not expect(b.count<complexity,"remote windows retain outline with fewer small fixtures"):return
		else: complexity=b.count
	city.anchor=Walks.point(region,"#khach22b")
	city.queue=[Site.CELL]
	city.pump()
	var house:=Vector2(-820.0,929.8)
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(house,false)!=null,"street view clear and house wall intact"):return
	var low:=Surface.level(city,house,base,base+10.)
	if not expect(low>base+5.95 and low<base+7.99,"roof support follows exposed sloping mesh instead of a flat 8m plateau"):return
	print("EW KHACH22B OK: distinct brick house, pitched roof and mesh-based support")
	quit()
