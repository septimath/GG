extends SceneTree
const Site=preload("res://world/khachaturyana_20a.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH20A FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var matches=[]
	for p in region.cell(Site.CELL)[0]:
		if Site.matches(p):matches.append(p)
	if not expect(matches.size()==1,"one exact six-vertex commercial row"):return
	var count:=0
	for far in [false,true]:
		var e={"walls":[],"fronts":{}}
		var b=Batch.new()
		city.building(b,e,matches[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][0][0].size()==6 and e.walls[0][3]==4.,"stock collision outline and height"):return
		var m:Mesh=b.mesh(city.mat)
		var ar:=m.surface_get_arrays(0)
		var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
		var pts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
		var press:=0
		var fascia:=0
		var panes:=0
		var norm:=Vector2(-26.4,-50.6).normalized()
		for i in pts.size():
			if colors[i]==Site.PRESS:press+=1
			if colors[i]==Site.FASCIA:fascia+=1
			if colors[i]==Site.GLASS:
				var offset:=(Vector2(pts[i].x,pts[i].z)-Vector2(-867.5,736.6)).dot(norm)
				if not expect(absf(offset)<.12,"authored display glass only on surveyed face"):return
				panes+=1
		if not expect(press>=8 and fascia>=8 and panes>=20,"separate display bays and press fascia"):return
		if far:
			if not expect(b.count<count,"remote details reduced"):return
		else:count=b.count
	city.anchor=Walks.point(region,"#khach20a")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-890.82,751.20),false)!=null,"adjacent viewpoint clear and footprint solid"):return
	print("EW KHACH20A OK: exact independent row, display bays and stable footprint")
	quit()
