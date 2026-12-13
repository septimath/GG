extends SceneTree
const Person=preload("res://art/person.gd")

func check(index:int) -> bool:
	var people=Person.new()
	var body=people.build(Color("365478"),index,false)
	if not body or body.get_surface_count()!=1: return false
	var arrays=body.surface_get_arrays(0)
	var pts=arrays[Mesh.ARRAY_VERTEX]
	if pts.size()<8500 or pts.size()>16500: return false
	var tris=arrays[Mesh.ARRAY_INDEX].size()/3
	if tris<15000 or tris>26000: return false
	var mat=body.surface_get_material(0)
	if mat.get_shader_parameter("atlas").get_size()!=Vector2(1024,1024): return false
	if body!=people.build(Color("365478"),index,false): return false
	var joints={}
	var materials={}
	var floor_y=INF
	for i in pts.size():
		if not pts[i].is_finite() or pts[i].length()>2.05: return false
		floor_y=minf(floor_y,pts[i].y)
		joints[roundi(arrays[Mesh.ARRAY_TEX_UV2][i].y)]=true
		materials[floori(arrays[Mesh.ARRAY_TEX_UV][i].x)]=true
	if absf(floor_y)>.012 or materials.size()<7 or joints.size()!=6: return false
	var a=MeshInstance3D.new()
	var b=MeshInstance3D.new()
	a.mesh=body
	b.mesh=body
	Person.drive(a,1.,.5)
	Person.drive(b,2.,1.)
	var independent=a.material_override!=b.material_override and a.material_override.get_shader_parameter("motion").x==1.
	a.free()
	b.free()
	print("Actor ",index," faces ",tris)
	return independent

func _initialize():
	for i in Person.COUNT:
		if not check(i):
			printerr("FAILED cast ",i)
			quit(1)
			return
	print("EW PEOPLE OK")
	quit()
