extends SceneTree
const Site=preload("res://world/dekabristov_vl22.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Support=preload("res://world/walk_surface.gd")

func _initialize():
	verify.call_deferred()

func check(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW DEK VL22 FAIL ",msg)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not check(region.read(),"city data"):return
	var candidate:Array=[]
	for poly in region.cell(Site.CELL)[0]:
		if Site.matches(poly):candidate.append(poly)
	if not check(candidate.size()==1,"single original four-corner outbuilding"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var near:=0
	for far in [false,true]:
		var b:=Batch.new()
		var entry:Dictionary={"walls":[]}
		city.building(b,entry,candidate[0],far)
		if not check(entry.walls.size()==1 and entry.walls[0][1]==Site.KEY and entry.walls[0][3]==Site.RIDGE,"same four-corner collider with roof-height support"):return
		var poly:PackedVector2Array=entry.walls[0][0][0]
		for i in poly.size():
			if not check(poly[i].is_equal_approx(Vector2(Site.RING[i*2],Site.RING[i*2+1])),"mapped corner retained"):return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not check(colors.count(Site.GREEN)>=12 and colors.count(Site.GRAY)>=8 and colors.count(Site.CREST)==8,"dark green siding, gray gate, and two shaped roofs in both LODs"):return
		if far:
			if not check(b.count<near,"hardware simplified at distance"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#dek-vl22")
	city.queue=[Site.CELL]
	city.pump()
	var pos:=Vector2(-804.71,842.38)
	if not check(city.obstacle(pos,false)!=null and city.obstacle(city.anchor,false)==null,"preserves solid walls and clear road viewpoint"):return
	var y:float=region.altitude(Vector2((Site.RING[0]+Site.RING[4])*.5,(Site.RING[1]+Site.RING[5])*.5))+Site.RIDGE
	var sample:=Vector2(-805.6,841.3)
	var surface:float=Support.level(city,sample,y-.44,y+.10)
	if not check(surface>=y-.35 and surface<=y+.03,"raised roof is real player support"):return
	if not check(not city.prop_hit(Vector2(-807.,839.)),"legacy filler no longer obstructs the observed gate"):return
	print("EW DEK VL22 OK: distinct two-part profile with original footprint and lower roof support")
	quit()
