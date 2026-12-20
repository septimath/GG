extends Node3D
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const PALETTE=["d4c8b5","b88067","e0d5bd","c1c3bd","b8b2a8","c6cccd","c8b79b","d6b99c"]
const FortNeighbors=preload("res://world/fort_neighbors.gd")
const Alt12=preload("res://world/general_school_alt12.gd")
const School950Otradnaya1A=preload("res://world/school950_1a.gd")
const School956Zapovednaya=preload("res://world/school956_zapovednaya.gd")
const YurlovPavilion=preload("res://world/yurlovskiy_17b.gd")
const Pestelya6G=preload("res://world/pestelya_6g.gd")
const Mal15B=preload("res://world/dekabristov_15b_mal.gd")
const AltufyevskyMall=preload("res://world/altufyevsky_mall.gd")
const Severny9A=preload("res://world/severny_9a.gd")
const Severny7Gs1=preload("res://world/severny_7gs1.gd")
const Severny7Gs2=preload("res://world/severny_7gs2.gd")
const Severny7B=preload("res://world/severny_7b.gd")
const Severny17A=preload("res://world/severny_17a.gd")
const Severny17B=preload("res://world/severny_17b.gd")
const Yurlov13=preload("res://world/yurlovskiy_13.gd")
const Yurlov5=preload("res://world/yurlovskiy_5.gd")
const Otradnaya17=preload("res://world/otradnaya_17.gd")
const PestelyaPavilion=preload("res://world/pestelya_1a.gd")
const MusorgskiyMall=preload("res://world/musorgskiy_1b.gd")
const School950Beryozovaya=preload("res://world/school950_ber15b.gd")
const School950Dekabristov=preload("res://world/school950_dekabristov40.gd")
const School950Otradnaya=preload("res://world/school950_11a.gd")
const SchoolWide=preload("res://world/school_wide.gd")
const SchoolVenda=preload("res://world/school_venda.gd")
const SchoolAlt12A=preload("res://world/school962_alt12a.gd")
const SchoolPenaty=preload("res://world/school_penaty.gd")
const Khachaturyana5=preload("res://world/khachaturyana_5.gd")
const ClinicKhach3=preload("res://world/clinic_khach3.gd")
const NativityVladykino=preload("res://world/church_nativity_vladykino.gd")
const ChurchNikola=preload("res://world/church_nikola.gd")
const ChapelPanteleimon=preload("res://world/chapel_panteleimon.gd")
const MosqueYardyam=preload("res://world/mosque_yardyam.gd")
const SynagogueDarkey=preload("res://world/synagogue_darkey.gd")
const SchoolWest=preload("res://world/school962_west.gd")
const SchoolLower=preload("res://world/school1554_lower.gd")
const SchoolSurveys=preload("res://world/school_address_pass.gd")
const School1554=preload("res://world/school_1554_pass.gd")
const Schools=preload("res://world/schools.gd")
const StreetSolids=preload("res://world/street_solids.gd")
const DividedRoad=preload("res://world/khachaturyana_road.gd")
const District=preload("res://world/district.gd")
const GreenInfill=preload("res://world/otradnoye_greens.gd")
const Korsakova=preload("res://world/korsakova.gd")
const Khachaturyana=preload("res://world/khachaturyana.gd")
const Quarters=preload("res://world/quarters.gd")
const Khachaturyana8Office=preload("res://world/khachaturyana_8_office.gd")
const Kargopolskaya14K2=preload("res://world/kargopolskaya_14k2.gd")
const Kargopolskaya18S1=preload("res://world/kargopolskaya_18s1.gd")
const IceBird=preload("res://world/icebird.gd")
const Kargopolskaya13A=preload("res://world/kargopolskaya_13a.gd")
const Dekabristov22A=preload("res://world/dekabristov_22a.gd")
const ClinicDekabristov24=preload("res://world/clinic_dekabristov_24.gd")
const ClinicBestuzhevykh15=preload("res://world/clinic_bestuzhevykh_15.gd")
const Bestuzhevykh2b=preload("res://world/bestuzhevykh_2b.gd")
const Bestuzhevykh14a=preload("res://world/bestuzhevykh_14a.gd")
const Bestuzhevykh11a=preload("res://world/bestuzhevykh_11a.gd")
const Bestuzhevykh7k1=preload("res://world/bestuzhevykh_7k1.gd")
const Bestuzhevykh3s2=preload("res://world/bestuzhevykh_3s2.gd")
const Kargopolskaya9A=preload("res://world/kargopolskaya_9a.gd")
const Kargopolskaya9=preload("res://world/kargopolskaya_9.gd")
const Kargopolskaya7=preload("res://world/kargopolskaya_7.gd")
const Altufyevskoye14A=preload("res://world/altufyevskoye_14a.gd")
const Spar15=preload("res://world/dekabristov_15_spar.gd")
const Korsakova8Post=preload("res://world/korsakova_8_post.gd")
const OtradnoyeMarket=preload("res://world/otradnoye_market.gd")
const Olonetskaya21B=preload("res://world/olonetskaya_21b.gd")
const Olonetskaya13=preload("res://world/olonetskaya_13.gd")
const Olonetskaya15A=preload("res://world/olonetskaya_15a.gd")
const Yurlov6Ice=preload("res://world/yurlov_6_ice.gd")
const YurlovPark=preload("res://world/yurlov_park_buildings.gd")
const Yakushkina10=preload("res://world/yakushkina_10.gd")
const Khachaturyana22B=preload("res://world/khachaturyana_22b.gd")
const Otradnaya1B=preload("res://world/otradnaya_1b.gd")
const Khachaturyana16Gallery=preload("res://world/khachaturyana_16_gallery.gd")
const Khachaturyana16Shop=preload("res://world/khachaturyana_16_shop.gd")
const Khachaturyana20A=preload("res://world/khachaturyana_20a.gd")
const DekabristovVl22=preload("res://world/dekabristov_vl22.gd")
const Dekabristov20K2=preload("res://world/dekabristov_20k2.gd")
const Dekabristov20k3=preload("res://world/dekabristov_20k3.gd")
const Dekabristov20k3s1=preload("res://world/dekabristov_20k3s1.gd")
const Dekabristov20A=preload("res://world/dekabristov_20a.gd")
const Pestelya5s1=preload("res://world/pestelya_5s1.gd")
const Dekabristov26Pass=preload("res://world/dekabristov_26_pass.gd")
const Dekabristov26B=preload("res://world/dekabristov_26b.gd")
const Khachaturyana18B=preload("res://world/khachaturyana_18b.gd")
const Khachaturyana18S1=preload("res://world/khachaturyana_18s1.gd")
const Khachaturyana20G=preload("res://world/khachaturyana_20g.gd")
const DekabristovHealth=preload("res://world/dekabristov_health.gd")
const Khachaturyana18A=preload("res://world/khachaturyana_18a.gd")
const Yakushkina7=preload("res://world/yakushkina_7.gd")
const Lowrise=preload("res://world/lowrise.gd")
const KargopolskayaShop=preload("res://world/kargopolskaya_shop.gd")
const Karg11=preload("res://world/kargopolskaya_11.gd")
const OtradnoyeSouth=preload("res://world/otradnoye_south.gd")
const OtradnoyeNorth=preload("res://world/otradnoye_north.gd")
const Dormition=preload("res://world/dormition.gd")
const Vdnh=preload("res://world/vdnh_landmarks.gd")
const GreenPark=preload("res://world/greenpark.gd")
const OtradnoyePalette=preload("res://world/otradnoye_far_palette.gd")
const Khachaturyana4=preload("res://world/khachaturyana_4.gd")
const Khachaturyana2=preload("res://world/khachaturyana_2.gd")
const Khachaturyana18=preload("res://world/khachaturyana_18.gd")
const SannikovaHomes=preload("res://world/sannikova_homes.gd")
const SannikovaService=preload("res://world/sannikova_service.gd")
const SannikovaPanels=preload("res://world/sannikova_panels.gd")
const Malevich=preload("res://world/malevich.gd")
const FlightPads=preload("res://world/flight_pads.gd")
const Severny10=preload("res://world/severny_10.gd")
const Seams=preload("res://world/building_seams.gd")
var seams=Seams.new()
var lowrise=Lowrise.new()
var green=GreenInfill.new()
var district
var streets
var facades
var region
var mat=ShaderMaterial.new()
var fixtures=ShaderMaterial.new()

