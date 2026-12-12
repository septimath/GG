extends SceneTree

const PADS=preload("res://world/flight_pads.gd")
const REGION=preload("res://world/region.gd")
const CITY=preload("res://world/city.gd")

func _initialize() -> void:
	run.call_deferred()

func fail(message: String) -> void:
	printerr("EW FLIGHT PADS FAILED: ",message)
	quit(1)

func ring(row: Array) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for i in int(row[3][0]):
		points.append(Vector2(row[4][2*i],row[4][2*i+1]))
	return points

func contains(triangle: PackedVector2Array, p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p,triangle)

func covered(mesh: Mesh, p: Vector2, y: float) -> bool:
	var arrays:=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var triangle:=PackedVector2Array()
	triangle.resize(3)
	for i in range(0,indices.size(),3):
		var a:=positions[indices[i]]
		var b:=positions[indices[i+1]]
		var c:=positions[indices[i+2]]
		if absf(a.y-y)>.02 or absf(b.y-y)>.02 or absf(c.y-y)>.02: continue
		triangle[0]=Vector2(a.x,a.z)
		triangle[1]=Vector2(b.x,b.z)
		triangle[2]=Vector2(c.x,c.z)
		if contains(triangle,p): return true
	return false

func verify_strip(region, site: Dictionary, city) -> String:
	var center:Vector2=site.center
	var direction:Vector2=site.dir
	var half:float=site.length*.5
	var start:Vector2=site.p
	var side:=Vector2(-direction.y,direction.x)
	var cell:=PADS.cell(center)
	var mask:=PackedVector2Array([
		center-direction*half-side*PADS.HALF_WIDTH,
		center+direction*half-side*PADS.HALF_WIDTH,
		center+direction*half+side*PADS.HALF_WIDTH,
		center-direction*half+side*PADS.HALF_WIDTH])
	var heights:Array[float]=[]
	for tick in 13:
		for lane in [-3.,0.,3.]:
			var p:Vector2=center+direction*lerpf(-half,half,tick/12.)+side*lane
			if p.distance_to(Vector2(-1094.2,706.4))<220. or not region.contains(p):
				return "pavement at FORT or outside SVAO: %s" % site.name
			heights.append(region.altitude(p))
	if heights.max()-heights.min()>1.85:
		return "too steep: %s" % site.name
	if absf(region.altitude(start)+PADS.STRIP_RISE-site.asl)>.002:
		return "spawn not on runway: %s" % site.name
	for a in range(-1,2):
		for b in range(-1,2):
			var raw=region.cell(cell+Vector2i(a,b))
			for row in raw[0]:
				if not Geometry2D.intersect_polygons(ring(row),mask).is_empty():
					return "runway/building or water overlap: %s" % site.name
			for row in raw[1]:
				var p:=Vector2(row[0],row[1])
				var q:=Vector2(row[2],row[3])
				if Geometry2D.is_point_in_polygon(p,mask) or Geometry2D.is_point_in_polygon(q,mask):
					return "runway/road endpoint overlap: %s" % site.name
				for j in mask.size():
					if Geometry2D.segment_intersects_segment(p,q,mask[j-1],mask[j])!=null:
						return "runway/road crossing: %s" % site.name
			for row in raw[2]:
				if row[2]>0. and Geometry2D.is_point_in_polygon(Vector2(row[0],row[1]),mask):
					return "runway/mapped tree overlap: %s" % site.name
	for dist in [0.,620.]:
		city.reset()
		city.anchor=Vector2(cell)*256.+Vector2(128.+dist,128.)
		city.queue.append(cell)
		city.pump()
		if not city.loaded.has(cell): return "strip cell missing: %s" % site.name
		var entry:Dictionary=city.loaded[cell]
		if entry.far!=(dist>0.):
			return "strip LOD: %s" % site.name
		var surface:Mesh
		for node in entry.node.get_children():
			if node is MeshInstance3D:
				surface=node.mesh
				break
		if not surface: return "runway mesh missing: %s" % site.name
		var lights:=false
		var parts:=surface.surface_get_arrays(0)
		var vertices:PackedVector3Array=parts[Mesh.ARRAY_VERTEX]
		var uv2:PackedVector2Array=parts[Mesh.ARRAY_TEX_UV2]
		var pavement:=0
		for idx in vertices.size():
			var p:=Vector2(vertices[idx].x,vertices[idx].z)
			if not PADS.within(PADS.STRIPS[site.id],p,.045): continue
			if uv2[idx].x==22.: pavement+=1
			if uv2[idx].x==5.: lights=true
		if pavement<100 or not lights:
			return "runway graphics or lights missing: %s" % site.name
		if dist==0. and not entry.paving.has([center,Vector2(half,PADS.HALF_WIDTH),-deg_to_rad(PADS.STRIPS[site.id][2])]):
			return "runway grass clearance missing: %s" % site.name
	return ""

