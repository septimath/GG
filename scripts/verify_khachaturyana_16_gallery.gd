extends SceneTree
const Gallery=preload("res://world/khachaturyana_16_gallery.gd")
const Shop=preload("res://world/khachaturyana_16_shop.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Surface=preload("res://world/walk_surface.gd")

func _initialize():
	verify.call_deferred()

func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW KHACH16 GALLERY FAIL ",msg)
		quit(1)
	return ok

func verify():
	var r=Region.new()
	if not expect(r.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(r)
	var p=[]
	for q in r.cell(Gallery.CELL)[0]:
		if Gallery.matches(q):p.append(q)
	if not expect(p.size()==1,"one exact 44m residential footprint"):return
	var near_count=0
	for far in [false,true]:
		var b=Batch.new()
		var e={"walls":[],"detail":Batch.new(),"balconies":[]}
		city.building(b,e,p[0],far)
		if not expect(e.walls.size()==2 and e.walls[0][1]==Gallery.KEY and e.walls[0][3]==44. and e.walls[1][3]==Gallery.TOP,"original slab and separate low body"):return
		if not expect(not Geometry2D.is_point_in_polygon(Gallery.at(65.,20.),e.walls[1][0][0]) and Geometry2D.is_point_in_polygon(Gallery.at(65.,5.),e.walls[1][0][0]),"preserve the public walkway, solid lower interior"):return
		var cols:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not expect(cols.count(Gallery.BLUE)>13 and cols.count(Gallery.MAGENTA)>=8 and cols.count(Gallery.DARK)>25,"brown plinth with distinct blue/black/magenta sectors"):return
		if far:
			if not expect(b.count<near_count and b.count<5100,"near/far avoid repeating small fixtures"):return
		else:near_count=b.count
	if not expect(Gallery.replaces_label(Vector2(-1066.6,1057.2),"Сбербанк") and not Gallery.replaces_label(Vector2(-973.1,887.7),"Сбербанк"),"replace stale labels only inside the local frontage"):return
	var cam:Vector2=Walks.point(r,"#khach16-gallery")
	city.anchor=cam
	city.queue=[Gallery.CELL,Shop.CELL]
	city.pump()
	city.pump()
	var inside:Vector2=Gallery.at(67.,4.9)
	var marquee:Vector2=Gallery.at(67.,9.9)
	if not expect(city.obstacle(inside,false)!=null and city.obstacle(cam,false)==null and city.obstacle(marquee,false)==null,"keep support outside full-height obstacle and clear camera"):return
	var ground:float=r.altitude(marquee)
	if not expect(absf(Surface.level(city,marquee,ground+2.,ground+4.45)-ground-Gallery.TOP)<.37,"projecting roof supported by actual mesh"):return
	if not expect(city.obstacle(Vector2(-1031.8,984.7),false)!=null,"north annex still distinct and solid"):return
	print("EW KHACH16 GALLERY OK: separate low frontage, shared route, two detail levels and roof support")
	quit()