func light_parameter(key:StringName,value):
	mat.set_shader_parameter(key,value)
	fixtures.set_shader_parameter(key,value)
	if key==&"night":
		leaves.set_shader_parameter(key,value)
		broadleaves.set_shader_parameter(key,value)

var biplane_glass:=ShaderMaterial.new()
var letters=preload("res://world/lettering.gd").new()
var broadleaves=ShaderMaterial.new()
var leaves=ShaderMaterial.new()
var trees=[]
var far_trees=[]
var distant_woods=preload("res://world/tree_blocks.gd").new()
var lamp
var balcony
var loaded={}
# Epoch for consumers of committed paving and wall masks (not a per-frame timer).
var mask_revision:=0
# Values are candidate lists, not collision results. Recheck each exact point.
var prop_bins:Dictionary={}
var wall_bins:Dictionary={}
const NEIGHBORS=[Vector2i.ZERO,Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(-1,1),Vector2i(0,1),Vector2i(1,1)]
var queue=[]
var incremental:=false
var spending=preload("res://world/build_slice.gd").new()
var building_id:=Vector2i.MAX
var building_far:=false
var staging:Node3D
var last=Vector2i(999,999)
var anchor=Vector2.ZERO
const FULL_DISTANCE=540.
var quality=1
var radius=490
var edits={}
var names=true
var failure=false
var glass_prepared:=false

func setup(source):
	region=source
	lowrise.setup(region)
	letters.setup()
	seams.setup(region)
	mat.shader=preload("res://art/city.gdshader")
	biplane_glass.shader=preload("res://art/biplane_glass.gdshader")
	var shade=region.texture("shade")
	if shade: mat.set_shader_parameter("shade_map",shade)
	for name_ in ["asphalt","grass","concrete"]:
		var complete=true
		for suffix in ["_diff","_rough","_nor_gl"]:
			if name_=="concrete" and suffix=="_nor_gl": continue
			var tex=region.texture(name_+suffix)
			if tex: mat.set_shader_parameter(name_+suffix,tex)
			else: complete=false
		mat.set_shader_parameter(name_,complete)
	fixtures.shader=Batch.FIXTURE_SHADER
	fixtures.set_shader_parameter(&"grass_diff",mat.get_shader_parameter(&"grass_diff"))
	mat.set_meta(&"fixture_variant",fixtures)
	leaves.shader=preload("res://art/leaves.gdshader")
	leaves.set_shader_parameter("canopy",region.texture("crown"))
	broadleaves.shader=preload("res://art/tree_canopy.gdshader")
	broadleaves.set_shader_parameter("canopy",leaves.get_shader_parameter("canopy"))
	for i in Models.TREE_COUNT:
		var foliage=leaves if i==Models.Plants.SPRUCE else broadleaves
		trees.append(Models.tree(foliage,i))
		far_trees.append(Models.tree(foliage,i,true))
	green.setup(leaves,far_trees,broadleaves)
	district=District.new(region,mat)
	district.spending=spending
	facades=preload("res://world/street_fronts.gd").new(self)
	streets=preload("res://world/streetworks.gd").new(district,letters)
	lamp=Models.lamp(mat)
	balcony=Models.balcony(mat)
	if FileAccess.file_exists("user://colors.json"):
		edits=JSON.parse_string(FileAccess.get_file_as_string("user://colors.json"))

# The first bus shelter used to compile two fallback programs mid-flight.
# Submit the real instanced glass pipeline once during loading, with a fully
# transparent sample. No extra mesh, texture or draw survives that frame.
func prepare_glass(camera:Camera3D):
	if glass_prepared or not OS.has_feature("web"): return
	glass_prepared=true
	var material:=ShaderMaterial.new()
	material.shader=preload("res://art/windscreen.gdshader")
	material.set_shader_parameter(&"shelter",true)
	material.set_shader_parameter(&"shelter_tint",Color.TRANSPARENT)
	var panel:=QuadMesh.new()
	panel.material=material
	panel.size=Vector2(.02,.02)
	var sample=Models.instances(camera,panel,[Transform3D(Basis.IDENTITY,Vector3.FORWARD)])
	sample.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	RenderingServer.frame_post_draw.connect(sample.queue_free,CONNECT_ONE_SHOT)

func _exit_tree():
	cancel_build()

