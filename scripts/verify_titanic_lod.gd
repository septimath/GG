extends SceneTree
## Regression: never fall back to beige OSM extrusion in the streamed horizon.
const CITY=preload("res://world/city.gd")
const REGION=preload("res://world/region.gd")
const HOUSE=preload("res://world/khachaturyana.gd")
const CELLS=[Vector2i(-6,5),Vector2i(-7,5)]

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var city=CITY.new()
	var region=REGION.new()
	if not region.read():
		fail("regional data")
		return
	root.add_child(city)
	city.setup(region)
	var heights:Array=[]
	var walls:Array=[]
	for radius in [1000,2000]:
		for distant in [false,true]:
			city.reset()
			city.anchor=Vector2(-1540.,730.) if distant else Vector2(-1512.,1324.)
			city.radius=radius
			for cell in CELLS:
				city.queue.append(cell)
				city.pump()
			if city.loaded[CELLS[0]].far!=distant or city.loaded[CELLS[1]].far!=distant:
				fail("expected streaming level for both sides of the vector seam")
				return
			var levels:Array=[-INF,-INF,-INF,-INF]
			var has_blue:=false
			var has_brick:=false
			var shell_records:Array=[]
			for cell in CELLS:
				var entry:Dictionary=city.loaded[cell]
				for record in entry.walls:
					if HOUSE.part(record[0][0],record[3])!=0: shell_records.append([record[0],record[1],record[3]])
				for node in entry.node.get_children():
					if distant and node is Label3D and node.text in ["ПОДЪЕЗД  1","ШТОРЫ","ИНГОССТРАХ","ДЕНТА-ЭЛЬ"]:
						fail("far LOD drew a close sign")
						return
					if not node is MeshInstance3D: continue
					var arrays:Array=node.mesh.surface_get_arrays(0)
					var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
					var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
					var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
					if uv.size()!=p.size() or colors.size()!=p.size(): continue
					for i in p.size():
						if uv[i].x!=16.: continue
						var point:=Vector2(p[i].x,p[i].z)
						has_blue=has_blue or colors[i].is_equal_approx(HOUSE.SEA)
						has_brick=has_brick or colors[i].is_equal_approx(HOUSE.BRICK)
						for k in 4:
							# Near the heads, not the low galleries linking the towers.
							if point.distance_squared_to(HOUSE.CORE[k])<12.*12.:
								levels[k]=maxf(levels[k],p[i].y)
			if not has_blue or not has_brick or -INF in levels or shell_records.is_empty():
				fail("four address-specific towers and blue/terracotta materials both near and far")
				return
			for k in 4:
				var expected:float=region.altitude(Vector2(-1486,1398))+5.58+(HOUSE.FLOORS[k]-1)*HOUSE.PITCH+5.85
				if absf(levels[k]-expected)>.025:
					fail("source silhouette changed on tower %d"%k)
					return
			if not heights.is_empty() and (heights!=levels or walls!=shell_records):
				fail("LOD change modified tower heights or 12к1 collision records")
				return
			heights=levels
			walls=shell_records
			await process_frame
	print("EW TITANIC LOD OK: four crowns; blue/terracotta; source collision both at 1 and 2 km")
	city.queue_free()
	await process_frame
	quit()

func fail(message:String)->void:
	printerr("EW TITANIC LOD FAILED: ",message)
	quit(1)
