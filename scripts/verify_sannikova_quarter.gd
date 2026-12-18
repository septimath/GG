extends SceneTree
const Walks=preload("res://world/walks.gd")
const Homes=preload("res://world/sannikova_homes.gd")
func _initialize(): run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.enter(Vector2(-1690.,1144.))
	g.city.queue.clear()
	for i in range(-9,-5):
		for j in range(2,6):g.city.queue.append(Vector2i(i,j))
	while g.city.queue.size():g.city.pump(5000000)
	g.school.sync(g)
	var failures:=[]
	var count:=0
	for key in Walks.SPOTS:
		if not key.begins_with("#sann-") or key in ["#sann-shops","#sann-park"]:continue
		var p:=Walks.point(g.region,key)
		if g.city.obstacle(p) or not g.region.contains(p):failures.append([key,p])
		count+=1
	var hall:AABB=g.school.room.hall
	var door:float=-g.school.room.half+1.15
	g.school.inside=true
	g.school.place(g,Vector3(door,0.,-6.23))
	for stop in [Vector3(door,0.,-8.41),Vector3(hall.position.x+1.,0.,-8.41),Vector3(hall.end.x-1.,0.,-8.41)]:
		var v:Vector3=g.school.basis*(stop-g.school.feet)
		g.school.walk(g,Vector2(v.x,v.z).normalized(),v.length()/1.94,false)
		if g.school.feet.distance_to(stop)>.05:failures.append([stop,g.school.feet])
	print("SANNIKOVA ",count," routes, gallery ",hall.size," issues ",failures)
	quit(int(not failures.is_empty()))
