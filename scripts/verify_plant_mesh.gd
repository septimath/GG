extends SceneTree
## Run with --headless --path game --script ../scripts/verify_plant_mesh.gd
const Plants=preload("res://art/plant_mesh.gd")
const Models=preload("res://art/models.gd")
const Sprigs=preload("res://world/crown_detail.gd")
const Lawn=preload("res://world/lawn.gd")
var failed:=false

class SampleCity:
	extends Node3D
	var quality:=3
	var loaded:Dictionary={}

func _initialize():
	run.call_deferred()

func check(ok:bool,why:String):
	if not ok:
		failed=true
		push_error(why)

func inspect(mesh:ArrayMesh,minimum:int,maximum:int,description:String)->int:
	check(mesh.get_surface_count()==1,description+" must use one draw")
	var arrays:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var triangles:=floori(indices.size()/3.)
	check(triangles>=minimum and triangles<=maximum,description+" triangle budget %s"%triangles)
	for p in vertices:
		check(p.is_finite() and p.y<1.18 and p.y>=-.055,description+" height")
	return triangles

func run():
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://art/leaves.gdshader")
	var city:=SampleCity.new()
	root.add_child(city)
	var tile:=Node3D.new()
	city.add_child(tile)
	city.loaded[Vector2i.ZERO]={"node":tile,"far":false,"near":true}
	var shapes:=[]
	var costs:=[]
	var classic:=ShaderMaterial.new()
	classic.shader=preload("res://art/tree_canopy.gdshader")
	for kind in Models.TREE_COUNT:
		var foliage=mat if kind==Plants.SPRUCE else classic
		var tree:ArrayMesh=Models.tree(foliage,kind)
		var far:ArrayMesh=Models.tree(foliage,kind,true)
		check(tree.get_aabb().position.y<=0. and tree.get_aabb().end.y>.9,"tree touches ground")
		check(not far.has_meta(&"sprig_profile"),"no detail in distant blocks")
		if kind==Plants.SPRUCE:
			costs.append([inspect(tree,100,600,"pine"),inspect(far,8,20,"far pine")])
		else:
			costs.append([inspect(tree,730,730,"classic tree"),inspect(far,18,18,"far tree")])
		if kind!=Models.DARK_CROWN: shapes.append(tree)
		else: check(not tree.has_meta(&"sprig_profile"),"classic dark crown")
	shapes.append_array([Models.infill_shrub(mat),Models.hedge(mat),Models.infill_tree(classic,0),
		Models.infill_tree(classic,1),Models.avenue_tree(classic)])
	var nodes:=[]
	for profile in shapes.size():
		var shape:ArrayMesh=shapes[profile]
		if profile in [2,3,4]:
			check(shape.get_meta(&"sprig_profile")==profile,"prototype identity")
		else: check(not shape.has_meta(&"sprig_profile"),"no extra sprays on classic crowns")
		if profile in [3,4]: inspect(shape,22,159,"understory")
		elif profile>=5:
			var expected:=147 if profile==7 else 219
			inspect(shape,expected,expected,"classic infill")
		var poses:=[]
		for i in 12:
			poses.append(Transform3D(Basis.IDENTITY,Vector3(1+i,0,1+profile)))
		poses.append(Transform3D(Basis.IDENTITY,Vector3(90,0,90)))
		nodes.append(Models.instances(tile,shape,poses))
	var detail:=Sprigs.new()
	detail.material=mat
	for frame in 10: detail.follow(city,Vector3.ZERO,true)
	check(detail.shown==36,"ultra limit")
	city.quality=2
	detail.follow(city,Vector3.ZERO,true)
	check(detail.shown==16,"high limit")
	city.quality=1
	detail.follow(city,Vector3.ZERO,true)
	check(detail.shown==0,"skip walking detail on lower presets")
	# Include one of each prototype, then unload without moving.
	for node in nodes: node.multimesh.visible_instance_count=1
	city.quality=3
	for frame in 10: detail.follow(city,Vector3.ZERO,true)
	check(detail.shown==3 and detail.batches.size()==3,"profiles and visible prefixes")
	for profile in detail.batches:
		var mesh:ArrayMesh=detail.batches[profile].multimesh.mesh
		inspect(mesh,300,1450,"close")
		var uv2:PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		check(Vector2(9,Plants.SPRUCE) in uv2 if profile==Plants.SPRUCE else Vector2(4,0) in uv2,"needles and winter wood")
	city.loaded.clear()
	detail.follow(city,Vector3.ZERO,true)
	check(detail.shown==0,"release unloaded crowns")
	var lawn:=Lawn.new()
	for q in range(1,4):
		lawn.set_detail(q)
		inspect(lawn.multimesh.mesh,18,36,"grass")
	lawn.free()
	city.queue_free()
	await process_frame
	if not failed: print("EW PLANT MESH OK near/far triangles ",costs)
	quit(int(failed))
