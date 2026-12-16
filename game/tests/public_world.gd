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
	if not check(not online.public_admin and online.peers.peer6.is_admin and online.peers.peer6.visor.text=="◇  Гость","role handover in world label"): return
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
