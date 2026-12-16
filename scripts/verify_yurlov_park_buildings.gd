extends SceneTree
const Sites=preload("res://world/yurlov_park_buildings.gd")
const Ice=preload("res://world/yurlov_6_ice.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Batch=preload("res://world/batch.gd")
const Walks=preload("res://world/walks.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YURLOV PARK FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"packed OSM"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var count:=0
	for p in region.cell(Vector2i(1,0))[0]:
		if Ice.matches(p):
			if not expect(not Sites.matches(p,Sites.HALL,8.),"white arena never matches the red hall"):return
			count+=1
	if not expect(count==1,"white rink remains independent"):return
	for i in 2:
		var cell:=Vector2i(1,0) if i==0 else Vector2i(0,0)
		var ring:Array=Sites.HALL if i==0 else Sites.SERVICE
		var height:=8. if i==0 else 4.
		var matches=[]
		for p in region.cell(cell)[0]:
			if Sites.matches(p,ring,height):matches.append(p)
		if not expect(matches.size()==1,"independent exact quadrilateral"):return
		var near_count:=0
		var walls:Array=[]
		for far in [false,true]:
			var b=Batch.new()
			var entry={"walls":[],"fronts":{}}
			city.building(b,entry,matches[0],far)
			if not expect(entry.walls.size()==1 and entry.walls[0][0][0].size()==4 and entry.walls[0][3]==(Sites.CREST if i==0 else 4.),"preserve plan, no change to service height"):return
			if not expect(walls.is_empty() or walls[0][0]==entry.walls[0][0],"same perimeter at both distances"):return
			walls=entry.walls
			var arrays:Array=b.mesh(city.mat).surface_get_arrays(0)
			var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
			var street:=0
			var roof:=0
			var n:=Vector2(float(ring[7])-ring[1],float(ring[0])-ring[6]).normalized()
			var a:=Vector2(ring[0],ring[1])
			for k in xyz.size():
				var p:=xyz[k]
				if i==0 and uv[k].x==6.:
					if not expect(absf((Vector2(p.x,p.z)-a).dot(n))<.15,"red hall glazing only on south gable"):return
					street+=1
				if i==0 and colors[k]==Sites.ROOF:roof+=1
				if i==1 and (colors[k]==Sites.UPPER or colors[k]==Sites.LOWER):
					if not expect(absf((Vector2(p.x,p.z)-a).dot(n))<.08,"10с1 work restricted to the observed wall"):return
					street+=1
			if not expect(street>=(16 if i==0 else 8) and (i==1 or roof==4),"documented street geometry and gable roof"):return
			if far:
				if not expect(b.count<near_count,"far avoids fine grooves or shutter joins"):return
			else:near_count=b.count
		city.anchor=Walks.point(region,"#yurlov6-red" if i==0 else "#yurlov10s1")
		city.queue=[cell]
		city.pump()
		if not expect(city.obstacle(city.anchor,false)==null,"public views outside solid structures"):return
	print("EW YURLOV PARK OK: two exact independent buildings, south gable and surveyed service facade")
	quit()
