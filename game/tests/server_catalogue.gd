extends SceneTree

const Menu=preload("res://ui/session_menu.gd")
const IDS=["otradnoye-1","otradnoye-2","otradnoye-3"]

class Session:
	extends RefCounted
	var directory_requests:Array[bool]=[]
	var public_joins:Array=[]
	var legacy_joins:Array=[]
	var online_code:=""
	var world_entries:=0
	var leaves:=0
	var menu:Control
	func open_singleplayer() -> void: pass
	func request_public_directory(active:bool) -> void: directory_requests.append(active)
	func request_public_online(nick:String,id:String) -> void: public_joins.append([nick,id])
	func request_online(host:bool,nick:String,code:String) -> void: legacy_joins.append([host,nick,code])
	func close_online_lobby() -> void: leaves+=1
	func open_online_world() -> void:
		world_entries+=1
		menu.hide()

func _initialize() -> void:
	run.call_deferred()

func check(value:bool,detail:String) -> bool:
	if value: return true
	printerr("EW SERVER CATALOGUE FAILED ",detail)
	quit(1)
	return false

func run() -> void:
	var owner:=Session.new()
	var menu:=Menu.new()
	owner.menu=menu
	root.add_child(menu)
	menu.setup(owner)
	menu.fit(1366,768)
	await process_frame
	if not check(menu.home.visible and menu.landing_sky.visible,"main screen keeps illustrated background"): return
	menu.show_lobby()
	await process_frame
	if not check(owner.directory_requests==[true] and menu.server_controls.size()==3,"opening starts one directory and always renders three cards"): return
	if not check(menu.landing_sky.visible and not menu.catalogue.vertical and menu.server_controls[IDS[0]].button.disabled,"loading and desktop layout"): return
	var guests:Array=[]
	for i in 10:
		guests.append({"nick":"Игрок с длинным ником "+str(i),"admin":i==0})
	menu.directory_state([
		{"id":IDS[2],"name":"Внешнее имя","status":"offline","count":null},
		{"id":"bogus","name":"Лишний сервер","status":"online","count":0},
		{"id":IDS[1],"status":"online","count":10,"players":guests,"ping":12.7},
		{"id":IDS[0],"status":"online","count":0,"players":[]}
	])
	var empty:Dictionary=menu.server_controls[IDS[0]]
	var full:Dictionary=menu.server_controls[IDS[1]]
	var offline:Dictionary=menu.server_controls[IDS[2]]
	if not check(menu.catalogue.get_child_count()==3 and empty.count.text=="0/10" and empty.ping.text=="Пинг  —" and not empty.button.disabled,"empty ready"): return
	if not check(full.count.text=="10/10" and full.ping.text=="Пинг  13 мс" and full.button.disabled,"full room"): return
	if not check(offline.count.text=="—/10" and offline.button.disabled and offline.roster_hint.text=="Нет связи","offline differs from empty"): return
	for i in 10:
		if not check(full.rows[i].visible and full.rows[i].get_child(0).visible==(i==0),"roster row and admin marker "+str(i)): return
	menu.fit(390,844)
	await process_frame
	if not check(menu.catalogue.vertical and menu.catalogue.size.x<=390.,"single responsive column"): return
	menu.join_public(IDS[1])
	if not check(owner.public_joins.is_empty(),"full server disabled"): return
	menu.nick.text="Проверка"
	menu.join_public(IDS[0])
	menu.join_public(IDS[0])
	if not check(owner.public_joins==[["Проверка",IDS[0]]] and menu.pending,"double join suppressed"): return
	menu.network_state("error","Сервер заполнен")
	if not check(menu.nick.text=="Проверка" and not menu.pending and menu.directory_hint.text=="Сервер заполнен","join failure preserves name"): return
	menu.join_public(IDS[0])
	menu.network_state("ready","",IDS[0])
	if not check(owner.world_entries==1 and owner.directory_requests==[true,false],"join continues to world and stops polling"): return
	menu.show()
	menu.show_landing()
	menu.show_lobby()
	menu.switch_page(menu.Page.PRIVATE)
	menu.start_join()
	menu.code.text="8425"
	menu.code_changed(menu.code.text)
	menu.connect_room()
	if not check(owner.legacy_joins==[[false,"Проверка","8425"]],"legacy room still available"): return
	print("EW SERVER CATALOGUE OK")
	quit()
