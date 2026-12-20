extends SceneTree

const Batch = preload("res://world/batch.gd")
const District = preload("res://world/district.gd")
const Footways = preload("res://world/footways.gd")
const Lettering = preload("res://world/lettering.gd")
const Region = preload("res://world/region.gd")
const Road = preload("res://art/road_furniture.gd")
const Street = preload("res://art/street.gd")
const Shelter = preload("res://art/shelter.gd")
const Streetworks = preload("res://world/streetworks.gd")

class Flat:
	func point(p:Vector2, rise:float)->Vector3:
		return Vector3(p.x,rise,p.y)

func fail(reason:String)->void:
	printerr("STREET ASSETS FAILED ",reason)
	quit(1)

func _initialize()->void:
	verify.call_deferred()

func walk_rise(region,entry:Dictionary,p:Vector2)->float:
	var ground:float=region.altitude(p)
	var height:=ground
	for deck in entry.get("decks",[]):
		height=maxf(height,deck.at(p,ground,ground+.4))
	return height-ground

func verify_severny_verge(region,mat:Material)->bool:
	# The former parking row straddled a 1.9 m path and the verge at №7.
	# Build the actual district batch so the walking probe uses its own BVH.
	var id:=Vector2i(-4,1)
	var data:Array=region.cell(id)
	var district:=District.new(region,mat)
	var streets:=Streetworks.new(district,Lettering.new())
	var entry:={"node":Node3D.new(),"roads":data[1],"solids":{},"signals":[],"kits":{}}
	await district.populate(id,entry,data,region.district_data(id),streets)
	var start:=Vector2(-946.,321.)
	var angle:=start.angle_to_point(Vector2(-921.,308.5))
	var marks:=0
	for child in entry.node.get_children():
		if not child is MeshInstance3D: continue
		var rows:Array=child.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=rows[Mesh.ARRAY_VERTEX]
		var kinds:PackedVector2Array=rows[Mesh.ARRAY_TEX_UV2]
		for i in vertices.size():
			if kinds[i].x!=4.: continue
			var q:=(Vector2(vertices[i].x,vertices[i].z)-start).rotated(-angle)
			if q.x>=-.1 and q.x<=28.6 and q.y>=-4. and q.y<=.1: marks+=1
	var stripe:=walk_rise(region,entry,Vector2(-934.65,315.325))
	var walk:=walk_rise(region,entry,Vector2(-931.575,316.508))
	var blocked:=Streetworks.Solids.hit(entry.solids,Vector2(-947.496,316.952))
	entry.node.free()
	print("EW SEVERNY VERGE paint_vertices=",marks," stripe_rise=",stripe," footway_rise=",walk," post_hit=",blocked)
	if marks or stripe>.005 or walk<.1 or walk>.3 or blocked: return false
	# Exercise the other authored row without unrelated OSM fixtures.
	var control:=Batch.new()
	var groups:={}
	streets.build(Vector2i(-6,3),control,groups,{"roads":[],"solids":{}},{})
	return control.count>0 and groups.get("parking",[]).size()==1

func verify()->void:
	var mat := StandardMaterial3D.new()
	for key in ["bus_stop","bench","light","bin","signal_arm_zebra1","zebra","shelter_glass"]:
		var mesh:Mesh
		if key=="shelter_glass": mesh=Shelter.glazing()
		elif key in ["signal_arm_zebra1","zebra"]: mesh=Road.build(key,mat)
		else: mesh=Street.prop(key,mat)
		if mesh==null or mesh.get_surface_count()!=1:
			fail("single surface "+key)
			return
		if key in ["bench","bus_stop"]:
			var seats:PackedVector4Array=mesh.get_meta(&"cushions")
			if seats.size()!=3:
				fail("seat count "+key)
				return
			if absf(seats[1].y-(.504 if key=="bench" else .5405))>.001:
				fail("seat height "+key)
				return
		var fixture_vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in fixture_vertices:
			if not p.is_finite():
				fail("non-finite vertex "+key)
				return

	var b = Batch.new()
	b.support=Batch.Support.new()
	var roads := [[0.,0.,32.,0.,8.]]
	var runs := [[0,1,0.,23.],[0,-1,0.,12.]]
	Footways.build(b,Flat.new(),roads,runs,[])
	if b.count==0 or b.support.faces.is_empty():
		fail("no walk surfaces")
		return
	var surface:Mesh=b.mesh(mat)
	var rows:=surface.surface_get_arrays(0)
	var vertices:PackedVector3Array=rows[Mesh.ARRAY_VERTEX]
	var kinds:PackedVector2Array=rows[Mesh.ARRAY_TEX_UV2]
	var found:={}
	for i in vertices.size():
		var p:=vertices[i]
		if absf(p.z)<4. or absf(p.z)>5.65:
			fail("footway extent")
			return
		if p.y>.25 or p.x>23.01:
			fail("run boundaries")
			return
		found[roundi(kinds[i].x)]=true
	for k in [37,38,39]:
		if not found.has(k):
			fail("missing surface type "+str(k))
			return
	var excluded = Batch.new()
	Footways.build(excluded,Flat.new(),roads,runs,[["test",Vector2(10.,0.),0.,46.]])
	if excluded.count!=0:
		fail("runway exclusion")
		return

	var region=Region.new()
	if not region.read():
		fail("compiled data")
		return
	if not await verify_severny_verge(region,mat):
		fail("Severny 7 verge, raised footway or independent parking row")
		return
	var total:=0
	var cells:=0
	var metres:=0.
	var peak:=0
	for key:String in region.layers:
		var parts:=key.split(",")
		var id:=Vector2i(parts[0].to_int(),parts[1].to_int())
		var layer:Dictionary=region.district_data(id)
		if not layer.has("footways"): continue
		var records:Array=region.cell(id)[1]
		var local=Batch.new()
		var runways:=Footways.Pads.strips_in(id)
		for row in layer.footways:
			if int(row[0])>=records.size():
				fail("missing road "+key)
				return
			var old:int=local.count
			Footways.build(local,region,records,[row],runways)
			if local.count>old:
				total+=1
				metres+=row[3]-row[2]
		if local.count>0: cells+=1
		peak=maxi(peak,local.count)
	if total==0:
		fail("no compiled footways")
		return
	print("STREET ASSETS OK cells=",cells," runs=",total," metres=",roundi(metres)," peak_vertices=",peak)
	quit(0)
