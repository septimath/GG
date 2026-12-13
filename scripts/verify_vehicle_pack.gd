extends SceneTree
# Run from repository root with Godot 4.8:
# godot --headless --path game --script "$PWD/scripts/verify_vehicle_pack.gd"
const Pack=preload("res://art/vehicle_pack.gd")

func check_car(car,lamp,model):
	Pack.mount(car,Color("d55428"),model)
	if not car.mesh or car.get_child_count()!=6 or lamp.get_parent()!=car: return false
	var kit=car.get_meta(&"road_pack")
	if kit.mat.get_shader_parameter("damage")!=Vector4.ZERO: return false
	car.layers=2
	Pack.animate(car,.08,16.,.67,true,false,model==2)
	for part in kit.parts:
		if part.layers!=2: return false
	if kit.spin==0.0 or kit.parts[1].basis==kit.parts[3].basis: return false
	if kit.lights!=Vector4(0.,1.,0.,float(model==2)): return false
	Pack.dent(car,.75,Vector2.UP)
	if kit.mat.get_shader_parameter("damage")!=Vector4(.75,0,0,0): return false
	Pack.dent(car,.42,Vector2.UP)
	Pack.dent(car,.25,Vector2.LEFT)
	if kit.mat.get_shader_parameter("damage")!=Vector4(1,0,.25,0): return false
	var traffic=Pack.traffic(Color("905777"),model)
	if traffic.get_surface_count()!=1 or traffic.get_faces().size()>1500*3: return false
	if traffic.get_meta(&"distant_faces")>200 or kit.parts[1].mesh.get_faces().size()/3>2700: return false
	if car.mesh.get_faces().size()/3>12000 or car.mesh.get_faces().size()/3<8200: return false
	print("EW CAR ",model," far ",traffic.get_meta(&"distant_faces")," body faces ",car.mesh.get_faces().size()/3," + each wheel ",kit.parts[1].mesh.get_faces().size()/3," traffic ",traffic.get_faces().size()/3)
	return true

func _initialize():
	var car=MeshInstance3D.new()
	root.add_child(car)
	var lamp=SpotLight3D.new()
	car.add_child(lamp)
	for k in 4:
		if not check_car(car,lamp,k):
			printerr("Vehicle pack check failed for model ",k)
			quit(1)
			return
	print("EW CAR TEST OK")
	quit()
