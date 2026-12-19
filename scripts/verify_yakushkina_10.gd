extends SceneTree
const Site=preload("res://world/yakushkina_10.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Batch=preload("res://world/batch.gd")
const Walks=preload("res://world/walks.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW YAK10 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled city"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var exact=[]
	for p in region.cell(Site.CELL)[0]:
		if Site.matches(p):exact.append(p)
	if not expect(exact.size()==1,"one exact near/far shop outline"):return
	var walls:Array=[]
	var near_vertices:=0
	var west:=Vector2(-26.8,-15.5).normalized()
	var west_origin:=Vector2(-477.55,1024.4)
	var base:float=region.altitude(Vector2(-459.275,1034.8))
	for far in [false,true]:
		var b=Batch.new()
		var e={"walls":[]}
		city.building(b,e,exact[0],far)
		if not expect(e.walls.size()==1 and e.walls[0][0][0].size()==4 and e.walls[0][3]==4.,"unchanged original footprint and height"):return
		if not expect(walls.is_empty() or walls==e.walls,"same near/far collision"):return
		walls=e.walls
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var color:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var steps:Dictionary={}
		var toe_gap:=INF
		var red_discs:=0
		var front_banding:=false
		var side_banding:=false
		for k in xyz.size():
			var p:=xyz[k]
			var d:float=(Vector2(p.x,p.z)-west_origin).dot(west)
			if color[k]==Site.RED:
				if not expect(d>0. and d<1.66,"confirmed red shop marks on west frontage only"):return
				red_discs+=1
			if color[k]==Site.GREEN:
				front_banding=front_banding or absf(d)<.23
				side_banding=side_banding or d< -4.
			if color[k]==Site.NOSING:
				if not expect(d>.90 and d<1.78,"steps outside west entrance only"):return
				steps[roundi((p.y-base)*50.)]=true
				toe_gap=minf(toe_gap,p.y-region.altitude(Vector2(p.x,p.z)))
		if not expect(toe_gap>0.06 and toe_gap<.23,"first step meets the real west-side ground at both LODs"):return
		if not expect(red_discs>=50 and steps.size()>=3 and front_banding and side_banding,"consistent green fascia, two marks and three distinct risers at both distances"):return
		if far:
			if not expect(b.count<near_vertices*.68,"facade LOD drops rails and seams"):return
		else:near_vertices=b.count
	city.anchor=Walks.point(region,"#yakushkina10")
	city.queue=[Site.CELL,Vector2i(-2,3)]
	city.pump()
	city.pump()
	var forecourt_centre:=Vector2(-477,1019)
	if not expect(not city.prop_hit(forecourt_centre),"no synthetic trunk on pedestrian apron"):return
	var street_axis:=Vector2(-15.5,26.8).normalized()
	var door_x:=7.9
	var pt:Vector2=west_origin+street_axis*door_x+west*1.71
	var lo:float=region.altitude(pt)
	var first:float=Batch.Support.level(city,pt,lo-.05,lo+.33)
	if not expect(first>lo+.06 and first<lo+.23,"actual mesh supports the player at first riser height"):return
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-459.275,1034.8),false)!=null,"camera outside solid retail outline"):return
	print("EW YAK10 OK: exact footprint, photographed green frontage, separate pharmacy and west steps")
	quit()
