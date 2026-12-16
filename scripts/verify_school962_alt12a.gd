extends SceneTree
const Campus=preload("res://world/school962_alt12a.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Batch=preload("res://world/batch.gd")
const Walk=preload("res://world/walk_surface.gd")
func _initialize():
	verify.call_deferred()
func check(ok:bool,label:String)->bool:
	if ok: return true
	printerr("EW ALT12A FAIL: ",label)
	quit(1)
	return false
func verify():
	var region=Region.new()
	if not check(region.read(),"region"): return
	var polys:Array=region.cell(Campus.CELL)[0]
	var owned:=polys.filter(func(p):return Campus.part(p)>=0)
	if not check(owned.size()==5,"one union plus four address-matched parts"): return
	var old:Array=[]
	var counts:=[]
	for far in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var rest=Campus.apply(b,entry,polys,region,{},far,null)
		if not check(rest==polys.filter(func(p):return Campus.part(p)<0),"no other footprint removed"): return
		if not check(entry.walls.size()==5 and entry.walls[4][0][0].size()==16,"all outline/part collision records retained"): return
		if not far: old=entry.walls
		elif not check(entry.walls==old and b.count<counts[0],"equivalent far collisions, cheaper façade"): return
		counts.append(b.count)
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=Campus.VIEW
	city.queue=[Campus.CELL]
	city.pump()
	if not check(not city.obstacle(Campus.VIEW,false) and not city.obstacle(Campus.SIDE_VIEW,false),"clear walks"): return
	var north:Array=owned.filter(func(p):return Campus.part(p)==2)[0]
	var y:float=region.altitude(Vector2(-2072.,1663.))
	var f=Campus.frame(null,north,0,y)
	var prev:=y+.56
	for i in range(1,20):
		var a:Vector3=f.at(3.8+3.15+9.50*i/20.,0.,1.30)
		var p:=Vector2(a.x,a.z)
		var h:=Walk.level(city,p,y-3.,y+1.0)
		if not check(is_finite(h) and absf(h-prev)<.13 and not city.obstacle(p,false),"continuous walkable ramp segment %d at %s / %s" % [i,p,h]): return
		prev=h
	if not check(city.obstacle(Vector2(-2075.,1662.),false)!=null,"campus wall still blocks"): return
	print("EW ALT12A OK: ",counts," near/far vertices, native ramp supports all 19 samples, both walks clear")
	quit()
