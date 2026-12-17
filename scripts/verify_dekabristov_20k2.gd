extends SceneTree
const Pest=preload("res://world/pestelya_5s1.gd")
const Portal=preload("res://world/dekabristov_26_pass.gd")
const Drive=preload("res://world/driving.gd")
const Surface=preload("res://world/walk_surface.gd")
const Residential=preload("res://world/dekabristov_20k3.gd")
const Utility=preload("res://world/dekabristov_20k3s1.gd")
const Court=preload("res://world/dekabristov_court.gd")
const Solids=preload("res://world/street_solids.gd")
const Site=preload("res://world/dekabristov_20k2.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Shapes=preload("res://world/building_seams.gd")

func _initialize():
	verify.call_deferred()

func test(ok:bool,description:String)->bool:
	if not ok:
		printerr("EW DEK20K2 FAIL ",description)
		quit(1)
	return ok

func verify():
	var r=Region.new()
	if not test(r.read(),"city compiled"):return
	var cs:Array=r.cell(Site.CELL)[0]
	var a:=Shapes.match_shape(cs,Site.H,Site.S)
	var z:=Shapes.match_shape(cs,Site.H,Site.L)
	if not test(not a.is_empty() and not z.is_empty(),"exact two overlapping source rings in the right cell"):return
	var city=City.new()
	root.add_child(city)
	city.setup(r)
	var n:=0
	for distant in [false,true]:
		var batch:=Batch.new()
		var entry={"walls":[]}
		var rest:=Site.apply(batch,entry,cs,r,{},distant)
		if not test(rest.size()==cs.size()-2 and entry.walls.size()==2,"one visible union and both original collisions"):return
		if not test(entry.walls[0][0][0]==Shapes.ring(a) and entry.walls[1][0][0]==Shapes.ring(z),"no altered wall vertices"):return
		var mesh:ArrayMesh=batch.mesh(city.mat)
		var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var kinds:PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		if not test(colors.count(Site.BASE)>10 and kinds.count(Vector2(27.,11.))==16,"same red plinth and four continuous loggia bands in both LODs"):return
		if distant:
			if not test(batch.count<n and colors.count(Site.GLASS)==0,"far geometry cuts separate entrance detailing"):return
		else:n=batch.count
	var camera:Vector2=Walks.point(r,"#dek20k2-close")
	city.anchor=camera
	city.queue=[Site.CELL]
	city.pump()
	if not test(city.obstacle(Vector2(-698.,852.),false)!=null and city.obstacle(camera,false)==null,"solid original building, open photo viewpoint"):return
	var court_batch:=Batch.new()
	var fence_bins:Dictionary={}
	Court.build(city.district,court_batch,fence_bins)
	if not test(court_batch.count>100 and court_batch.count<12500,"one bounded court geometry batch"):return
	if not test(Solids.hit(fence_bins,Court.pos(0.,-Court.B)) and Solids.hit(fence_bins,Court.pos(Court.A,0.)),"continuous boundary collision"):return
	if not test(not Solids.hit(fence_bins,Court.pos(Court.GATE,Court.B-.4)) and not Solids.hit(fence_bins,Court.CENTER),"gate and court centre remain open"):return
	if not test(Court.clear(Court.CENTER) and not Court.clear(Court.pos(0.,Court.B+1.2)),"vegetation clearance stays inside court"):return
	var found:=false
	for p:Array in cs:
		if not Utility.matches(p):continue
		found=true
		var outline:=Shapes.ring(p)
		for distant in [false,true]:
			var model:=Batch.new()
			var cell={"walls":[]}
			if not test(Utility.build(model,cell,outline,p,r,Utility.KEY,{},distant),"utility profile hooks both LODs"):return
			if not test(cell.walls.size()==1 and cell.walls[0][0][0]==outline,"utility keeps the notched source contour"):return
			var rgb:PackedColorArray=model.mesh(null).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			if not test(rgb.count(Utility.BLUE)>=8 and rgb.count(Utility.BASE)>=20,"visible blue panels and charcoal base"):return
	if not test(found,"exact courtyard utility footprint present"):return
	print("EW DEK20K3S1 OK: blue inset doors, grilles and original six-point collision")
	var source:=Shapes.match_shape(cs,Residential.H,Residential.RING)
	if not test(not source.is_empty(),"20k3 exact unique ring"):return
	var ring:=Shapes.ring(source)
	var near:=0
	for distant in [false,true]:
		var house:=Batch.new()
		var e={"walls":[]}
		if not test(Residential.build(house,e,ring,source,r,Residential.KEY,{},distant),"paired 20k3 LODs"):return
		if not test(e.walls.size()==1 and e.walls[0][0][0]==ring and e.walls[0][3]==63.,"20k3 preserves the 63m source collision"):return
		var styles:PackedVector2Array=house.mesh(null).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		if not test(styles.count(Vector2(28.,17.))==20 and styles.count(Vector2(28.,18.))==40 and styles.count(Vector2(27.,11.))==20,"five street sections and five courtyard loggias"):return
		if distant:
			if not test(house.count<near*.55,"distance removes close horizontal detail"):return
		else:near=house.count
	print("EW DEK20K3 OK: distinct paired elevations, detailed near facade, same collision")
	var doorway:Vector2=Portal.N.lerp(Portal.S,.5)
	var facing:Vector2=(Portal.S-Portal.N).normalized()
	var world={"region":r,"city":city}
	var driver:=Drive.new()
	for t in range(-5,6):
		var q:=doorway+facing*float(t)
		if not test(city.obstacle(q)==null and driver.free_space(world,q,facing,0),"sedan and walker fit along the open axis"):return
	for side in [-1.,1.]:
		if not test(city.obstacle(doorway+Portal.ALONG*side*3.1)!=null,"both passage side walls remain solid"):return
	var floor_y:float=r.altitude(doorway)
	var roof:float=Surface.level(city,doorway,floor_y+40.,floor_y+49.)
	if not test(roof>floor_y+42. and roof<floor_y+47.,"roof remains supported above drive-through"):return
	if not test(Surface.level(city,doorway,floor_y+.42,floor_y+2.6)==-INF,"no low obstruction inside passage"):return
	print("EW DEK26 PASSAGE OK: walk/drive clearance, solid jambs and real roof")
	var v_out:=Vector2(Portal.ALONG.y,-Portal.ALONG.x)
	var v_body:=Portal.VEST_CENTER+v_out*(Portal.VEST_DEPTH*.5)
	var v_deck:=Portal.VEST_CENTER+v_out*(Portal.VEST_DEPTH+.52)
	var v_base:float=r.altitude(v_deck)
	if not test(city.obstacle(v_body,false)!=null and city.obstacle(v_deck,false)==null,
			"vestibule solid shell does not cover its exterior landing"):return
	if not test(Surface.level(city,v_deck,v_base+.08,v_base+.75)>v_base+.08,
			"visible front landing is walkable"):return
	var v_source:=Shapes.match_shape(cs,Portal.H,Portal.RING)
	for distant in [false,true]:
		var vb:=Batch.new()
		var ve:={"walls":[]}
		if not test(Portal.build(vb,ve,Shapes.ring(v_source),v_source,r,Portal.KEY,{},distant)
				and ve.walls.size()==3,"vestibule walls present in both LODs"):return
		var v_colors:PackedColorArray=vb.mesh(null).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not test(v_colors.count(Portal.AQUA)==4 and vb.seats.size()==(0 if distant else 2),
				"restrained turquoise front survives LOD, usable bench only in near mesh"):return
	print("EW DEK26 ENTRY OK: north vestibule with both LODs, usable landing and bench")
	var p5:=[]
	for p:Array in r.cell(Pest.CELL)[0]:
		if Pest.matches(p):p5=p
	if not test(not p5.is_empty(),"exact compact 5s1 utility outline"):return
	var pr:=Shapes.ring(p5)
	for distant in [false,true]:
		var bunch:=Batch.new()
		var pe={"walls":[]}
		if not test(Pest.build(bunch,pe,pr,p5,r,Pest.KEY,{},distant),"both 5s1 LODs"):return
		var vc:PackedColorArray=bunch.mesh(null).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not test(vc.count(Pest.BLUE)==12 and pe.walls[0][0][0]==pr,"three blue doors, original plan"):return
		if not test(pe.walls[0][3]>2.8 and pe.walls[0][3]<3.1,"photo-scaled lower roof"):return
	print("EW PEST5S1 OK: painted doors and original ground outline in both LODs")
	print("EW DEK COURT OK: continuous fence, open gate and bounded grass cut")
	print("EW DEK20K2 OK: one merged visible shell, two original collision rings, four balcony bands")
	quit()
