extends SceneTree
const Beds=preload("res://art/flower_beds.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	var pot=Batch.new()
	Beds.trough(pot)
	var meshes=[Beds.strip(null,false),Beds.strip(null,true),pot.mesh(null)]
	var vertices:=0
	for i in meshes.size():
		var m:ArrayMesh=meshes[i]
		var a:=m.get_aabb()
		var floor_height:=.55 if i==2 else -.002
		if a.position.y<floor_height or a.end.y>1.1 or a.size.x>3.7 or a.size.z>2.3:
			printerr("EW FLOWER BOUNDS ",i," ",a)
			quit(1)
			return
		vertices+=m.surface_get_array_len(0)
	if vertices<2000 or vertices>9500:
		printerr("EW FLOWER BUDGET ",vertices)
		quit(1)
		return
	print("EW FLOWERS OK ",vertices," vertices in 3 modules")
	quit()