func cancel_build():
	if not staging: return
	spending.cancelled=true
	spending.resume_job.emit(false)
	staging.free()
	staging=null
	spending.cancelled=false
	building_id=Vector2i.MAX
	letters.begin()

func reset():
	cancel_build()
	for entry in loaded.values(): entry.node.queue_free()
	loaded.clear()
	distant_woods.clear()
	clear_bins()
	queue.clear()
	failure=false
	last=Vector2i(999,999)

var last_lead:=Vector2i.ZERO

func update_area(p,lead:=Vector2.ZERO):
	var center=Vector2i((p/64).floor())
	var lead_cell=Vector2i((lead/96.).round())
	if last==center and last_lead==lead_cell: return
	last=center
	last_lead=lead_cell
	anchor=p
	var id=Vector2i((p/256).floor())
	for key in loaded: update_lod(key,p)
	queue.clear()
	var r=ceili(radius/256.)+1
	for i in range(-r,r+1):
		for j in range(-r,r+1):
			var key=id+Vector2i(i,j)
			var distance=(Vector2(key)*256+Vector2(128,128)).distance_to(p)
			if distance<radius+188 and (not loaded.has(key) or loaded[key].far and distance<FULL_DISTANCE
				or not loaded[key].far and distance>FULL_DISTANCE+192.):
				queue.append(key)
	queue.sort_custom(func(a,b):return stream_rank(a,p,lead)<stream_rank(b,p,lead))
	# Keep the completed LOD and all its colliders live until the replacement
	# is ready. A new destination, paint edit or LOD reversal cancels the job.
	if staging:
		if queue.has(building_id) and distant_cell(building_id)==building_far:
			queue.erase(building_id)
			queue.push_front(building_id)
		else: cancel_build()
	var removed:Dictionary={}
	for key in loaded.keys():
		if (Vector2(key)*256+Vector2(128,128)).distance_to(p)>radius+350:
			loaded[key].node.queue_free()
			if loaded[key].has("remote"): removed[distant_woods.key(key)]=true
			loaded.erase(key)
			clear_bins()
	for block in removed: distant_woods.rebuild(self,block)

func stream_rank(id:Vector2i,p:Vector2,lead:Vector2)->float:
	var offset=Vector2(id)*256.+Vector2(128,128)-p
	var distance=offset.length_squared()
	# Prioritise the visible corridor ahead of a fast jet without loading extra
	# cells or letting distant cells jump ahead of the player's immediate ring.
	if lead.length_squared()<1. or distance<226.*226.: return distance
	var t=clampf(offset.dot(lead)/lead.length_squared(),0.,1.)
	return minf(distance,(offset-lead*t).length_squared()+226.*226.+pow(t*125.,2.))

# Stream the distant ring after the immediate walking/driving neighborhood is ready.
func near_ready(p:Vector2)->bool:
	return queue.is_empty() or (loaded.size()>=10 and (Vector2(queue[0])*256.+Vector2(128,128)).distance_squared_to(p)>475.*475.)