func verify_roof(region, site: Dictionary, city) -> String:
	var center:Vector2=site.p
	var cell:=PADS.cell(center)
	var raw=region.cell(cell)
	var row:Array=PADS.ROOFS[site.id-PADS.STRIPS.size()]
	var footprint:=PackedVector2Array()
	for source in raw[0]:
		if source[0]==row[4] and Vector2(source[4][0],source[4][1])==row[3]:
			footprint=ring(source)
			break
	if footprint.is_empty(): return "missing rendered roof source: %s" % site.name
	for i in 20:
		var offset:=Vector2.RIGHT.rotated(i*TAU/20.)*(PADS.ROOF_RADIUS+.35)
		if not region.contains(center+offset) or not Geometry2D.is_point_in_polygon(center+offset,footprint):
			return "roof deck overhang: %s" % site.name
	var asl:float=site.asl
	if absf(PADS.landing_surface(region,center)-asl)>.002: return "landing/deck datum mismatch: %s" % site.name
	for dist in [0.,620.]:
		city.reset()
		city.anchor=Vector2(cell)*256.+Vector2(128.+dist,128.)
		city.queue.append(cell)
		city.pump()
		if not city.loaded.has(cell): return "roof cell missing: %s" % site.name
		var entry:Dictionary=city.loaded[cell]
		var skyline:Mesh
		for node in entry.node.get_children():
			if node is MeshInstance3D and covered(node.mesh,center+Vector2(.7,0),asl) and covered(node.mesh,center,asl-PADS.ROOF_RISE):
				skyline=node.mesh
				break
		if entry.far!=(dist>0.) or skyline==null:
			return "roof deck not supported by visible roof (far=%s): %s" % [entry.far,site.name]
		var arrays:=skyline.surface_get_arrays(0)
		for v in arrays[Mesh.ARRAY_VERTEX]:
			if v.y>asl+.17 and Vector2(v.x,v.z).distance_squared_to(center)<PADS.ROOF_RADIUS*PADS.ROOF_RADIUS:
				return "obstruction above deck: %s" % site.name
	return ""

func run() -> void:
	var region=REGION.new()
	if not region.read():
		fail("regional package")
		return
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://world/otradnoye_boundary.json"))
	var district:=PackedVector2Array()
	for p in data.geometry.coordinates[0]:
		district.append(region.project(p[0],p[1]))
	var city=CITY.new()
	root.add_child(city)
	city.setup(region)
	for kind in [PADS.STRIP,PADS.ROOF]:
		var sites=PADS.all(region,kind)
		if sites.size()!=10:
			fail("expected 10 sites per kind")
			return
		var local:=0
		for site in sites:
			if Geometry2D.is_point_in_polygon(site.p,district)!=site.local:
				fail("wrong district: %s" % site.name)
				return
			local+=int(site.local)
			if PADS.nearest(region,site.p,kind).id!=site.id:
				fail("nearest selection disagrees at a site")
				return
			for offset in [Vector2(312,-76),Vector2(-186,412),Vector2(648,0)]:
				var p:Vector2=site.p+offset
				var chosen:=PADS.nearest(region,p,kind)
				for other in sites:
					if p.distance_squared_to(other.p)+.03<p.distance_squared_to(chosen.p):
						fail("nearby selection did not choose closest same-kind site")
						return
			var error:=verify_strip(region,site,city) if kind==PADS.STRIP else verify_roof(region,site,city)
			if not error.is_empty():
				fail(error)
				return
			await process_frame
		if local!=5:
			fail("expected five sites inside and five outside Otradnoye per kind")
			return
	print("EW FLIGHT PADS OK: 10 strips + 10 roofs, 5+5 per district, nearest and support, close/far LOD, clearance, no FORT use")
	city.queue_free()
	await process_frame
	quit()
