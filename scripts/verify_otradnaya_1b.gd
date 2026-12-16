extends SceneTree
const Site=preload("res://world/otradnaya_1b.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW OTRADNAYA1B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var matches:=polys.filter(Site.matches)
	if not expect(matches.size()==1,"one original 340.49 m² compiled shell"):return
	var p:Array=matches[0]
	var camera:Vector2=Walks.point(region,"#otradnaya1b")
	var pin:Vector2=region.project(37.603244,55.860080)
	var near_count:=0
	for distant in [false,true]:
		var entry:={"walls":[],"fronts":{},"balconies":[]}
		var b=Batch.new()
		city.building(b,entry,p,distant)
		if not expect(entry.walls.size()==1 and entry.walls[0][1]==Site.KEY and entry.walls[0][3]==4.,"stock collision key and height"):return
		var ring:PackedVector2Array=entry.walls[0][0][0]
		if not expect(ring.size()==4 and Geometry2D.is_point_in_polygon(pin,ring) and not Geometry2D.is_point_in_polygon(camera,ring),"camera outside and official pin inside"):return
		var ar:Array=b.mesh(city.mat).surface_get_arrays(0)
		var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
		var coords:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
		var ochre:=0
		var lower:=0
		var flash:=0
		for j in colors.size():
			var c:=colors[j]
			if c==Site.OCHRE:ochre+=1
			if c==Site.TEAL:flash+=1
			if c==Site.BASE:
				lower+=1
				var q:=Vector2(coords[j].x,coords[j].z)
				if not expect(Geometry2D.get_closest_point_to_segment(q,ring[1],ring[2]).distance_to(q)<.04,"known paint restricted to the surveyed wall"):return
		if not expect(ochre==4 and flash>=24 and lower==4,"upper ochre, narrow teal trim and cream lower at both LODs"):return
		if distant:
			if not expect(b.count<near_count,"no distant small corrugation tessellation"):return
		else: near_count=b.count
	var paint:=Color("535d80")
	city.edits[Site.KEY]=paint
	var changed=Batch.new()
	city.building(changed,{"walls":[],"fronts":{},"balconies":[]},p,true)
	var edited:PackedColorArray=changed.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	if not expect(edited.has(paint) and edited.has(Site.TEAL),"player paint remains usable without losing the flashing"):return
	print("EW OTRADNAYA1B OK: exact blank courtyard wall, preserved shell and collision")
	quit()
