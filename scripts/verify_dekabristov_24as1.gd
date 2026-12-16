extends SceneTree
const Site=preload("res://world/khachaturyana_18s1.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Support=preload("res://world/walk_surface.gd")

func _initialize():
	verify.call_deferred()

func check(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW DEK24AS1 FAIL ",msg)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not check(region.read(),"city data"):return
	var candidate:Array=[]
	for poly in region.cell(Site.DEK_CELL)[0]:
		if Site.matches(poly,Site.DEK_RING):candidate.append(poly)
	if not check(candidate.size()==1,"single original four-corner outbuilding"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var near:=0
	for far in [false,true]:
		var b:=Batch.new()
		var entry:Dictionary={"walls":[]}
		city.building(b,entry,candidate[0],far)
		if not check(entry.walls.size()==1 and entry.walls[0][1]==Site.DEK_KEY and entry.walls[0][3]==Site.DEK_TOP,"same four-corner collider with roof-height support"):return
		var poly:PackedVector2Array=entry.walls[0][0][0]
		for i in poly.size():
			if not check(poly[i].is_equal_approx(Vector2(Site.DEK_RING[i*2],Site.DEK_RING[i*2+1])),"mapped corner retained"):return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not check(colors.count(Site.BLUE)==8 and colors.count(Site.DEK_WALL)>0,"two distinct blue doors and pale return in both LODs"):return
		if far:
			if not check(b.count<near,"vent relief only at street range"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#dek24as1")
	city.queue=[Site.DEK_CELL]
	city.pump()
	var pos:=Vector2(-753.,989.52)
	if not check(city.obstacle(pos,false)!=null and city.obstacle(city.anchor,false)==null,"preserves solid walls and clear road viewpoint"):return
	var y:float=region.altitude(Vector2(Site.DEK_RING[4],Site.DEK_RING[5]))+Site.DEK_TOP
	if not check(absf(Support.level(city,pos,y-.10,y+.10)-y)<.07,"actual roof supports player"):return
	print("EW DEK24AS1 OK: exact four-corner outline, separate blue doors and high louvres, valid roof support")
	quit()
