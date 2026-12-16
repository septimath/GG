extends SceneTree
## Protocol-to-scene check, separate from the real Worker socket tests.

func _initialize():
	run.call_deferred()

func check(ok:bool, detail:String)->bool:
	if ok: return true
	printerr("EW PUBLIC WORLD FAIL ",detail)
	quit(1)
	return false

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var online=game.online
	var local_weather:int=game.ui.settings.weather
	var local_season:int=game.ui.settings.season
	online.consume({"type":"status","phase":"connected","public":true,"admin":true,"id":"player","code":"otradnoye-2"},10.)
	if not check(online.public_admin and online.code=="otradnoye-2","public admission"): return
	for n in 10:
		online.consume({"type":"peer_join","id":"peer"+str(n),"nick":"Гость"},10.)
	if not check(online.peers.size()==9,"public roster fits ten with self"): return
	online.consume({"type":"roster","players":[{"id":"peer6","admin":true}]},10.)
	var current=online.peers.peer6
	var next=online.peers.peer3
	if not check(not online.public_admin and current.is_admin and not next.is_admin,"authoritative handover removes local role"): return
	var p:Vector3=game.region.point(game.p)
	var pose={"x":p.x+7.,"y":p.y,"z":p.z,"yaw":.3,"pitch":0.,"roll":0.,"speed":0.,"mode":"walk","model":0,"space":0}
	for peer_id in ["peer6","peer3"]:
		online.consume({"type":"snapshot","id":peer_id,"state":pose},10.)
	current.redraw(p,0,true,.02,10.)
	if not check(current.visor.text=="Гость" and is_instance_valid(current.admin_badge) and current.admin_badge.is_visible_in_tree()
		and current.admin_badge.texture!=null and current.admin_badge.get_parent()==current.visor,
		"nearby admin has a vector mark without changing displayed nickname"): return
	current.redraw(p+Vector3.RIGHT*300.,0,true,.02,10.)
	if not check(not current.visor.is_visible_in_tree() and not current.admin_badge.is_visible_in_tree(),
		"admin mark hides with the nameplate range"): return
	current.redraw(p,0,true,.02,10.)
	online.consume({"type":"roster","players":[{"id":"peer6","admin":false},{"id":"peer3","admin":true}]},10.)
	next.redraw(p,0,true,.02,10.)
	if not check(not current.is_admin and current.visor.is_visible_in_tree() and not current.admin_badge.is_visible_in_tree()
		and next.is_admin and next.visor.text=="Гость" and is_instance_valid(next.admin_badge) and next.admin_badge.is_visible_in_tree(),
		"old admin loses only the mark and replacement gains it"): return
	online.roster(p,10.)
	var menu=game.ui.pause_menu
	menu.show_page("players")
	var role_marks:=0
	for row in menu.players_panel.get_children().slice(5):
		for child in row.get_children():
			if child is Control and child.accessibility_name=="Администратор": role_marks+=1
	if not check(role_marks==1,"players list exposes one accessible admin role"): return
	menu.close()
	var settings={"weather":5,"light":1,"hour":22.5,"season":4,"snow":2,"traffic":4,"people":1,"cars":false,"aircraft":false}
	var packet={"type":"world","settings":settings,"revision":7,"serverTime":40000.,"clockAt":10000.}
	online.consume(packet,10.)
	if not check(game.sky.season==4 and game.traffic.auto_count==60 and game.traffic.ped_count==10,"world applies to sky and mobility"): return
	if not check(is_equal_approx(online.synchronized_hour(10.),23.5) and is_equal_approx(online.synchronized_hour(40.),.5),"clock anchor and wrap"): return
	if not check(not online.spawn_allowed("cars") and not online.spawn_allowed("aircraft"),"transport policies"): return
	if not check(game.ui.settings.weather==local_weather and game.ui.settings.season==local_season,"local values are preserved"): return
	packet=packet.duplicate(true)
	packet.revision=6
	packet.settings.season=0
	online.consume(packet,11.)
	if not check(game.sky.season==4,"ignore stale world"): return
	packet.revision=8
	packet.settings.snow=8
	online.consume(packet,12.)
	if not check(game.sky.season==4 and online.world_revision==7,"ignore invalid world atomically"): return
	online.consume({"type":"status","phase":"connected","public":true,"admin":false,"id":"player","code":"otradnoye-2"},13.)
	if not check(online.world_revision==7,"resume preserves world until snapshot"): return
	online.leave()
	if not check(game.sky.season==local_season and online.spawn_allowed("cars") and not online.connected,"leave restores solo world"): return
	print("EW PUBLIC WORLD OK")
	game.queue_free()
	await process_frame
	quit()
