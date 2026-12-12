extends SceneTree
## Test with the same local region package as scripts/export.sh.
const CITY=preload("res://world/city.gd")
const REGION=preload("res://world/region.gd")
const SEAMS=preload("res://world/building_seams.gd")
const OWNER=Vector2i(-8,3)
const OTHER=Vector2i(-8,2)
const NORTH=Vector2(-1932.,765.)
const SOUTH=Vector2(-1930.,920.)
const MODES=[Vector2i(1,1000),Vector2i(3,2000)]

func _initialize()->void:
	run.call_deferred()

func load_cell(city,id:Vector2i)->void:
	city.queue.append(id)
	city.pump()

func roof_sides(entry,level:float)->Vector2i:
	var meshes:Array=[]
	for node in entry.node.get_children():
		if node is MeshInstance3D: meshes.append(node)
	if meshes.size()<2: return Vector2i.ZERO
	var buffer:Array=meshes[1].mesh.surface_get_arrays(0)
	var points:PackedVector3Array=buffer[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=buffer[Mesh.ARRAY_NORMAL]
	var count:=Vector2i.ZERO
	for i in points.size():
		var p:=points[i]
		if normals[i].y<.99 or absf(p.y-level)>.015 or p.x< -1939. or p.x> -1921.:
			continue
		if p.z<SEAMS.CUT_Z-.05: count.x+=1
		elif p.z>SEAMS.CUT_Z+.05: count.y+=1
	return count

func run()->void:
	var region=REGION.new()
	if not region.read():
		fail("regional data")
		return
	var city=CITY.new()
	root.add_child(city)
	city.setup(region)
	var owners:=0
	var originals:=0
	for cell in city.seams.patches:
		for seam in city.seams.patches[cell].values():
			originals+=1
			if seam.joined.is_empty(): continue
			owners+=1
			var outline:=SEAMS.ring(seam.joined)
			if seam.joined[0]!=seam.source[0] or seam.joined[5].size()!=(outline.size()-2)*3:
				fail("stable source heights and complete roof triangulation")
				return
			for i in outline.size():
				if absf(outline[i].y-SEAMS.CUT_Z)<.025 and absf(outline[i-1].y-SEAMS.CUT_Z)<.025:
					fail("no internal clipping edge")
					return
	if owners!=3 or originals!=6:
		fail("three exact joined models; six source records")
		return
	var patch:Dictionary=city.seams.patches[OWNER]["-1938.0,860.2"]
	var height:float=region.altitude(patch.datum)+44.
	var hit:=Vector2i.ZERO
	for mode in MODES:
		for distance in [0.,615.]:
			city.reset()
			city.quality=mode.x
			city.radius=mode.y
			city.anchor=Vector2(OWNER)*256.+Vector2(128.+distance,128.)
			load_cell(city,OWNER)
			var entry:Dictionary=city.loaded[OWNER]
			var sides:=roof_sides(entry,height)
			if entry.far!=(distance>0.) or sides.x==0 or sides.y==0:
				fail("single owner draws both sides at near and far LODs")
				return
			if hit!=Vector2i.ZERO and hit!=sides:
				fail("roof vertices and datum independent of LOD and range")
				return
			hit=sides
			load_cell(city,OTHER)
			var north=city.obstacle(NORTH,false)
			var south=city.obstacle(SOUTH,false)
			if not north or not south or north[1]!="-1926.3,751.0" or south[1]!="-1938.0,860.2" or north[3]!=44. or south[3]!=44.:
				fail("original two collision footprints and keys across LOD/range changes")
				return
			await process_frame
	print("EW BUILDING SEAMS OK: 3 shells, near/far and 1/2 km, source collisions retained")
	city.queue_free()
	await process_frame
	quit()

func fail(message:String)->void:
	printerr("EW BUILDING SEAMS FAILED: ",message)
	quit(1)
