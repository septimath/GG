extends SceneTree
const Parks=preload("res://world/otradnoye.gd")
const Chess=preload("res://world/park_chess.gd")
const District=preload("res://world/district.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()

func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW PARK CHESS FAIL ",msg)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not expect(region.read(),"world data"):return
	var d=District.new(region,null)
	var b=Batch.new()
	var e={"walls":[]}
	var park=Parks.new(d,b,{},e)
	Chess.populate(park)
	var fixtures:Dictionary={}
	for row in e.walls:
		if not expect(not fixtures.has(row[1]),"unique physical decorations"):return
		fixtures[row[1]]=row[0][0]
	if not expect(fixtures.size()==12 and fixtures.has("otradnoye-chess-table"),"six sculptures, table, seats and three lamps"):return
	if not expect(b.seats.size()==2 and b.count<11500 and b.count>1200,"two usable seats and one modest shared batch"):return
	if not expect(Chess.clear(Chess.CENTER) and not Chess.clear(Chess.CENTER+Vector2(13,0)),"clear the ground disc, not surrounding trees"):return
	var spot:Vector2=Walks.point(region,"#park-chess")
	for p in [spot,Chess.CENTER]:
		for ring in fixtures.values():
			if not expect(not Geometry2D.is_point_in_polygon(p,ring),"photo point and central passage clear"):return
	if not expect(d.paved.size()==7 and d.STAGE.distance_to(Chess.CENTER)>27.,"independent from festival stage"):return
	print("EW PARK CHESS OK: independent clearing, ",b.count," near vertices, two seats, clear passage")
	quit()
