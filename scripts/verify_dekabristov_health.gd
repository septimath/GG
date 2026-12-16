extends SceneTree
const Site=preload("res://world/dekabristov_health.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Surface=preload("res://world/walk_surface.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW DEK12 HEALTH FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var found=[]
	for p in region.cell(Site.CELL)[0]:
		if Site.matches(p):found.append(p)
	if not expect(found.size()==1,"one isolated OSM pavilion, not metro or FORT"):return
	var plate:=Vector2(-1249.92,803.32)
	var inside:=Vector2(-1249.03,797.33)
	var variants=[]
	for far in [false,true]:
		var e={"walls":[],"fronts":{}}
		var b=Batch.new()
		city.building(b,e,found[0],far)
		if not expect(e.walls.size()==3 and e.walls[0][3]==4.,"inset body plus two canopy posts"):return
		if not expect(Geometry2D.is_point_in_polygon(inside,e.walls[0][0][0]) and not Geometry2D.is_point_in_polygon(plate,e.walls[0][0][0]),"exact roof has a walkable open porch instead of blanket wall"):return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not expect(colors.count(Site.GLASS)>=48 and colors.count(Site.CAP)>18,"frosted glass and preserved white silhouette in both detail tiers"):return
		variants.append(b.count)
	if not expect(variants[1]<variants[0] and variants[0]<3600,"modest batched detail with lower remote vertex count"):return
	city.anchor=Walks.point(region,"#dek12-health")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(plate,false)==null and city.obstacle(inside,false)!=null and city.obstacle(city.anchor,false)==null,"loaded approach clear and clinic wall preserved"):return
	var floor:float=region.altitude(plate)
	var deck:=Surface.level(city,plate,floor-.19,floor+.65)
	if not expect(is_finite(deck) and absf(deck-floor)<.64,"porch is physically supported"):return
	print("EW DEK12 HEALTH OK: exact isolated outline, solid clinic and usable canopy deck in two tiers ",variants)
	quit()
