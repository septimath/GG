extends SceneTree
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
	print("EW DEK COURT OK: continuous fence, open gate and bounded grass cut")
	print("EW DEK20K2 OK: one merged visible shell, two original collision rings, four balcony bands")
	quit()
