extends SceneTree
## Compare the actual arrays for whole and sliced builds, including cancellation.
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const FORT=Vector2i(-5,2)
var failures:=0

func _initialize():
	run.call_deferred()

func check(ok,why):
	if ok: return
	failures+=1
	push_error(why)

func signature(e):
	var meshes:=[]
	for child in e.node.get_children():
		if child is MeshInstance3D:
			meshes.append(hash(child.mesh.surface_get_arrays(0)))
		elif child is MultiMeshInstance3D:
			var mm=child.multimesh
			meshes.append([mm.instance_count,mm.visible_instance_count,hash(mm.buffer),hash(mm.mesh.surface_get_arrays(0))])
		elif child is Label3D: meshes.append([child.text,child.position])
	return [meshes,hash(e.walls),hash(e.solids),hash(e.stops),hash(e.signals),hash(e.paving)]

func check_blocks(city):
	# Compare each submitted transform, including negative block coordinates.
	Engine.set_meta(&"ew_census",true)
	city.incremental=false
	city.anchor=Vector2.ZERO
	var first=Vector2i(-6,2)
	city.queue=[first,first+Vector2i.RIGHT,first+Vector2i.DOWN,first+Vector2i.ONE]
	while city.queue.size(): city.pump()
	check(city.distant_woods.blocks.size()==1,"wrong number of distant blocks")
	var rows=city.distant_woods.blocks[first]
	for preset in 4:
		city.quality=preset
		city.apply_quality(city.anchor)
		for species in 3:
			var wanted:=[]
			for cell in city.loaded.values():
				for i in mini(3,preset+1): wanted.append_array(cell.remote[species][i])
			if not rows[species]:
				check(wanted.is_empty(),"no trees")
				continue
			var node=rows[species][0]
			var given=node.get_meta(&"source_poses").slice(0,node.multimesh.visible_instance_count)
			var hashes=given.map(hash)
			var compare=wanted.map(hash)
			hashes.sort()
			compare.sort()
			check(hashes==compare,"density, transforms or species changed")
			check(node.multimesh.mesh==city.far_trees[species],"wrong far tree model")
	city.update_area(Vector2(4800,4800))
	check(city.distant_woods.blocks.is_empty(),"orphaned trees after leaving the district")
	Engine.remove_meta(&"ew_census")
	city.reset()

func run():
	var r=Region.new()
	if not r.read():
		quit(1)
		return
	var city=City.new()
	root.add_child(city)
	city.setup(r)
	var expected=[]
	for id in [FORT,Vector2i(-5,3),Vector2i(-6,4)]:
		city.anchor=Vector2(id)*256.+Vector2(128,128)
		city.last=Vector2i((city.anchor/64.).floor())
		city.queue=[id]
		city.pump()
		expected.append(signature(city.loaded[id]))
	city.reset()
	city.incremental=true
	var slices:=0
	for id in [FORT,Vector2i(-5,3),Vector2i(-6,4)]:
		var center=Vector2(id)*256.+Vector2(128,128)
		city.anchor=center+Vector2(750,0)
		city.queue=[id]
		city.pump(1000000)
		var prior=city.loaded[id]
		var mesh=prior.surface.mesh
		check(prior.far,"failed to build distant LOD")
		city.anchor=center
		city.last=Vector2i((center/64.).floor())
		city.queue=[id]
		city.pump(1)
		check(city.staging and not city.staging.is_inside_tree(),"half a cell appeared")
		var count:=0
		while city.queue.size() and count<2000:
			check(city.loaded[id].node==prior.node and not prior.node.is_queued_for_deletion(),"early removal")
			city.pump(280)
			count+=1
		slices+=count
		check(count>1 and count<2000 and not city.staging,"unbounded queue")
		check(not city.loaded[id].far and city.loaded[id].surface.mesh==mesh,"ground mesh not reused")
		check(signature(city.loaded[id])==expected.pop_front(),"different geometry or collisions %s"%id)
		check(prior.node.is_queued_for_deletion(),"old LOD retained")
	city.reset()
	city.anchor=Vector2(-1152.,640.)
	city.queue=[FORT]
	for k in 7: city.pump(40)
	city.update_area(Vector2(3800.,-2800.))
	check(not city.staging and city.loaded.is_empty(),"stale build survived jump")
	city.pump(1)
	city.reset()
	check(not city.staging and city.queue.is_empty(),"reset left work pending")
	check_blocks(city)
	print("EW STREAM slices=",slices," failed=",failures)
	city.queue_free()
	await process_frame
	quit(int(failures>0))
