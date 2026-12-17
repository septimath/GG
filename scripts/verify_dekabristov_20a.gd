extends SceneTree
const Site=preload("res://world/dekabristov_20a.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Support=preload("res://world/walk_surface.gd")

func _initialize():
	verify.call_deferred()

func check(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW DEK20A FAIL ",msg)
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
		if not check(entry.walls.size()==1 and entry.walls[0][1]==Site.KEY and entry.walls[0][3]==Site.TOP,"same four-corner collider with roof-height support"):return
		var poly:PackedVector2Array=entry.walls[0][0][0]
		for i in poly.size():
			if not check(poly[i].is_equal_approx(Vector2(Site.RING[i*2],Site.RING[i*2+1])),"mapped corner retained"):return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not check(colors.count(Site.TILE)>0 and colors.count(Site.GATE)==4 and colors.count(Site.FOOT)>=12,"continuous off-white tile field, base and one gray gate in both LODs"):return
		if far:
			if not check(b.count<near,"hardware simplified at distance"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#dek20a")
	city.queue=[Site.CELL]
	city.pump()
	var pos:=Vector2(-777.23,852.85)
	if not check(city.obstacle(pos,false)!=null and city.obstacle(city.anchor,false)==null,"preserves solid walls and clear road viewpoint"):return
	var y:float=region.altitude(Vector2((Site.RING[2]+Site.RING[4])*.5,(Site.RING[3]+Site.RING[5])*.5))+Site.TOP
	if not check(absf(Support.level(city,pos,y-.10,y+.10)-y)<.07,"actual roof supports player"):return
	print("EW DEK20A OK: observed south wall and closed gate, original outline and roof")
	quit()
