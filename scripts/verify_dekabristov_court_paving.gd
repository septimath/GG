extends SceneTree
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Site=preload("res://world/dekabristov_court_paving.gd")

func _initialize():
	verify.call_deferred()

func check(ok:bool,what:String)->bool:
	if not ok:
		printerr("EW DEK PAVING FAIL ",what)
		quit(1)
	return ok

func covered(p:Vector2,entry:Dictionary)->bool:
	for box in entry.paving:
		var v:Vector2=(p-box[0]).rotated(box[2]).abs()-box[1]
		if maxf(v.x,v.y)<-.01:return true
	return false

func verify():
	var r=Region.new()
	if not check(r.read(),"world data"):return
	var city=City.new()
	root.add_child(city)
	city.setup(r)
	for q in [[Site.C26,Vector2(-783.3,1059.4),Vector2(-768.4,1043.8),Vector2(-776.04,1051.28)],
		[Site.C24,Vector2(-760.4,986.3),Vector2(-748.4,996.4),Vector2(-753.,989.51)],
		[Site.C24,Vector2(-671.7,933.2),Vector2(-671.,924.3),Vector2(-636.9,925.3)],
		[Site.C20,Vector2(-781.55,867.98),Vector2(-776.,838.),Vector2(-777.23,852.85)]]:
		var id:Vector2i=q[0]
		city.anchor=Vector2(id)*256.+Vector2(128,128)
		city.queue=[id]
		city.pump()
		var entry:Dictionary=city.loaded[id]
		var mesh:MeshInstance3D=entry.node.get_node_or_null("SurveyedCourtyardPaving")
		if not check(mesh!=null and mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"one surface receiver, no overlay shadow acne"):return
		if not check(covered(q[1],entry) and not covered(q[2],entry),"suppresses grass on approach, not rear lawn"):return
		if not check(city.obstacle(q[1],false)==null and city.obstacle(q[3],false)!=null,"transparent ground dressing, original solid building"):return
	if not check(city.prop_hit(Site.ISLAND),"isolated tree trunk is solid without blocking parking surface"):return
	print("EW DEK PAVING OK: bounded grass masks, original building collisions and protected planting")
	quit()
