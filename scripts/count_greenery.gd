extends SceneTree
## Build each tile once in its near LOD. Count the visible prefix of each
## MultiMesh on Balance, including the authored rows and school courtyards.
## Run from the project root with --headless --path game --script ../scripts/count_greenery.gd.

var totals:Dictionary={}
var outline:PackedVector2Array
var report:FileAccess

func _initialize():
	run.call_deferred()

func count_group(node:MultiMeshInstance3D,source:String):
	var mm:=node.multimesh
	var poses:Array=node.get_meta(&"source_poses")
	var shown:=mm.visible_instance_count if mm.visible_instance_count>=0 else mm.instance_count
	for i in shown:
		var xf:Transform3D=poses[i]
		var p:=Vector2(xf.origin.x,xf.origin.z)
		if not Geometry2D.is_point_in_polygon(p,outline): continue
		var h:=xf.basis.y.length()
		var category:="tree" if h>=3. else "shrub"
		if source=="hedge": category="hedge"
		var detail:Dictionary=totals.get_or_add(source,{})
		detail[category]=detail.get(category,0)+1
		if report: report.store_line("%s,%s,%.2f,%.2f,%.2f"%[source,category,p.x,p.y,h])

func run():
	Engine.set_meta(&"ew_census",true)
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var city=game.city
	outline=city.lowrise.outline
	var bounds:Rect2=city.lowrise.limits.grow(256.)
	var start=Vector2i((bounds.position/256.).floor())
	var end=Vector2i((bounds.end/256.).ceil())
	var args=OS.get_cmdline_user_args()
	if args.size():
		report=FileAccess.open(args[0],FileAccess.WRITE)
		if not report:
			printerr("Cannot write plant list")
			quit(1)
			return
		report.store_line("source,category,x,z,height")
	var tiles:=0
	for x in range(start.x,end.x):
		for y in range(start.y,end.y):
			var id=Vector2i(x,y)
			city.anchor=Vector2(id)*256.+Vector2.ONE*128.
			city.last=id*4+Vector2i(2,2)
			city.queue=[id]
			city.pump()
			if city.failure:
				quit(1)
				return
			var entry=city.loaded[id]
			var grove_meshes=city.trees+city.far_trees
			for child in entry.node.get_children():
				if not child is MultiMeshInstance3D: continue
				var model=child.multimesh.mesh
				if child.has_meta("plant_group"): count_group(child,child.get_meta("plant_group"))
				elif model in grove_meshes: count_group(child,"city")
				elif model in city.green.crowns or model==city.green.shrub_mesh: count_group(child,"infill")
				elif model==city.district.props.get("greenpark-low-hedge"): count_group(child,"hedge")
			city.reset()
			tiles+=1
			if tiles%12==0: await process_frame
	if report: report.close()
	print("EW GREENERY ",tiles," tiles, balance near: ",JSON.stringify(totals))
	quit(1 if city.failure or totals.is_empty() else 0)
