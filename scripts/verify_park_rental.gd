extends SceneTree
const Park=preload("res://world/otradnoye.gd")
const District=preload("res://world/district.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()

func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW PARK RENTAL FAIL ",msg)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not expect(region.read(),"world data"):return
	var d=District.new(region,null)
	var b=Batch.new()
	b.support=Batch.Support.new()
	var parent=Node3D.new()
	root.add_child(parent)
	var entry={"node":parent,"walls":[]}
	var park=Park.new(d,b,{},entry)
	park.festival()
	if not expect(parent.get_child_count()==1 and parent.get_child(0).text=="ПРОКАТ","one photographed sign, no open stage"):return
	var mesh=b.attach(parent,StandardMaterial3D.new())
	b.support.finish(entry,mesh)
	if not expect(entry.has("decks") and b.count>1300 and b.count<11600,"one compact walkable district mesh %s %s"%[b.count,entry.has("decks")]):return
	if not expect(d.paved.size()==1 and d.paved[0][1].x<3.,"one local paved approach, garden outside unaffected"):return
	var p:Vector3=region.point(District.STAGE)
	var previous:=0.
	for j in range(4,-1,-1):
		var z=2.64+(float(j)+.5)*.372
		var q:Vector3=d.at(p,-.515,.38,0.,z)
		var top:float=b.support.at(Vector2(q.x,q.z),p.y-.3,p.y+.65)-p.y
		if not expect(absf(top-.112*(5.-float(j)))<.017 and top-previous<.2,"each of the five treads supports the player"):return
		previous=top
	var q:Vector3=d.at(p,-.515,.38,0.,1.37)
	if not expect(absf(b.support.at(Vector2(q.x,q.z),p.y-.3,p.y+.65)-p.y-.56)<.016,"level entrance landing"):return
	if not expect(Walks.point(region,"#park-rental").distance_to(District.STAGE)<24. and District.STAGE.distance_to(Park.BANDSTAND)>20.,"rental, white bandstand and route are separate"):return
	print("EW PARK RENTAL OK: distinct glazed entrance, ",b.count," vertices, five supported treads and landing")
	quit()
