extends SceneTree
const CITY=preload("res://world/city.gd")
const REG=preload("res://world/region.gd")
func _initialize():
	run.call_deferred()
func run():
	var res=REG.new()
	if not res.read():
		quit(1)
		return
	var c=CITY.new()
	root.add_child(c)
	c.setup(res)
	var r=c.lowrise.limits
	var results:={}
	var n:=0
	var kope:=0
	for x in range(floori(r.position.x/256.),ceili(r.end.x/256.)):
		for y in range(floori(r.position.y/256.),ceili(r.end.y/256.)):
			var id:=Vector2i(x,y)
			var near:={}
			for distance in [false,true]:
				c.reset()
				c.anchor=Vector2(id)*256.+Vector2(128.,128.)+(Vector2(0.,890.) if distance else Vector2.ZERO)
				c.queue=[id]
				c.pump()
				if not c.loaded.has(id):
					quit(1)
					return
				for record in c.loaded[id].walls:
					var r0:PackedVector2Array=record[0][0]
					var center:=Vector2.ZERO
					for point in r0: center+=point
					if r0.is_empty() or not Geometry2D.is_point_in_polygon(center/r0.size(),c.lowrise.outline): continue
					var key: String="%.1f,%.1f"%[r0[0].x,r0[0].y]
					var color:String=(record[2] as Color).to_html(false)
					if not distance: near[key]=color
					else:
						if near.has(key):
							n+=1
							if near[key]!=color: results[key]=[near[key],color,id.x,id.y]
						if id==Vector2i(-6,5) and color=="d7ceb5" and absf(float(record[3])-63.43)<.03:
							kope+=1
			await process_frame
	if not results.is_empty() or n<1000 or kope!=1:
		printerr("EW OTRADNOYE PALETTE FAILED ",n," matching records, ",kope," KOPE, ",JSON.stringify(results))
		quit(1)
		return
	print("EW OTRADNOYE PALETTE OK: ", n, " matched near/far wall colors including 12k2")
	quit()
