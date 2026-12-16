extends SceneTree
const Metro=preload("res://art/metro.gd")
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")

func _initialize():
	verify.call_deferred()

func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW METRO7 FAIL ",msg)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var cell:=Vector2i(-5,3)
	var source:Array=region.cell(cell)
	var port=Metro.PORTALS[Metro.FORT_EXIT]
	var q:=Vector2(port[0],port[1])
	var dir:=Vector2(sin(port[2]),cos(port[2]))
	var found:int=0
	for fixture in source[4]:
		if fixture[2]=="subway_entrance" and Metro.entrance(fixture)==Metro.FORT_EXIT:
			found+=1
	if not expect(found==1 and Metro.PORTALS.size()==8,"single exact fixture without other exit changes"):return
	var outline:=PackedVector2Array([Vector2(-1028.,825.4),Vector2(-1034.4,822.),Vector2(-1042.1,837.1),Vector2(-1036.1,840.1)])
	if not expect(Metro.shell(outline,4.),"mapped shell still suppressed; no overlapping pavilion"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var camera:Vector2=Walks.point(region,"#metro7-fort")
	city.anchor=camera
	city.queue=[cell]
	city.pump()
	var props:Dictionary=city.district.props
	if not expect(props.has("metro_2"),"special model instantiated by real district fixture"):return
	var mesh:ArrayMesh=props["metro_2"]
	var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	if not expect(colors.count(Metro.MAP_GLASS)>=100 and colors.count(Metro.RED)>=64,"distinct printed blue-green panels and metro badge"):return
	if not expect(mesh.get_aabb().end.y<4.02,"low slab profile"):return
	if not expect(city.obstacle(q-dir*3.,false)!=null and city.obstacle(q+dir*1.5,false)==null,"same solid footprint and accessible open approach"):return
	var covered:bool=false
	var road_covered:bool=false
	var road:=q+Vector2(dir.y,-dir.x)*31.5
	for box in city.loaded[cell].paving:
		var e:Vector2=(camera-box[0]).rotated(box[2]).abs()-box[1]
		covered=covered or maxf(e.x,e.y)<0.
		var v:Vector2=(road-box[0]).rotated(box[2]).abs()-box[1]
		road_covered=road_covered or maxf(v.x,v.y)<0.
	if not expect(covered and not road_covered,"road-facing apron removes grass without painting over lane centre"):return
	print("EW METRO7 OK: single exit, distinctive road elevation, open approach, original collision")
	quit()
