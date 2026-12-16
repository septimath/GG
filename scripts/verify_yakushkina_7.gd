extends SceneTree
const Site=preload("res://world/yakushkina_7.gd")
const Other=preload("res://world/yakushkina_10.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YAK7 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var matched=[]
	for p in region.cell(Site.CELL)[0]:
		if Site.matches(p):matched.append(p)
	if not expect(matched.size()==1 and not Other.matches(matched[0]),"one exact quadrilateral distinct from №10"):return
	var old_walls:Array=[]
	var near_count:=0
	var a:=Vector2(-539.9,1015.7)
	var n:=Vector2(21.8,12.4).normalized()
	for far in [false,true]:
		var b=Batch.new()
		var e={"walls":[],"fronts":{}}
		city.building(b,e,matched[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][0][0].size()==4 and e.walls[0][3]==4.,"stock footprint and roof height retained"):return
		if not expect(old_walls.is_empty() or old_walls[0][0]==e.walls[0][0],"same solid near/far outline"):return
		old_walls=e.walls
		var mesh:Mesh=b.mesh(city.mat)
		var ar:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
		var uv:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV2]
		var glass:=0
		var transom:=0
		var gray:=0
		for i in points.size():
			var pos:=Vector2(points[i].x,points[i].z)
			var offset:float=(pos-a).dot(n)
			if uv[i].x==6.:
				if not expect(absf(offset)<.111,"glazing only on observed east face"):return
				glass+=1
			if colors[i]==Site.WHITE:transom+=1
			if colors[i]==Site.STEEL:gray+=1
		if not expect(glass>=4 and transom>=40 and gray>=8,"long divided vitrine with gray profile on both observed walls"):return
		if far:
			if not expect(b.count<near_count*.58,"lower density grooves and no small transom pads in far LOD"):return
		else:near_count=b.count
	city.anchor=Walks.point(region,"#yakushkina7")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-552.8,994.05),false)!=null,"clear adjacent road and original solid shop"):return
	print("EW YAK7 OK: independent 4-point shop, observed east glazing and sparse LOD")
	quit()
