extends SceneTree
## Godot 4.8: --headless --path game --script "$PWD/scripts/verify_greenpark.gd"
const Region=preload("res://world/region.gd")
const Model=preload("res://world/greenpark.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	run.call_deferred()

func fail(msg:String):
	printerr("EW GREEN PARK FAILED ",msg)
	quit(1)

func run():
	var region=Region.new()
	if not region.read(): fail("world data"); return
	if Model.podium_color(0,true)==Model.podium_color(1,true) or Model.upper_color(2,11,2,Model.WALL)==Model.upper_color(2,11,3,Model.WALL):
		fail("street-specific podiums and three brick courses"); return
	if Model.upper_color(3,20,2,Model.WALL)==Model.WALL or Model.upper_color(3,20,3,Model.WALL)!=Model.WALL:
		fail("continuous separated boulevard bands"); return
	if Model.upper_color(4,20,0,Model.WALL)==Model.WALL or Model.upper_color(4,20,2,Model.WALL)!=Model.WALL:
		fail("alternating white and colour levels facing the dry fountain"); return
	var units:=0
	var near_vertices:=0
	var far_vertices:=0
	for id in Model.SOURCES:
		var polys:Array=region.cell(id)[0]
		var matched:=Model.match_rows(id,polys)
		if matched.size()!=Model.SOURCES[id].size(): fail("address selectors "+str(id)); return
		var current:=Batch.new()
		var vista:=Batch.new()
		var a:={"walls":[]}
		var b:={"walls":[]}
		var remaining:=Model.apply(id,current,a,polys,region,{},false)
		Model.apply(id,vista,b,polys,region,{},true)
		if remaining.size()!=polys.size()-matched.size() or a.walls!=b.walls:
			fail("preserved collisions at both LODs "+str(id)); return
		for i in matched.size():
			var row:Array=matched[i]
			var wall:Array=a.walls[i]
			if wall[0][0]!=Model.ring(row[4]) or wall[1]!=Model.paint_key(row) or wall[3]!=row[0]:
				fail("original wall ring, key, and height"); return
		if current.count<=vista.count or current.count>42000 or vista.count>12000:
			fail("bounded geometry "+str([id,current.count,vista.count])); return
		var changed=polys.duplicate()
		changed.erase(matched[0])
		var fallback:=Batch.new()
		var empty:={"walls":[]}
		if Model.apply(id,fallback,empty,changed,region,{},false)!=changed or fallback.count!=0 or not empty.walls.is_empty():
			fail("changed extract must keep generic renderer"); return
		units+=Model.SECTIONS[id].size()
		near_vertices+=current.count
		far_vertices+=vista.count
	print("EW GREEN PARK OK ",units," sections, ",near_vertices,"/",far_vertices," near/far vertices")
	quit()
