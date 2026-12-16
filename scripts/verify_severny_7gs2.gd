extends SceneTree
const Site=preload("res://world/severny_7gs2.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SEVER7GS2 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var exact:Array=[]
	var near:=0
	for far in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		b.paving=[]
		var entry:={"walls":[]}
		var leftover:=Site.apply(b,entry,polys,region,{},far,null)
		if not expect(leftover.size()==polys.size()-1 and entry.walls.size()==1 and b.paving.size()==2,"precise target and its entrance approach only"):return
		var neighbor:=false
		for p in leftover:
			neighbor=neighbor or (p[0]==15. and p[3][0]==8 and p[4][0]==-838.1 and p[4][1]==441.4)
		if not expect(neighbor,"mapped L-shaped adjoining building remains untouched"):return
		if not expect(exact.is_empty() or exact==entry.walls,"identical root footprint and roof in both LODs"):return
		exact=entry.walls
		var mesh:Mesh=b.mesh(city.mat)
		var rows:=mesh.surface_get_arrays(0)
		var positions:PackedVector3Array=rows[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=rows[Mesh.ARRAY_COLOR]
		var oak:=INF
		var top:=-INF
		var yard:=false
		var door:=false
		for i in positions.size():
			var p:=positions[i]
			if colors[i]==Site.GLASS and p.x>-847. and p.x<-828. and p.z>383.:
				oak=minf(oak,p.y)
				top=maxf(top,p.y)
			yard=yard or (colors[i]==Site.STEEL and p.z>386.)
			door=door or (colors[i]==Site.MAT and p.x>-832. and p.x<-828. and p.z>371. and p.z<375.)
		if not expect(top-oak>8.7 and yard and door,"four-tier yard silhouette plus distinct northeast threshold"):return
		if far:
			if not expect(b.count<near*.61,"far drops casing, grilles and ribs"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#sever7gs2-entry")
	city.queue=[Site.CELL]
	city.pump()
	var wall=city.obstacle(Vector2(-832.3,381.1),false)
	if not expect(city.obstacle(city.anchor,false)==null and wall!=null and is_equal_approx(wall[3],Site.HIGH),"empty camera and corrected solid building height"):return
	print("EW SEVER7GS2 OK: exact footprint, four floors, mapped Medius entry and unmodified 7Gs1")
	quit()
