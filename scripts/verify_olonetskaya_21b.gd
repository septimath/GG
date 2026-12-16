extends SceneTree
const Site=preload("res://world/olonetskaya_21b.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW OLON21B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var matched=[]
	for poly in region.cell(Site.CELL)[0]:
		if Site.matches(poly):matched.append(poly)
	if not expect(matched.size()==1,"only exact detached pavilion in its block"):return
	var near_count:=0
	var walls:Array=[]
	var base:float=region.altitude(Site.CENTER)
	for far in [false,true]:
		var b=Batch.new()
		var entry={"walls":[]}
		city.building(b,entry,matched[0],far)
		if not expect(entry.walls.size()==1 and entry.walls[0][0][0].size()==4 and entry.walls[0][3]==Site.TOP,"same four corners with pitched roof support"):return
		if not expect(walls.is_empty() or walls==entry.walls,"solid setup identical at near and far"):return
		walls=entry.walls
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var brick:=0
		var glazing:=0
		var ridge:=0
		var canopy:=0
		for i in pts.size():
			var p:=pts[i]
			if colors[i]==Site.BRICK:
				if not expect(p.x>6.3 and p.z<1595.6,"only one brick portal north of the centre on the road side"):return
				brick+=1
			if uv[i].x==6.:
				if not expect(p.x>6.3,"no speculative windows on the unseen sides"):return
				glazing+=1
			if absf(p.y-base-Site.TOP)<.017:ridge+=1
			if p.x>7.1 and p.y>base+2.6:canopy+=1
		if not expect(brick>=36 and glazing>=12 and ridge>=6 and canopy>=6,"timber footprint, visible hipped ridge, divided glass and arched porch"):return
		if far:
			if not expect(b.count<near_count*.69,"far removes fine wood and masonry patterns"):return
		else:near_count=b.count
	city.anchor=Walks.point(region,"#olon21b-front")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Site.CENTER,false)!=null,"pavilion solid, public street passable"):return
	print("EW OLON21B OK: exact pavilion outline, hipped roof, east glass and arched brick entry")
	quit()
