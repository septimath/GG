extends SceneTree
const Pack=preload("res://art/aircraft_pack.gd")

func _initialize():
	run.call_deferred()

func check(valid:bool,what:String)->bool:
	if valid: return true
	printerr("EW AIRFRAMES FAILED ",what)
	quit(1)
	return false

func run():
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://art/city.gdshader")
	for type in [1,2]:
		var aircraft:=Node3D.new()
		root.add_child(aircraft)
		var model:=Pack.new()
		model.build(aircraft,mat,type)
		if not check(aircraft.get_child_count()==3,"batched meshes"):return
		var bounds:=AABB()
		var triangles:=0
		for m in aircraft.get_children():
			if not check(m.mesh.get_surface_count()==1,"shared single material per animated part"):return
			if m==model.exhaust:
				var positions:PackedVector3Array=m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				if not check(positions.size()==36 and not m.visible,"12 triangles in one exhaust draw, off at idle"):return
				if not check(positions[0].x<-.3 and positions[18].x>.3,"independent nozzle origins"):return
				continue
			bounds=bounds.merge(m.transform*m.get_aabb())
			triangles+=int(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3.0)
		if not check(triangles in range(1800,9500 if type==1 else 6600),"Web geometry budget"):return
		if not check(absf(bounds.position.y-(-1.56 if type==1 else -1.19))<.006,"gear/skid ground datum"):return
		model.animate(.128,10.,.4,.4,-.2)
		if not check(absf(model.control.rotation.x if type==1 else model.rotor.rotation.y)>.001,"animated control surface or rotor"):return
		if type==2 and not check(absf(model.tail_rotor.rotation.x)>.001,"animated tail rotor"):return
		print("EW AIRFRAME ",type," ",triangles," triangles")
	print("EW AIRFRAMES OK")
	quit()
