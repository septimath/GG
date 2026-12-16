extends SceneTree
const Site=preload("res://world/olonetskaya_13.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Batch=preload("res://world/batch.gd")
const Walks=preload("res://world/walks.gd")

func _initialize():
	verify.call_deferred()

func check(ok:bool,reason:String)->bool:
	if not ok:
		printerr("EW OLON13 FAIL ",reason)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not check(region.read(),"region"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var items:Array=[]
	for poly in region.cell(Site.CELL)[0]:
		if Site.matches(poly):items.append(poly)
	if not check(items.size()==1,"sole matched address"):return
	var count:=0
	var source=items[0]
	var near_wall:Array=[]
	var a:=Vector2(source[4][0],source[4][1])
	var d:=Vector2(source[4][2],source[4][3])
	var normal:=Vector2(a.y-d.y,d.x-a.x).normalized()
	for far in [false,true]:
		var b=Batch.new()
		var e={"walls":[],"fronts":{},"balconies":[]}
		city.building(b,e,source,far)
		if not check(e.walls.size()==1 and e.walls[0][0].size()==2 and e.walls[0][0][0].size()==12 and e.walls[0][0][1].size()==4 and e.walls[0][3]==11.,"unchanged roof, perimeter and courtyard"):return
		if not check(not far or near_wall==e.walls[0][0],"identical near/far rings"):return
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var strips:=0
		var trims:=0
		for i in points.size():
			if colors[i]==Site.BRICK:
				var p:=Vector2(points[i].x,points[i].z)
				if not check(absf((p-a).dot(normal)-.027)<.02,"terracotta on photographed street edge only"):return
				strips+=1
			if colors[i]==Site.SILL:trims+=1
		if not check(strips>=8 and (trims==0 if far else trims>=100),"brick bands persist; distant mesh omits fine sills"):return
		if far and not check(b.count<count,"far geometry simplification"):return
		if not far:
			count=b.count
			near_wall=e.walls[0][0]
	if not check(Walks.SPOTS.has("#olon13-street"),"public sidewalk camera"):return
	print("EW OLON13 OK: street-specific facade, original footprint, three floors and courtyard retained")
	quit()