func update_lod(id,p):
	var entry=loaded[id]
	var near=(Vector2(id)*256+Vector2(128,128)).distance_to(p)<[0,255,375,475][quality]
	if entry.near==near and entry.get("preset",-1)==quality: return
	if entry.get("preset",-1)!=quality:
		if entry.rails:
			entry.rails.visible=quality!=0
			entry.rails.visibility_range_end=[0,265,385,490][quality]
		for pair in entry.woods:
			pair[0].multimesh.visible_instance_count=pair[2][mini(quality,2)]
		entry.preset=quality
	entry.near=near
	green.quality_changed(entry,quality)
	for pair in entry.woods:
		pair[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pair[0].multimesh.mesh=trees[pair[1]] if near else far_trees[pair[1]]

func apply_quality(p):
	# Keep the decoded district, collision rings and meshes across preset changes.
	for id in loaded: update_lod(id,p)
	distant_woods.preset(quality)

func distant_cell(id:Vector2i)->bool:
	return (Vector2(id)*256+Vector2(128,128)).distance_squared_to(anchor)>FULL_DISTANCE*FULL_DISTANCE

func pump(budget_us:=4200):
	if queue.is_empty(): return
	var stop:=Time.get_ticks_usec()+budget_us
	# A jet can cross a tile in under two seconds. Give the visible corridor
	# a larger share of the frame as the queue grows.
	if incremental and queue.size()>3:
		stop+=mini(queue.size()-3,8)*950
	while queue.size():
		var id:Vector2i=queue.front()
		var distant:=distant_cell(id)
		if staging and (id!=building_id or distant!=building_far): cancel_build()
		spending.deadline=stop if incremental else 0
		if staging:
			spending.resume_job.emit(true)
		else:
			var data=region.cell(id)
			var layer:Dictionary=region.district_data(id)
			if data==null or layer.has("failed"):
				failure=true
				queue.pop_front()
				continue
			building_id=id
			building_far=distant
			build_cell(id,distant,data,layer)
		if staging or Time.get_ticks_usec()>=stop: return

func build_cell(id:Vector2i,distant:bool,data,layer:Dictionary)->void:
	District.SannikovaYard.prepare(id,data,layer)
	var node=Node3D.new()
	staging=node
	var entry={"node":node,"walls":[],"roads":data[1],"solids":{},"wall_bins":{},"stops":[],"signals":[],"directed":{},"rails":null,"balconies":[],"woods":[],"near":true,"far":distant}
	if not distant and data.size()>4:
		for road_dir in layer.get("directed",[]):
			entry.directed[Vector4(road_dir[0],road_dir[1],road_dir[2],road_dir[3])]=int(road_dir[4])
		for fixture in data[4]:
			if fixture[2]=="bus_stop": entry.stops.append(Vector2(fixture[0],fixture[1]))
	var air_strips:=FlightPads.strips_in(id)
	var lamps=[]
	var surface:MeshInstance3D
	var existing=loaded.get(id)
	if existing and air_strips.is_empty():
		surface=MeshInstance3D.new()
		surface.mesh=existing.surface.mesh
		lamps=existing.poles
		node.add_child(surface)
	else:
		var ground=Batch.new()
		var base=Vector2(id)*256
		ground.kind=Vector2.ZERO
		var wholly_flat=region.terrain_flat(base,base+Vector2(256.,256.))
		if wholly_flat:
			var a=region.point(base)
			var b=region.point(base+Vector2(256.,0.))
			var c=region.point(base+Vector2(256.,256.))
			var d=region.point(base+Vector2(0.,256.))
			ground.quad(a,b,c,d,Vector3.UP)
		else:
			# One height lookup per grid point; keep per-face normals and diagonals.
			var grid:=PackedVector3Array()
			grid.resize(17*17)
			for x in 17:
				for z in 17: grid[x*17+z]=region.point(base+Vector2(x,z)*16)
			for x in 16:
				for z in 16:
					var j:=x*17+z
					var a:=grid[j]
					var b:=grid[j+17]
					var c:=grid[j+18]
					var d:=grid[j+1]
					ground.quad(a,b,c,d,(d-a).cross(b-a).normalized())
		var i:=0
		for line in data[1]:
			road(ground,line,lamps)
			i+=1
			if (i&15)==0 and not await spending.checkpoint(): return
		DividedRoad.median(ground,region,id)
		FlightPads.draw_strips(ground,region,id,air_strips,distant)
		surface=ground.attach(node,mat)
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entry.surface=surface
	entry.poles=lamps
	if not distant:
		for pole in lamps: StreetSolids.fixture(entry.solids,"light",pole)
	if not await spending.checkpoint(): return
	letters.begin()
	var buildings=Batch.new()
	entry.fronts=layer.get("fronts",{})
	if not distant:
		entry.kits={}
		entry.detail=Batch.new()
		entry.paving=[]
		FlightPads.clip_grass(air_strips,entry.paving)
		buildings.paving=entry.paving
		buildings.support=Batch.Support.new()
	var polys=data[0]
	if id==School950Otradnaya.CELL:
		polys=School950Otradnaya.apply(buildings,entry,polys,region,edits,distant,letters)
	elif id==School956Zapovednaya.CELL:
		polys=School956Zapovednaya.apply(buildings,entry,polys,region,edits,distant,letters)
	elif id==School950Otradnaya1A.CELL:
		polys=School950Otradnaya1A.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Pestelya6G.CELL:
		polys=Pestelya6G.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Mal15B.CELL:
		polys=Mal15B.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Severny9A.CELL:
		polys=Severny9A.apply(buildings,entry,polys,region,edits,distant)
	if id==Severny7Gs1.CELL:
		polys=Severny7Gs1.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Severny7Gs2.CELL:
		polys=Severny7Gs2.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Severny7B.CELL:
		polys=Severny7B.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Severny17A.CELL:
		polys=Severny17A.apply(buildings,entry,polys,region,edits,distant)
	if id==Severny17B.CELL:
		polys=Severny17B.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Yurlov13.CELL:
		polys=Yurlov13.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Yurlov5.CELL:
		polys=Yurlov5.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==YurlovPavilion.CELL:
		polys=YurlovPavilion.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==Otradnaya17.CELL:
		polys=Otradnaya17.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==PestelyaPavilion.CELL:
		polys=PestelyaPavilion.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==MusorgskiyMall.CELL:
		polys=MusorgskiyMall.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==School950Beryozovaya.CELL:
		polys=School950Beryozovaya.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==School950Dekabristov.CELL:
		polys=School950Dekabristov.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==MosqueYardyam.CELL: MosqueYardyam.apply(buildings,polys,region,distant,letters)
	if id==SynagogueDarkey.CELL: polys=SynagogueDarkey.apply(buildings,entry,polys,region,distant)
	if id==ChapelPanteleimon.CELL:
		polys=ChapelPanteleimon.apply(buildings,entry,polys,region,distant)
	if id==NativityVladykino.CELL: polys=NativityVladykino.apply(buildings,entry,polys,region,distant)
	if id==ChurchNikola.CELL:
		polys=ChurchNikola.apply(buildings,entry,polys,region,distant)
	if id==Khachaturyana5.CELL: polys=Khachaturyana5.apply(buildings,entry,polys,region,distant)
	if id==ClinicKhach3.CELL:
		polys=ClinicKhach3.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==SchoolAlt12A.CELL:
		polys=SchoolAlt12A.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==SchoolPenaty.CELL:
		polys=SchoolPenaty.apply(buildings,entry,polys,region,edits,distant,letters)
	if id==SchoolVenda.CELL:
		polys=SchoolVenda.apply(buildings,entry,polys,region,edits,distant)
	if id==SchoolWide.CELL:
		polys=SchoolWide.apply(buildings,entry,polys,region,edits,distant,letters)
	if SchoolWest.CELLS.has(id):
		polys=SchoolWest.apply(id,buildings,entry,polys,region,edits,distant,letters)
	if SchoolLower.CELLS.has(id):
		polys=SchoolLower.apply(id,buildings,entry,polys,region,edits,distant,letters)
	if SchoolSurveys.PER_CELL.has(id):
		polys=SchoolSurveys.apply(id,buildings,entry,polys,region,edits,distant,letters)
	if School1554.PER_CELL.has(id):
		polys=School1554.apply(id,buildings,entry,polys,region,edits,distant,letters)
	if id.x in [-6,-5,-4] and id.y in [-3,-2]: polys=Korsakova.remove_overlays(polys)
	if id.y==5 and id.x in [-6,-7]: polys=Khachaturyana.replace(buildings,entry,polys,region,edits,mat,distant)
	if GreenPark.is_cell(id): polys=GreenPark.apply(id,buildings,entry,polys,region,edits,distant)
	if id==Malevich.CELL: polys=Malevich.apply(id,buildings,entry,polys,region,edits,distant)
	var vdnh_cell:bool=id in Vdnh.CELLS
	if vdnh_cell: Vdnh.own(id,buildings,entry,region,distant)
	if id==Dekabristov20K2.CELL: polys=Dekabristov20K2.apply(buildings,entry,polys,region,edits,distant)
	if id==Severny10.CELL: polys=Severny10.apply(buildings,entry,polys,region,edits,letters,distant)
	var shape_patches:Dictionary=seams.patches.get(id,{})
	var dormition_cell:bool=id==Dormition.CELL
	for poly in polys:
		if not await spending.checkpoint(): return
		if dormition_cell and Dormition.mapped(poly):
			Dormition.draw(buildings,entry,poly,region,distant)
			continue
		if vdnh_cell and not Vdnh.kind_of(id,poly).is_empty(): continue
		var seam:Dictionary=shape_patches.get(Seams.key(poly),{}) if not shape_patches.is_empty() else {}
		if seam.is_empty() or poly!=seam.source:
			building(buildings,entry,poly,distant)
		else:
			var paint_key:String=seam.keys[1] if edits.has(seam.keys[1]) and not edits.has(seam.keys[0]) else seam.keys[0]
			var tint:=Color(edits.get(paint_key,PALETTE[absi(hash(seam.keys[0]))%PALETTE.size()]))
			# The streaming owner renders the complete shell at both LODs,
			# while gameplay and paint retain the original two records.
			entry.walls.append([[Seams.ring(poly)],Seams.key(poly),tint,poly[0]])
			if not seam.joined.is_empty(): building(buildings,entry,seam.joined,distant,seam,paint_key)
	if not await spending.checkpoint(): return
	FlightPads.draw_roofs(buildings,region,id,distant)
	if id==Khachaturyana20G.CELL: Khachaturyana20G.draw(buildings,entry,region,distant,letters)
	if not distant:
		SannikovaHomes.build(id,buildings,entry,region,letters)
		if not await spending.checkpoint(): return
	var skyline=buildings.attach(node,mat)
	if buildings.support: buildings.support.finish(entry,skyline)
	if distant and skyline: skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not distant:
		if not await spending.checkpoint(): return
		entry.seats=buildings.seats
		entry.seats.append_array(entry.detail.seats)
		var kit=entry.detail.attach(node,mat)
		entry.erase("detail")
		if kit:
			kit.visibility_range_end=196.
			kit.visibility_range_end_margin=28.
			kit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not await spending.checkpoint(): return
		await district.populate(id,entry,data,layer,streets)
		entry.erase("kits")
	if not await spending.checkpoint(): return
	entry.erase("fronts")
	letters.finish(node)
	index_walls(entry)
	if entry.balconies.size():
		var rails=Models.instances(node,balcony,entry.balconies)
		entry.rails=rails
		rails.visibility_range_end_margin=18
		entry.balconies.clear()
	var lamp_group=null if distant else Models.instances(node,lamp,lamps)
	if lamp_group:
		lamp_group.visibility_range_end=320
		lamp_group.visibility_range_end_margin=18
	if not await spending.checkpoint(): return
	var poses=[]
	for species in Models.TREE_COUNT: poses.append([[],[],[]])
	if not distant:
		Schools.scene_trees(id,poses,region,entry.solids)
		district.greens(id,data[2])
	green.populate(id,entry,region,district,data[2],quality)
	var vegetation:Dictionary=layer
	if entry.has("sannikova_hedges"):
		vegetation=layer.duplicate()
		vegetation.hedges=layer.get("hedges",[])+entry.sannikova_hedges
	green.extend_groves(id,entry,region,district,vegetation,quality,air_strips,poses)
	if not await spending.checkpoint(): return
	var tree_index:=0
	for row in data[2]:
		tree_index+=1
		if (tree_index&63)==0 and not await spending.checkpoint(): return
		if row[2]<0 and (district.clearance(Vector2(row[0],row[1])) or OtradnoyeSouth.clearance(Vector2(row[0],row[1])) or Schools.clearance(Vector2(row[0],row[1])) or FlightPads.clear_trees(air_strips,Vector2(row[0],row[1]))): continue
		if not distant and id.x in [-8,-7,-6] and id.y in [3,4,5]:
			var trunk:=Vector2(row[0],row[1])
			if StreetSolids.hit(entry.solids,trunk) or District.SannikovaPlay.clear(trunk):continue
			var on_path:=false
			for mask in entry.paving:
				if trunk.distance_squared_to(mask[0])>mask[1].length_squared()+80.:continue
				var edge:Vector2=(trunk-mask[0]).rotated(mask[2]).abs()-mask[1]
				if edge.x<.46 and edge.y<.46:on_path=true;break
			if on_path:continue
		var h=absf(row[2])
		if h>=3. and not distant:
			StreetSolids.put(entry.solids,Vector2(row[0],row[1]),maxf(.34,h*.023))
		var seed_=absi(hash(Vector2(row[0],row[1])))
		if h<3. or (distant and (h<4.5 or seed_%5>=2)): continue
		var tier=0 if row[2]>=0 or seed_%100<30 else (1 if seed_%100<68 else 2)
		var xf=Transform3D(Basis(Vector3.UP,float(seed_%628)*.01).scaled(Vector3.ONE*h),region.point(Vector2(row[0],row[1])))
		var species=seed_%3
		if species==Models.Plants.SPRUCE and seed_%6==5: species=Models.DARK_CROWN
		poses[species][tier].append(xf)
	if not await spending.checkpoint(): return
	if distant:
		entry.remote=poses
	else:
		for i in Models.TREE_COUNT:
			var combined=[]
			var counts=[]
			for group in poses[i]:
				combined.append_array(group)
				counts.append(combined.size())
			if counts[2]:
				var grove=Models.instances(node,trees[i],combined)
				entry.woods.append([grove,i,counts])
	if names and not distant:
		for row in data[3].slice(0,8):
			var pos=Vector2(row[0],row[1])
			if pos.distance_to(Vector2(-1318,792))<26. or pos.distance_to(Vector2(-986,904))<34.: continue
			if Schools.replaces_label(id,pos,row[2]) or Karg11.replaces_label(pos,row[2]) or Yurlov13.replaces_label(pos,row[2]) or Otradnaya17.replaces_label(pos,row[2]) or YurlovPavilion.replaces_label(pos,row[2]) or Khachaturyana16Gallery.replaces_label(pos,row[2]): continue
			var label=Label3D.new()
			label.text=row[2]
			label.position=region.point(pos,4.3)
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test=true
			label.pixel_size=.021
			label.font_size=32
			label.outline_size=10
			label.visibility_range_end=32
			node.add_child(label)

	# Commit geometry and collision bins together. Reconcile any settings
	# changed during construction before the new instances can be rendered.
	if existing: existing.node.queue_free()
	clear_bins()
	loaded[id]=entry
	if distant or (existing and existing.has("remote")):
		distant_woods.rebuild(self,distant_woods.key(id))
	update_lod(id,Vector2(last)*64+Vector2(32,32))
	add_child(node)
	queue.pop_front()
	staging=null
	building_id=Vector2i.MAX

func road(b,line,lamps):
	var a=Vector2(line[0],line[1])
	var d=Vector2(line[2],line[3])
	var dir=a.direction_to(d)
	var divided=DividedRoad.direction_for(a,d,line[4])!=0
	var w=DividedRoad.WIDTH if divided else line[4]
	var path=w<3
	var span=w*.5+(1.65 if w>=6 else .0)
	var inner=w*.5+.09 if divided else span
	var right=Vector2(-dir.y,dir.x)*span
	var len_=a.distance_to(d)
	var extra=minf(.72,len_*.25)
	a-=dir*extra
	d+=dir*extra
	var steps=ceili((len_+2*extra)/5.)
	var offset=.05+w*.009
	b.kind=Vector2(18 if divided else 1,w)
	var inward=right*(inner/span)
	var p=a
	var left_edge=region.point(p-inward,offset)
	var right_edge=region.point(p+right,offset)
	for i in steps:
		var q=a.lerp(d,float(i+1)/steps)
		var next_left=region.point(q-inward,offset)
		var next_right=region.point(q+right,offset)
		b.quad(left_edge,right_edge,next_right,next_left,Vector3.UP,Vector2(-inner,p.dot(dir)),Vector2(span,q.dot(dir)))
		p=q
		left_edge=next_left
		right_edge=next_right
	if w>=6 and len_>18:
		var yaw=atan2(right.x,right.y)
		lamps.append(Transform3D(Basis(Vector3.UP,yaw),region.point(a.lerp(d,.5)+right*.9)))

func building(b,entry,poly,distant=false,seam:Dictionary={},paint_key:String=""):
	var h=poly[0]
	var pts=PackedVector2Array()
	var xy=poly[4]
	for i in range(0,xy.size(),2): pts.append(Vector2(xy[i],xy[i+1]))
	if District.Metro.shell(pts,h): return
	if distant and Schools.omit_far_outline(pts,poly): return
	var key="%.1f,%.1f"%[xy[0],xy[1]] if seam.is_empty() else seam.keys[0]
	if DekabristovHealth.build(b,entry,pts,poly,region,key,edits,letters,distant):return
	if key==Dekabristov20k3.KEY and Dekabristov20k3.build(b,entry,pts,poly,region,key,edits,distant):return
	if key==Dekabristov20k3s1.KEY and Dekabristov20k3s1.build(b,entry,pts,poly,region,key,edits,distant):return
	if key==DekabristovVl22.KEY and DekabristovVl22.build(b,entry,pts,poly,region,key,edits,distant):return
	if Dekabristov20A.build(b,entry,pts,poly,region,key,edits,distant):return
	if key==Pestelya5s1.KEY and Pestelya5s1.build(b,entry,pts,poly,region,key,edits,distant):return
	if key==Dekabristov26Pass.KEY and Dekabristov26Pass.build(b,entry,pts,poly,region,key,edits,distant):return
	if Dekabristov26B.build(b,entry,pts,poly,region,key,edits,letters,distant):return
	if Khachaturyana18B.build(b,entry,pts,poly,region,key,edits,distant):return
	if key==Khachaturyana18S1.DEK_KEY and Khachaturyana18S1.build_dek(b,entry,pts,poly,region,key,edits,letters,distant):return
	if Khachaturyana18S1.build(b,entry,pts,poly,region,key,edits,distant):return
	if Khachaturyana22B.build(b,entry,pts,poly,region,key,edits,letters,distant):return
	if not distant and Alt12.build(b,entry,pts,poly,key,region,edits): return
	if not distant and FortNeighbors.build(b,entry,pts,poly,key,region,edits,district): return
	if not distant and Karg11.build(b,entry,pts,poly,key,region,edits): return
	if not distant and KargopolskayaShop.build(b,entry,pts,poly,region,key,edits): return
	if ClinicBestuzhevykh15.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Bestuzhevykh2b.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if IceBird.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Bestuzhevykh14a.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Bestuzhevykh11a.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Bestuzhevykh7k1.build(b,entry,pts,poly,region,key,edits,distant): return
	if Bestuzhevykh3s2.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if ClinicDekabristov24.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Dekabristov22A.build(b,entry,pts,poly,region,key,edits,distant): return
	if Kargopolskaya13A.build(b,entry,pts,poly,region,key,edits,distant): return
	if Kargopolskaya18S1.build(b,entry,pts,poly,region,key,edits,distant): return
	if Kargopolskaya14K2.build(b,entry,pts,poly,region,key,edits,distant): return
	if Kargopolskaya9A.build(b,entry,pts,poly,region,key,edits,distant): return
	if Kargopolskaya9.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Kargopolskaya7.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Altufyevskoye14A.build(b,entry,pts,poly,region,key,edits,distant): return
	if OtradnoyeMarket.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if Khachaturyana8Office.build(b,entry,pts,poly,region,key,edits,distant): return
	if key==Olonetskaya21B.KEY and Olonetskaya21B.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if key==Yurlov6Ice.KEY and Yurlov6Ice.build(b,entry,pts,poly,region,key,edits,distant): return
	if key==YurlovPark.HALL_KEY and YurlovPark.draw_hall(b,entry,pts,poly,region,key,edits,letters,distant):return
	if key==Yakushkina10.KEY and Yakushkina10.build(b,entry,pts,poly,region,key,edits,letters,distant): return
	if not distant and OtradnoyeNorth.build(b,entry,pts,poly,region,key,edits): return
	if not distant and OtradnoyeSouth.build(b,entry,pts,poly,key,region,edits): return
	if not distant and Schools.build(b,entry,pts,poly,key,region,edits): return
	var seed_=absi(hash(key))
	var base=region.altitude(pts[0] if seam.is_empty() else seam.datum)
	var khach16_shop:bool=key==Khachaturyana16Shop.KEY and Khachaturyana16Shop.matches(poly)
	if khach16_shop: h=Khachaturyana16Shop.H
	var landmark=District.identity(pts,h)
	var estate=Korsakova.palette(pts,h)
	var series:=SannikovaPanels.series(poly)
	var khach18:=Khachaturyana18.matches(poly)
	var khach2:=Khachaturyana2.matches(poly)
	var khach4:=Khachaturyana4.matches(poly)
	if series!=0: base=region.altitude(SannikovaPanels.datum(poly))
	if estate>=0:
		# Keep the roof and window rows aligned across the clipped tall wings.
		# Separate buildings keep their local datum so a hillside cannot float their entrances.
		base=region.altitude(Korsakova.datum(estate) if h in [88.,92.] else Korsakova.center(pts))
	match landmark:
		"fort":
			base=region.altitude(District.FORT)
			h=16.
		"baikonur": h=16.6
		"stage": h=6.1
		"shops": h=4.8
		"retail": h=11.
		"panel": h=52.5
	var special=landmark in ["fort","baikonur","stage","shops","retail"]
	var top=base+h
	var refined=not distant and landmark=="" and estate<0 and not khach16_shop and lowrise.eligible(pts,h,poly[1],poly[3].size())
	var tint=Color(PALETTE[seed_%PALETTE.size()])
	if poly[2]!="": tint=Color(poly[2]).lerp(Color("ccbeb0"),.44)
	if landmark in ["panel","tower"]: tint=Color("d4d2c8")
	if special: tint=Color("dadbdd")
	if estate>=0: tint=Color("d8dad4")
	var local_profile=SannikovaService.PROFILES.get(key)
	var metadata={}
	if not local_profile and h>0. and poly[1]<=.01 and seam.is_empty() and landmark=="" and estate<0 and series==0 and not khach18 and not khach2 and not khach4 and poly[3].size()==1:
		metadata=facades.lookup(entry,key,xy)
		if metadata:
			if int(metadata.osm)==27505455 and h==8. and entry.has("kits"):
				facades.sannikova(b,entry,pts,key,h,edits)
				return
			tint=facades.shade(metadata,tint)
	if series!=0: tint=SannikovaPanels.WARM if series==30 else SannikovaPanels.MILK
	if khach18: tint=Khachaturyana18.WHITE
	if khach2: tint=Khachaturyana2.WHITE
	if khach4: tint=Khachaturyana4.SAGE
	if local_profile: tint=Color(local_profile[2])
	if not paint_key.is_empty(): key=paint_key
	if distant: tint=OtradnoyePalette.wall(key,tint,edits)
	if khach16_shop: tint=Khachaturyana16Shop.BLUE
	if edits.has(key): tint=Color(edits[key])
	var otradnaya1b:bool=key==Otradnaya1B.KEY and Otradnaya1B.matches(poly)
	var spar15=key==Spar15.KEY and Spar15.matches(poly)
	var alt8=key==AltufyevskyMall.KEY and AltufyevskyMall.matches(poly)
	var post8=key==Korsakova8Post.KEY and Korsakova8Post.matches(poly)
	var olon13:bool=key==Olonetskaya13.KEY and Olonetskaya13.matches(poly)
	var olon15a:=Olonetskaya15A.kind(poly) if key in ["-151.9,1885.8","-136.5,1863.7"] else 0
	var yurlov_service:bool=key==YurlovPark.SERVICE_KEY and YurlovPark.matches(poly,YurlovPark.SERVICE,4.)
	var yakushkina7:bool=key==Yakushkina7.KEY and Yakushkina7.matches(poly)
	var khach20a:bool=key==Khachaturyana20A.KEY and Khachaturyana20A.matches(poly)
	var khach18a:bool=key==Khachaturyana18A.KEY and Khachaturyana18A.matches(poly)
	var rings=[]
	var cursor=0
	for count in poly[3]:
		var ring=pts.slice(cursor,cursor+int(count))
		cursor+=int(count)
		rings.append(ring)
		if khach18a: Khachaturyana18A.paving(b,ring,region,distant)
		if yakushkina7: Yakushkina7.apron(b,ring,region,distant)
		if h==0: continue
		b.tint=tint
		b.kind=Vector2(2,seed_%15)
		var frontage=-1
		if refined:
			var score=-1.
			for edge in ring.size():
				var length=ring[edge-1].distance_squared_to(ring[edge])
				if length>score:
					score=length
					frontage=edge
		for i in ring.size():
			var p=ring[i-1]
			var q=ring[i]
			if landmark=="fort" and absf(p.y-781.1)<.2 and absf(q.y-781.1)<.2: continue
			var bottom=base+poly[1] if poly[1]>0 else minf(base,minf(region.altitude(p),region.altitude(q)))-.45
			var a=Vector3(p.x,bottom,p.y)
			var d=Vector3(q.x,bottom,q.y)
			var up=Vector3.UP*(top-bottom)
			var n=(up.cross(d-a)).normalized()
			var width=p.distance_to(q)
			if local_profile:
				if Geometry2D.is_point_in_polygon((p+q)*.5+Vector2(n.x,n.z)*.15,ring):n=-n
				SannikovaService.draw(b,entry,region,letters,p,q,n,base,top,bottom,tint,local_profile,i,distant)
				continue
			if khach4:
				Khachaturyana4.facade(b,a,d,n,ring,base,h,tint,distant,region)
				continue
			if post8 and i==Korsakova8Post.EDGE:
				Korsakova8Post.facade(b,p,q,bottom,base,h,tint,region,distant,letters,edits.has(key))
				continue
			if alt8 and AltufyevskyMall.face(b,p,q,i,bottom,base,h,distant,letters): continue
			if otradnaya1b and i==Otradnaya1B.EDGE:
				Otradnaya1B.face(b,p,q,base,bottom,h,tint if edits.has(key) else Otradnaya1B.BASE,distant)
				continue
			if spar15 and i==Spar15.EDGE:
				Spar15.facade(b,p,q,bottom,base,h,tint,distant,letters)
				continue
			if olon13 and ring.size()==12 and i==Olonetskaya13.EDGE:
				Olonetskaya13.draw(b,p,q,base,bottom,h,distant,tint if edits.has(key) else Olonetskaya13.WALL)
				continue
			if olon15a!=0 and i==1:
				Olonetskaya15A.draw(b,p,q,base,bottom,h,olon15a,distant,letters)
				continue
			if yurlov_service and i==0:
				YurlovPark.service_front(b,p,q,base,bottom,h,distant)
				continue
			if khach16_shop and i in [3,4]:
				Khachaturyana16Shop.face(b,p,q,base,bottom,i,letters,distant,tint if edits.has(key) else Khachaturyana16Shop.BLUE)
				continue
			if khach20a and i==2:
				Khachaturyana20A.face(b,p,q,base,bottom,h,letters,distant,tint if edits.has(key) else Khachaturyana20A.WHITE)
				continue
			if khach18a and i in [3,4,5]:
				Khachaturyana18A.face(b,p,q,base,bottom,h,i,letters,distant,tint if edits.has(key) else Khachaturyana18A.WALL)
				continue
			if yakushkina7 and i in [1,2]:
				Yakushkina7.face(b,p,q,base,bottom,h,i==1,distant)
				continue
			if khach2:
				Khachaturyana2.facade(b,a,d,n,ring,base,h,tint,distant,region)
				continue
			if khach18:
				Khachaturyana18.facade(b,a,d,n,ring,base,h,tint,distant,region,letters)
				continue
			if series!=0:
				if SannikovaPanels.internal_edge(poly,p,q): continue
				SannikovaPanels.face(b,a,d,n,ring,base,h,tint,series,distant,SannikovaPanels.finish(poly),SannikovaPanels.current_entry(poly,i),region)
				continue
			if estate>=0:
				Korsakova.facade(b,a,d,n,up,base,estate,tint,ring,region,distant)
				continue
			if metadata and facades.frontage(entry,b,metadata,i,a,d,n,ring,base,h,tint,refined,distant): continue
			if refined:
				Lowrise.facade(b,a,d,up,n,p,q,ring,base,h,tint,i==frontage)
				continue
			var blank=not special and (width<2.6 or h>=16 and width<14.8)
			var pattern=0 if landmark=="panel" else seed_%15
			if not distant and h>=11 and h<92 and not special and not blank and width>14 and rings.size()==1:
				var outward=n
				if Geometry2D.is_point_in_polygon((p+q)*.5+Vector2(n.x,n.z)*.2,ring): outward=-n
				var basis=Basis(Vector3.UP,atan2(outward.x,outward.z))
				var bays=roundi(width/3.25)
				var center=(p+q)*.5
				if poly[1]<=.01 and poly[3].size()==1 and h>14. and width>18. and entry.detail.count<20000 and lowrise.limits.has_point(center) and Geometry2D.is_point_in_polygon(center,lowrise.outline):
					Quarters.detail(entry.detail,a,d,outward,base,h,bays,seed_,region)
				for bay in range(bays):
					if (bay+pattern)%5 and not (landmark=="panel" and bay%5==1): continue
					var mid=a.lerp(d,(bay+.5)/bays)+outward*.01
					for floor_id in range(1,mini(26,floori(h/3.05))):
						mid.y=base+floor_id*3.05+.19
						if mid.y>bottom and entry.balconies.size()<240:
							entry.balconies.append(Transform3D(basis,mid))
			b.tint=tint
			b.kind=Vector2(8 if blank else (12 if special else 2),pattern)
			if not blank and not special: b.kind.y=Lowrise.wall_style(pattern,h)
			if special and landmark=="shops": b.kind=Vector2(9,0)
			b.quad(a,d,d+up,a+up,n,Vector2(0,bottom-base),Vector2(maxf(1,roundf(width/3.25))*3.25,h))
			if not distant and h>12 and width>7:
				b.box((a+d)*.5+up,Vector3(width,.38,.32),tint.lightened(.14),atan2(p.y-q.y,q.x-p.x))
	if seam.is_empty(): entry.walls.append([rings,key,tint,h])
	Khachaturyana16Gallery.build(b,entry,poly,region,key,letters,distant)
	b.kind=Vector2(17,3) if refined else Vector2(3 if h==0 else 4,0)
	b.tint=Color("666968") if refined else Color("757777")
	var ids=poly[5]
	for k in range(0,ids.size(),3):
		var tri=[]
		for j in 3:
			var p=pts[int(ids[k+j])]
			tri.append(region.point(p,.06) if h==0 else Vector3(p.x,top,p.y))
		b.tri(tri[0],tri[1],tri[2])
	if h>10 and not special and pts.size()>=4:
		var p=pts[0].lerp(pts[1],.5).lerp(pts[2],.25)
		if Geometry2D.is_point_in_polygon(p,rings[0]) and not FlightPads.blocks_vent(p):
			b.box(Vector3(p.x,top+.78,p.y),Vector3(3,1.6,2.4),Color("9c9d97"))
			b.box(Vector3(p.x,top+1.62,p.y),Vector3(3.3,.13,2.7),Color("555962"))

func index_walls(entry):
	var bins:Dictionary=entry.wall_bins
	for wall in entry.walls:
		var ring:PackedVector2Array=wall[0][0]
		if ring.is_empty(): continue
		var lo:Vector2=ring[0]
		var hi:Vector2=lo
		for point in ring:
			lo=lo.min(point)
			hi=hi.max(point)
		var lower=Vector2i((lo/32.).floor())
		var upper=Vector2i((hi/32.).floor())
		for x in range(lower.x,upper.x+1):
			for z in range(lower.y,upper.y+1):
				var key=Vector2i(x,z)
				if not bins.has(key): bins[key]=[]
				bins[key].append(wall)

func clear_bins():
	mask_revision+=1
	prop_bins.clear()
	wall_bins.clear()

# Most probes fall into the same few bins (tyre sweep, bumper, NPCs).
# A 12 m prop bin can straddle a 256 m cell edge, so include BOTH keys.
func candidates(p:Vector2,props:bool)->Array:
	var cell:=Vector2i((p/256.).floor())
	var bin:=Vector2i((p/(StreetSolids.SIZE if props else 32.)).floor())
	var key:=Vector4i(cell.x,cell.y,bin.x,bin.y)
	var cache:=prop_bins if props else wall_bins
	var matches=cache.get(key)
	if matches!=null: return matches
	matches=[]
	for off in NEIGHBORS:
		var entry=loaded.get(cell+off)
		if entry==null: continue
		var bins:Dictionary=entry.solids if props else entry.wall_bins
		if bins.has(bin): matches.append_array(bins[bin])
	cache[key]=matches
	return matches

func prop_hit(p:Vector2)->bool:
	for a in candidates(p,true):
		if p.distance_squared_to(a[0])<a[1]: return true
	return false

func obstacle(p:Vector2,water=true):
	if water and prop_hit(p): return StreetSolids.HIT
	if water and District.Otrada.in_water(p) and not District.Otrada.on_bridge(p):
		return [[],"lihoborka",Color("326b79"),0.]
	for wall in candidates(p,false):
		if not water and wall[3]==0: continue
		if not Geometry2D.is_point_in_polygon(p,wall[0][0]): continue
		var hole=false
		for i in range(1,wall[0].size()):
			if Geometry2D.is_point_in_polygon(p,wall[0][i]): hole=true
		if not hole: return wall
	return null

func paint(key,hex):
	if hex=="": edits.erase(key)
	else: edits[key]=hex
	var file=FileAccess.open("user://colors.json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(edits))
	reset()
