extends SceneTree
const Site=preload("res://world/dekabristov_15b_mal.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW MAL15B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"):return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var near:=0
	var walls:Array=[]
	var ground:float=region.altitude(Vector2(-992.525,560.175))
	var front:=Vector2(-999.4,572.05)
	var n:=Vector2(-19.5,33.8).normalized()
	for far in [false,true]:
		var b=Batch.new()
		var entry={"walls":[]}
		var rest:=Site.apply(b,entry,polys,region,{},far)
		if not expect(rest.size()==polys.size()-1 and entry.walls.size()==1 and entry.walls[0][0][0].size()==4,"one exact outline; keep the adjacent market and Baykonur"):return
		if not expect(walls.is_empty() or walls==entry.walls,"same four-point support in both LODs"):return
		walls=entry.walls
		var mesh:Mesh=b.mesh(city.mat)
		var arrays:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var glass:=0
		var red:=0
		var roof:=0
		for i in points.size():
			var p:=points[i]
			var h:=p.y-ground
			var offset:float=(Vector2(p.x,p.z)-front).dot(n)
			if colors[i]==Site.RED:
				if not expect(h>Site.HIGH and absf(offset)<.50,"red lettering appears only just above the street-facing roof edge"):return
				red+=1
			if uv[i].x==6. and h>Site.PODIUM:
				if not expect(absf(offset)<.085 and h<Site.HIGH,"upper glass mounted only along the documented storefront edge"):return
				glass+=1
			if colors[i]==Site.ROOF:roof+=1
		if not expect(glass>=24 and red>=30 and roof==6,"near and far curtain wall, red roof sign and flat triangulated roof"):return
		if far:
			if not expect(b.count<near*.70,"distance keeps the tint but simplifies geometry"):return
		else:near=b.count
	city.anchor=Walks.point(region,"#mal15b-front")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-992.525,560.175),false)!=null,"street remains open and building solid"):return
	print("EW MAL15B OK: isolated footprint, three-storey frontage, flat roof, paired LODs and solid perimeter")
	quit()
