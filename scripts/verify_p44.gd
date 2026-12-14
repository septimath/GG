extends SceneTree

const CITY=preload("res://world/city.gd")
const REG=preload("res://world/region.gd")
const P=preload("res://world/sannikova_panels.gd")

func _initialize():
	verify.call_deferred()

func check(value:bool,note:String)->bool:
	if value: return true
	printerr("EW P44 FAIL ",note)
	quit(1)
	return false

func verify():
	var region=REG.new()
	if not check(region.read(),"compiled data"): return
	var city=CITY.new()
	root.add_child(city)
	city.setup(region)
	var matched:={}
	var matched_p3:={}
	for x in range(-10,2):
		for z in range(-1,7):
			var id:=Vector2i(x,z)
			var polys:Array=region.cell(id)[0]
			var available:={}
			var available_p3:={}
			for rec in polys:
				if P.series(rec)==44:
					var head:Array=rec[4].slice(0,4)
					if not check(not matched.has(head),"unique matched signature"): return
					matched[head]=id
					var finish:=P.finish(rec)
					available[finish]=true
				elif P.series(rec)==317:
					var head:Array=rec[4].slice(0,4)
					if not check(not matched_p3.has(head),"unique P-3/17 signature"): return
					matched_p3[head]=id
					available_p3[P.finish(rec)]=true
			if available.is_empty() and available_p3.is_empty(): continue
			for far in [false,true]:
				city.reset()
				city.anchor=Vector2(id)*256.+Vector2(128.,128.)+Vector2(0.,900. if far else 0.)
				city.queue=[id]
				city.pump()
				if not check(city.loaded.has(id) and city.loaded[id].far==far,"cell LOD "+str(id)): return
				var seen:={}
				var seen_p3:={}
				for node in city.loaded[id].node.get_children():
					if not node is MeshInstance3D: continue
					for j in node.mesh.get_surface_count():
						var data:Array=node.mesh.surface_get_arrays(j)
						if data[Mesh.ARRAY_TEX_UV2]==null: continue
						for uv:Vector2 in data[Mesh.ARRAY_TEX_UV2]:
							if uv.x not in [28.,29.]: continue
							var f:=floori(uv.y/8.)*8
							var structure:=seen if uv.x==28. else seen_p3
							structure[f]=int(structure.get(f,0)) | (1<<int(uv.y-f))
				for f in available:
					if not check((int(seen.get(f,0))&6)==6,"missing projected bay and staircase %s, far %s, finish %s"%[id,far,f]): return
				for f in available_p3:
					if not check((int(seen_p3.get(f,0))&4)==4,"missing independent chamfered P-3/17 loggias %s, far %s"%[id,far]): return
				await process_frame
	var expected:int=P.P44.size()+P.P44_DISTRICT.size()
	if not check(matched.size()==expected,"matched %s/%s named shells"%[matched.size(),expected]): return
	if not check(matched_p3.size()==P.P3.size(),"matched all P-3/17 shells"): return
	print("EW P44 OK ",expected," P-44 and ",P.P3.size()," P-3/17 footprint records; near/far materials and structure")
	quit()
