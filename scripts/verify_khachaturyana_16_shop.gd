extends SceneTree
const Site=preload("res://world/khachaturyana_16_shop.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Surface=preload("res://world/walk_surface.gd")

func _initialize():
	verify.call_deferred()

func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH16 SHOP FAIL ",msg)
		quit(1)
	return ok

func verify():
	var r=Region.new()
	if not expect(r.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(r)
	var p=[]
	for q in r.cell(Site.CELL)[0]:
		if Site.matches(q):p.append(q)
	if not expect(p.size()==1,"one six-vertex commercial annex in the correct cell"):return
	var b0:=0
	var height:float=r.altitude(Vector2(-1017.3,984.2))+Site.H
	for far in [false,true]:
		var b=Batch.new()
		var e={"walls":[]}
		city.building(b,e,p[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][1]==Site.KEY and e.walls[0][3]==Site.H,"approved source outline and reduced observed roof profile"):return
		var poly:PackedVector2Array=e.walls[0][0][0]
		if not expect(poly.size()==6,"original block shape"):return
		for k in poly.size():
			if not expect(poly[k].is_equal_approx(Vector2(Site.RING[k*2],Site.RING[k*2+1])),"each wall point retained"):return
		var data: Array=b.mesh(city.mat).surface_get_arrays(0)
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		var pts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var panes:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
		var max_h:=-INF
		for v in pts:max_h=maxf(max_h,v.y)
		if not expect(colors.count(Site.RED)>=24 and colors.count(Site.DARK)>30 and panes.count(Vector2(6.,0.))>=20,"distinct signs, door and display glazing in both LOD"):return
		if not expect(absf(max_h-height)<.06,"shallow roof edge, not a new storey %s %s"%[max_h,height]):return
		if far:
			if not expect(b.count<b0 and b.count>360,"distant shell retains proportions, removes fixtures"):return
		else:b0=b.count
	var camera:Vector2=Walks.point(r,"#khach16-shop")
	var inside:=Vector2(-1031.8,984.7)
	city.anchor=camera
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(camera,false)==null and city.obstacle(inside,false)!=null,"preserves clear approach and solid shop"):return
	var deck:=Surface.level(city,inside,height-.12,height+.13)
	if not expect(absf(deck-height)<.071,"visible reduced roof comes with actual support"):return
	print("EW KHACH16 SHOP OK: exactly matched north annex, front and return, original footprint and lower roof")
	quit()
