extends SceneTree
const Model=preload("res://world/khachaturyana_7.gd")

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.enter(Model.CAMERA)
	for frame in 300:
		await process_frame
		if g.ready_ms>=0: break
	if g.ready_ms<0 or g.p.distance_to(Model.CAMERA)>.25 or g.city.obstacle(Model.CAMERA):
		printerr("EW KHACH7 FAILED route or camera");quit(1);return
	if not g.city.obstacle(Vector2(-1630.,1302.)):
		printerr("EW KHACH7 FAILED source footprint");quit(1);return
	var guard:Vector2i=Vector2i((Model.LOCATION/256.).floor())
	var cell=g.city.loaded.get(guard,{})
	if cell.is_empty():
		printerr("EW KHACH7 FAILED missing owner cell");quit(1);return
	var sign_count:=0
	for child in cell.node.get_children():
		if child is Label3D and child.text=="Пятёрочка": sign_count+=1
	if sign_count!=1:
		printerr("EW KHACH7 FAILED name signage ",sign_count);quit(1);return
	print("EW KHACH7 OK source footprint, one storefront sign, approach clear")
	quit()
