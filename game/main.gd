extends Node3D

const Surface=preload("res://world/walk_surface.gd")
const Region=preload("res://world/region.gd")
const Models=preload("res://art/models.gd")
const Walks=preload("res://world/walks.gd")
var school=preload("res://world/school_walk.gd").new()
var winter=preload("res://world/winter.gd").new()
var hand_action=preload("res://world/hand_action.gd").new()
var stance=preload("res://world/stance.gd").new()
var seating=preload("res://world/seating.gd").new()
var contacts=preload("res://world/ground_contact.gd").new()
var lawn=preload("res://world/lawn.gd").new()
var mall=preload("res://world/fort_walk.gd").new()
var city=preload("res://world/city.gd").new()
var region=Region.new()
var sky=preload("res://world/sky.gd").new()
var traffic=preload("res://world/mobility.gd").new()
var ui=preload("res://ui/interface.gd").new()
var plane=preload("res://world/airplane.gd").new()
var online=preload("res://world/online.gd").new()
var cam=Camera3D.new()
var avatar=MeshInstance3D.new()
var gait=0.
var blend=0.
var sprint=0.
var flight_blend=0.
var banking=0.
var heading=0.
var car=MeshInstance3D.new()
var driver=MeshInstance3D.new()
const VehiclePack=preload("res://art/vehicle_pack.gd")
var car_incident=preload("res://world/car_incident.gd").new()
var road_camera=preload("res://world/road_camera.gd").new()
var drivetrain=preload("res://world/driving.gd").new()
var lamp=SpotLight3D.new()
var audio=AudioStreamPlayer.new()
var active=false
var map_paused:=false
var menu_recapture:=false
var menu_blocked_keys:Dictionary={}
var menu_had_capture:=false
var lock_document
var lock_callback
var ignore_menu_escape_until:=0
var photo_loading:=false
var photo_count:=-1
var recapture_mouse:=false
var flying=false
var driving=false
var helipad:Dictionary={}
var third=false
var cabin=false
var yaw=1.59
var car_yaw=0.
var pitch=.09
var p=Vector2.ZERO
var car_pos=Vector2.ZERO
var speed=0.
var lift=0.
var vertical=0.
var last_jump=-1000
var last_stats=0
var last_message=0
var frames=[]
var started=0
var ready_ms=-1
var frame_time=0
var build_revision=""

func _ready():
	if not region.read():
		var err=Label.new()
		err.text="Не удалось прочитать карту. Перезагрузите страницу."
		add_child(err)
		return
	for node in [sky,city,lawn,mall,traffic,contacts,cam,avatar,car,ui,audio,plane,car_incident,school,winter]: add_child(node)
	city.setup(region)
	traffic.setup(self)
	mall.setup(self)
	avatar.mesh=Models.human(city.mat,Color("b85330"))
	car.add_child(driver)
	driver.mesh=avatar.mesh
	driver.hide()
	car.add_child(lamp)
	lamp.position=Vector3(0,.94,-2.27)
	lamp.spot_range=48
	lamp.spot_angle=37
	lamp.light_energy=4
	lamp.visible=false
	car.hide()
	avatar.hide()
	cam.set_cull_mask_value(2,false)
	cam.near=.13
	cam.fov=72
	ui.setup(self)
	add_child(online)
	online.setup(self)
	configure("quality")
	get_viewport().get_window().focus_exited.connect(release)
	if OS.has_feature("web"):
		lock_document=JavaScriptBridge.get_interface("document")
		lock_callback=JavaScriptBridge.create_callback(web_pointer_lock_changed)
		if lock_document!=null: lock_document.addEventListener("pointerlockchange",lock_callback)
	var wave=AudioStreamWAV.new()
	wave.mix_rate=22050
	wave.format=AudioStreamWAV.FORMAT_8_BITS
	var samples=PackedByteArray()
	for i in 2205:
		var phase=TAU*i/2205
		samples.append(int(35*sin(phase*6)+17*sin(phase*12)+5*sin(phase*17))&255)
	wave.data=samples
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wave.loop_end=2205
	audio.stream=wave
	audio.volume_db=-16
	print("EW MAP ",Time.get_ticks_msec())
	if "--ew-bench" in OS.get_cmdline_user_args():
		benchmark.call_deferred()
	elif OS.has_feature("web"):
		var places={"#fort":6,"#baikonur":7,"#park":8,"#avenue":9,"#shops":10,"#metro":11,"#otrada":12,"#korsakova":13,"#khachaturyana12":14,"#kargopolskaya":15,"#chapel":16,"#sport":17,"#playground":18,"#grechaninov":19,"#workout":20,"#vvs":21,"#gym":22,"#fortmetro":23,"#sann17":24,"#school1411":25,"#school1411b":26,"#school962":27,"#pestelya5":28,"#pestelya9":29,"#dek26":30,"#severnygreen":31,"#kargopolskaya11":32,"#kargopolskaya11-front":33,"#sann17-yard":34,"#greenpark":36,"#greenpark-boulevard":37}
		var window=JavaScriptBridge.get_interface("window")
		var revision=window.EW_BUILD_REVISION
		if revision is String: build_revision=revision.left(7)
		var fragment=window.location.hash
		if fragment=="#bench": benchmark.call_deferred()
		elif fragment=="#korsakova-bench": benchmark.call_deferred(13)
		elif fragment=="#khachaturyana12-bench": benchmark.call_deferred(14)
		elif Walks.SPOTS.has(fragment):
			var street_view:=Walks.point(region,fragment)
			if ui.pick(street_view):
				enter(street_view)
				Walks.face(self,fragment)
		elif fragment=="#titanic-air":
			# Look towards the four stepped towers from beyond the city LOD boundary.
			enter(Vector2(-1540.,730.))
			var direction:Vector2=p.direction_to(Vector2(-1494.,1394.))
			yaw=atan2(-direction.x,-direction.y)
			pitch=-.12
			lift=120.
			flying=true
			heading=yaw
			camera()
		elif fragment in ["#biplane","#jet","#helicopter"]:
			var craft:int=["#biplane","#jet","#helicopter"].find(fragment)
			ui.settings.aircraft=craft
			ui.aircraft_picker.select(craft)
			plane.quick_start(self,craft)
		elif fragment in ["#mall","#foodcourt"]:
			ui.start_mall(fragment)
		elif fragment=="#greenpark-35":
			var street:Vector2=region.project(37.625335,55.853471)
			if ui.pick(street):
				enter(street)
				yaw=2.46
				pitch=.23
				camera()
		elif fragment=="#greenpark-court":
			var court=city.District.GreenParkCourt
			if ui.pick(court.CAMERA):
				enter(court.CAMERA)
				var direction:Vector2=p.direction_to(court.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=-.04
				camera()
		elif fragment=="#greenpark-relief":
			var viewpoint:=Vector2(166.33,1824.92)
			if ui.pick(viewpoint):
				enter(viewpoint)
				yaw=deg_to_rad(-164.38)
				pitch=deg_to_rad(20.23)
				camera()
		elif fragment=="#greenpark-fountain":
			var plaza=city.District.GreenParkPlaza
			if ui.pick(plaza.CAMERA):
				enter(plaza.CAMERA)
				var direction:Vector2=p.direction_to(plaza.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.09
				camera()
		elif fragment=="#parkcorner":
			ui.atlas.choose(ui.atlas.NAMES.find("Сквер · Санникова / Хачатуряна"))
			ui.submit()
		elif fragment in ["#khach2","#khach2-yard"]:
			var panel=city.Khachaturyana2
			var yard_view:bool=fragment=="#khach2-yard"
			var review:Vector2=panel.NORTH_VIEW if yard_view else panel.SOUTH_VIEW
			if ui.pick(review):
				enter(review)
				var direction:Vector2=p.direction_to(panel.NORTH_LOOK if yard_view else panel.SOUTH_LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.32
				camera()
		elif fragment in ["#khach4","#khach4-porch"]:
			var tower=city.Khachaturyana4
			var porch_view:bool=fragment=="#khach4-porch"
			var v:Vector2=tower.ENTRY_VIEW if porch_view else tower.VIEW
			if ui.pick(v):
				enter(v)
				var direction:Vector2=p.direction_to(tower.ENTRY if porch_view else tower.TARGET)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.25 if porch_view else .53
				camera()
		elif fragment in ["#khach5","#khach5-porch"]:
			var office=city.Khachaturyana5
			var porch_view:bool=fragment=="#khach5-porch"
			var v:Vector2=office.PORCH_VIEW if porch_view else office.VIEW
			if ui.pick(v):
				enter(v)
				var direction:Vector2=p.direction_to(office.ENTRY_LOOK if porch_view else office.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.27 if porch_view else .39
				camera()
		elif fragment in ["#khach18","#khach18-porch"]:
			var house=city.Khachaturyana18
			var entry_close:bool=fragment=="#khach18-porch"
			var view:Vector2=house.ENTRY_VIEW if entry_close else house.VIEW
			if ui.pick(view):
				enter(view)
				var direction:Vector2=p.direction_to(house.ENTRIES[5] if entry_close else house.ENTRIES[1])
				yaw=atan2(-direction.x,-direction.y)
				pitch=.16 if entry_close else .32
				camera()
		elif fragment in ["#darkey","#darkey-street"]:
			var shalom=city.SynagogueDarkey
			var street:bool=fragment=="#darkey-street"
			var view:Vector2=shalom.REAR_VIEW if street else shalom.VIEW
			if ui.pick(view):
				enter(view)
				var direction:Vector2=p.direction_to(shalom.CENTER)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.23
				camera()
		elif fragment in ["#yardyam","#yardyam-portal"]:
			var mosque=city.MosqueYardyam
			var close_view:bool=fragment=="#yardyam-portal"
			if ui.pick(mosque.PORTAL_VIEW if close_view else mosque.VIEW):
				enter(mosque.PORTAL_VIEW if close_view else mosque.VIEW)
				var direction:Vector2=p.direction_to(mosque.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.33 if close_view else .40
				camera()
		elif fragment in ["#chapel-panteleimon","#chapel-panteleimon-rear"]:
			var chapel=city.ChapelPanteleimon
			var rear:bool=fragment=="#chapel-panteleimon-rear"
			if ui.pick(chapel.REAR_VIEW if rear else chapel.VIEW):
				enter(chapel.REAR_VIEW if rear else chapel.VIEW)
				var direction:Vector2=p.direction_to(chapel.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.28 if rear else .30
				camera()
		elif fragment in ["#nativity-vladykino","#nativity-vladykino-side"]:
			var nat=city.NativityVladykino
			var side_view:bool=fragment=="#nativity-vladykino-side"
			var review:Vector2=nat.SIDE_VIEW if side_view else nat.WEST_VIEW
			if ui.pick(review):
				enter(review)
				var direction:Vector2=p.direction_to(nat.SIDE_LOOK if side_view else nat.WEST_LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.38 if side_view else .51
				camera()
		elif fragment in ["#church-nikola","#church-nikola-east"]:
			var church=city.ChurchNikola
			var east:bool=fragment=="#church-nikola-east"
			if ui.pick(church.EAST_VIEW if east else church.VIEW):
				enter(church.EAST_VIEW if east else church.VIEW)
				var direction:Vector2=p.direction_to(church.EAST_LOOK if east else church.ENTRY_LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.37 if east else .40
				camera()
		elif fragment in ["#clinic-khach3","#clinic-khach3-corner"]:
			var clinic=city.ClinicKhach3
			var corner:bool=fragment=="#clinic-khach3-corner"
			if ui.pick(clinic.CORNER_VIEW if corner else clinic.VIEW):
				enter(clinic.CORNER_VIEW if corner else clinic.VIEW)
				var direction:Vector2=p.direction_to(clinic.CORNER_LOOK if corner else clinic.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.17 if corner else .15
				camera()
		elif fragment in ["#school962-alt12a","#school962-alt12a-court"]:
			var campus=city.SchoolAlt12A
			var side:bool=fragment.ends_with("-court")
			if ui.pick(campus.SIDE_VIEW if side else campus.VIEW):
				enter(campus.SIDE_VIEW if side else campus.VIEW)
				var direction:Vector2=p.direction_to(campus.SIDE_LOOK if side else campus.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.26 if side else .23
				camera()
		elif fragment in ["#school-penaty","#school-penaty-street"]:
			var campus=city.SchoolPenaty
			var street:bool=fragment=="#school-penaty-street"
			if ui.pick(campus.STREET_VIEW if street else campus.VIEW):
				enter(campus.STREET_VIEW if street else campus.VIEW)
				var direction:Vector2=p.direction_to(campus.STREET_LOOK if street else campus.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.15 if street else .19
				camera()
		elif fragment in ["#school-venda","#school-venda-side"]:
			var campus=city.SchoolVenda
			var front:bool=fragment=="#school-venda"
			if ui.pick(campus.VIEW if front else campus.SIDE_VIEW):
				enter(campus.VIEW if front else campus.SIDE_VIEW)
				var direction:Vector2=p.direction_to(campus.LOOK if front else campus.SIDE_LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.31 if front else .21
				camera()
		elif fragment=="#school-wide":
			var campus=city.SchoolWide
			if ui.pick(campus.VIEW):
				enter(campus.VIEW)
				var direction:Vector2=p.direction_to(campus.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.16
				camera()
		elif fragment=="#school962-dekabristov8k4-court":
			var annex=city.SchoolSurveys.Dekabristov
			if ui.pick(annex.COURT_VIEW):
				enter(annex.COURT_VIEW)
				var direction:Vector2=p.direction_to(annex.COURT_LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.13
				camera()
		elif city.SchoolSurveys.P.has(fragment.trim_prefix("#")) or city.SchoolLower.P.has(fragment.trim_prefix("#")) or city.School1554.P.has(fragment.trim_prefix("#")) or city.SchoolWest.P.has(fragment.trim_prefix("#")):
			var name_:String=fragment.trim_prefix("#")
			var campus:Dictionary=city.SchoolSurveys.P.get(name_,city.SchoolLower.P.get(name_,city.School1554.P.get(name_,city.SchoolWest.P.get(name_,{}))))
			if ui.pick(campus.view):
				enter(campus.view)
				var direction:Vector2=p.direction_to(campus.look)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.15
				camera()
		elif fragment in ["#school950-otradnaya","#school956-zapovednaya","#school950-otradnaya1a"]:
			var campus=city.School950Otradnaya if fragment=="#school950-otradnaya" else city.School956Zapovednaya
			if fragment=="#school950-otradnaya1a": campus=city.School950Otradnaya1A
			if ui.pick(campus.VIEW):
				enter(campus.VIEW)
				var direction:Vector2=p.direction_to(campus.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.16
				camera()
		elif fragment in ["#karg-panel-2","#karg-panel-6","#karg-panel-10"]:
			var view:=Vector2(-1779.60,1243.67)
			var heading:=-87.1
			if fragment=="#karg-panel-6":
				view=city.SannikovaPanels.KARG_6_VIEW
				heading=-94.5
			elif fragment=="#karg-panel-10":
				view=Vector2(-1708.59,860.53)
				heading=31.4
			if ui.pick(view):
				enter(view)
				yaw=-deg_to_rad(heading)
				pitch=.27 if fragment!="#karg-panel-6" else .10
				camera()
		elif fragment in ["#sannikova-p44","#kope-wide"]:
			var kope:bool=fragment=="#kope-wide"
			var viewpoint:Vector2=Vector2(-1068.,842.) if kope else region.project(37.593659,55.860321)
			if ui.pick(viewpoint):
				enter(viewpoint)
				if kope:
					var direction:Vector2=p.direction_to(Vector2(-1376.,1389.))
					yaw=atan2(-direction.x,-direction.y)
					pitch=-.12
					flying=true
					lift=120.
				else:
					yaw=deg_to_rad(93.26)
					pitch=.42
				camera()
		elif fragment in ["#sannikova-p44-air","#dekabristov-p44-air","#kargopolskaya-p3"]:
			var sann:bool=fragment=="#sannikova-p44-air"
			var p3:bool=fragment=="#kargopolskaya-p3"
			var viewpoint:=Vector2(-1536.,691.) if p3 else (Vector2(-1697.,982.) if sann else Vector2(-1110.,625.))
			if ui.pick(viewpoint):
				enter(viewpoint)
				var look:=Vector2(-1585.,650.) if p3 else (Vector2(-1686.,1052.) if sann else Vector2(-1223.,570.))
				var direction:Vector2=p.direction_to(look)
				yaw=atan2(-direction.x,-direction.y)
				pitch=-.40 if sann else -.24
				flying=true
				lift=53. if p3 else 66.
				camera()
		elif fragment=="#malevich-air":
			var photo:Vector2=Vector2(-1298.,1532.)
			if ui.pick(photo):
				enter(photo)
				var direction:Vector2=p.direction_to(city.Malevich.LOOK)
				yaw=atan2(-direction.x,-direction.y)-.21
				pitch=-.78
				flying=true
				lift=575.
				camera()
		elif fragment in ["#malevich","#malevich-wide"]:
			var wide:bool=fragment=="#malevich-wide"
			var viewpoint:Vector2=city.Malevich.WIDE if wide else city.Malevich.VIEW
			if ui.pick(viewpoint):
				enter(viewpoint)
				var direction:Vector2=p.direction_to(city.Malevich.LOOK)
				yaw=atan2(-direction.x,-direction.y)
				pitch=-.15 if wide else .60
				if wide:
					flying=true
					lift=149.
				camera()
		elif fragment=="#dormition":
			if ui.pick(city.Dormition.VIEW):
				enter(city.Dormition.VIEW)
				var direction:Vector2=p.direction_to(city.Dormition.CENTER)
				yaw=atan2(-direction.x,-direction.y)
				pitch=.37
				camera()
		elif fragment=="#pyaterochka7":
			enter(city.district.Khach7.CAMERA)
			yaw=.48
			pitch=.048
		elif fragment=="#fort-parking":
			var parking:Vector2=city.district.FORT+Vector2(-25.,73.).rotated(-city.District.FortDetail.YAW)
			if ui.pick(parking):
				enter(parking)
				yaw=city.District.FortDetail.YAW+.27
				pitch=-.04
				camera()
		elif fragment=="#north-terrace":
			enter(Vector2(-908.5,513.))
			yaw=-2.02
			pitch=-.037
		elif city.Vdnh.ROUTES.has(fragment):
			var route:Array=city.Vdnh.ROUTES[fragment]
			if ui.pick(route[0]):
				enter(route[0])
				var direction:Vector2=p.direction_to(route[1])
				yaw=atan2(-direction.x,-direction.y)
				pitch=route[2]
				camera()
		elif fragment=="#sunset":
			ui.settings.hour=20
			ui.hour_picker.select(20)
			configure("hour")
			ui.atlas.choose(31)
			ui.submit()
		elif places.has(fragment):
			ui.atlas.choose(places[fragment])
			ui.submit()
		else:
			ui.open_modes()

func release():
	winter.cancel(self)
	menu_had_capture=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if active and not ui.touch_control.enabled: tell("Щёлкните, чтобы продолжить  ·  Esc  меню")

func enter(pos,route:=""):
	discard_walk()
	hand_action.cancel(self)
	stance.reset()
	seating.reset(self)
	helipad={}
	mall.requested=route
	plane.pilot_fall.cancel()
	p=pos
	lift=0.
	vertical=0.
	yaw=1.59
	pitch=.09
	if p.distance_to(region.project(37.6358,55.8308))<2.:
		var direction:Vector2=p.direction_to(city.Vdnh.FOUNTAIN)
		yaw=atan2(-direction.x,-direction.y)
		pitch=.04
	for spot in [[6,2.48,.135],[7,-.18,.244],[8,-.516,.074],[9,-.512,.085],[10,.98,.23],[11,2.625,.12],[12,.867,-.068],[13,-.62,.37],[14,-2.76,.38],[15,-1.96,.07],[16,-.79,.17],[17,-2.99,.12],[18,-1.03,.018],[19,-2.67,.21],[20,-.33,-.055],[21,.54,.145],[22,-1.96,.045],[23,1.056,.234],[24,1.89,.225],[25,1.07157,.108],[26,.36968,.112],[27,1.552,.236],[28,.23929,.115],[29,1.4274,.102],[30,2.6151,.09],[31,1.367,.040],[32,1.79769,.055],[33,1.46,.065],[34,1.52,.026],[36,1.28,.42],[37,-.57,.30]]:
		var coords=ui.atlas.SPOTS[spot[0]]
		if p.distance_to(region.project(coords[0],coords[1]))<2:
			yaw=spot[1]
			pitch=spot[2]
	if p.distance_to(Vector2(-1510,1219))<2.:
		yaw=-1.18
		pitch=.028
	flying=false
	third=false
	heading=yaw
	blend=0.
	flight_blend=0.
	active=true
	ready_ms=-1
	started=Time.get_ticks_msec()
	frames.clear()
	frame_time=0
	ui.hud.show()
	ui.map_screen.hide()
	ui.atlas.dragging=false
	ui.pause_menu.close()
	ui.show_hud_chrome(true)
	ui.panel.visible=ui.touch_control.enabled
	ui.transport_picker.dismiss()
	refresh()
	camera()
	city.prepare_glass(cam)
	if not ui.touch_control.enabled:
		tell("WASD ходьба  ·  E транспорт  ·  G авто  ·  B авиация  ·  F полёт  ·  V вид  ·  M карта  ·  Esc меню")
	print("EW ENTER ",p)

func refresh():
	if mall.active: return
	traffic.clear()
	city.reset()
	city.update_area(p)

func show_map():
	hand_action.cancel(self)
	if not active: return
	set_photo_loading(false)
	# Freeze simulation and the 3D pass, but keep the scene and network alive.
	map_paused=true
	active=false
	recapture_mouse=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or menu_recapture
	menu_recapture=false
	release()
	if audio.playing: audio.stream_paused=true
	get_viewport().disable_3d=true
	ui.transport_picker.dismiss()
	ui.pause_menu.close()
	ui.show_hud_chrome(true)
	ui.panel.visible=ui.touch_control.enabled
	ui.hud.get_node("Facade").hide()
	ui.hud.hide()
	ui.map_screen.show()
	ui.update_map_actions()
	ui.pick(p)
	ui.atlas.center=p.clamp(-region.HALF,region.HALF)
	ui.atlas.queue_redraw()
	print("EW MAP ",region.geo(p))

func resume_from_map():
	if not map_paused or not ui.map_screen.visible: return
	map_paused=false
	ui.atlas.dragging=false
	ui.map_screen.hide()
	ui.hud.show()
	get_viewport().disable_3d=false
	audio.stream_paused=false
	frame_time=0
	active=true
	if recapture_mouse and not ui.touch_control.enabled: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	print("EW RESUME ",p)

# Only an explicit new destination or a return to the mode picker ends a walk.
func discard_walk():
	school.reset(self)
	winter.reset(self)
	if not map_paused: return
	map_paused=false
	get_viewport().disable_3d=false
	audio.stream_paused=false
	ui.update_map_actions()
	mall.close(self)
	lawn.hide()
	contacts.hide()
	contacts.last_cell=Vector2i.MAX
	plane.stop(self)
	remove_car()
	avatar.hide()
	traffic.clear()
	city.reset()

func menu(on:bool,page:="main"):
	if not active: return
	if on:
		winter.cancel(self)
		if not ui.pause_menu.visible:
			menu_recapture=menu_recapture or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or menu_had_capture
			hand_action.cancel(self)
			set_photo_loading(false)
			if ui.guide.visible: ui.guide.toggle()
			ui.hud.get_node("Facade").hide()
			ui.touch_control.clear()
			ui.note.hide()
			if not online.connected and audio.playing: audio.stream_paused=true
			ui.panel.hide()
			ui.show_hud_chrome(false)
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			menu_had_capture=false
		ui.pause_menu.show_page(page)
	else:
		for key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SPACE,KEY_SHIFT,KEY_CTRL,KEY_C,KEY_Z,KEY_X]:
			if Input.is_physical_key_pressed(key): menu_blocked_keys[key]=true
		ui.pause_menu.close()
		audio.stream_paused=false
		ui.panel.visible=ui.touch_control.enabled
		ui.show_hud_chrome(true)
		if menu_recapture and not ui.touch_control.enabled: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		menu_recapture=false
	print("EW SETTINGS MENU ",on)

func _exit_tree():
	if lock_document!=null and lock_callback!=null:
		lock_document.removeEventListener("pointerlockchange",lock_callback)

func web_pointer_lock_changed(_args:Array):
	# Chrome may consume Escape while releasing pointer lock. A capture lost
	# outside our menus is treated as Escape, without a per-frame JS query.
	if lock_document.pointerLockElement!=null:
		menu_had_capture=true
		return
	var was_captured:=menu_had_capture
	menu_had_capture=false
	if was_captured and active and not overlay_open() and not ui.touch_control.enabled:
		menu_recapture=true
		ignore_menu_escape_until=Time.get_ticks_msec()+95
		menu(true)

func overlay_open()->bool:
	return ui.pause_menu.visible or ui.guide.visible or ui.transport_picker.visible or ui.hud.get_node("Facade").visible

func hypot_photo_range(radius:float)->float:
	# Photo modes also see the outer horizontal ring from the flight ceiling.
	return Vector2(radius+450.,Region.FLIGHT_CEILING_AGL+25.).length()

func configure(key):
	var s=ui.settings
	if key=="aircraft":
		if s.aircraft!=plane.selected and (plane.active or plane.parked) and not allowed_transport("air"):
			s.aircraft=plane.selected
			ui.aircraft_picker.select(plane.selected)
			return
		plane.select(self,s.aircraft)
		s.aircraft=plane.selected
		ui.aircraft_picker.select(plane.selected)
		print("EW SETTINGS aircraft ",s.aircraft)
		return
	city.quality=s.quality
	city.radius=ui.DRAW_METERS[clampi(s.distance,0,ui.DRAW_METERS.size()-1)]
	city.names=s.labels==1
	cam.far=city.radius+450
	if city.radius>=4000: cam.far=hypot_photo_range(city.radius)
	get_viewport().scaling_3d_scale=[.54,.80,1.,1.][s.quality]
	get_viewport().msaa_3d=Viewport.MSAA_4X if s.quality==3 else Viewport.MSAA_DISABLED
	var weather:=int(online.effective("weather",s.weather))
	var season:=int(online.effective("season",s.season))
	var snow:=int(online.effective("snow",s.snow))
	var light:=int(online.effective("light",s.light))
	var hour:=float(online.effective("hour",s.hour))
	var now:=Time.get_ticks_msec()*.001
	if online.public_room and not online.world.is_empty(): hour=online.synchronized_hour(now)
	if key in ["hour","light","server_world"] or online.public_room and not online.world.is_empty():
		sky.clock=hour
	var change_season:bool=sky.season!=season
	sky.season=season
	sky.apply(hour,weather,s.quality,city.radius,light==1)
	ui.set_night(sky.night)
	sky.precipitation(weather,snow,s.quality)
	city.light_parameter("night",sky.night)
	city.letters.ink.set_shader_parameter("night",sky.night)
	city.district.gp_jets.set_shader_parameter("night",sky.night)
	city.mat.set_shader_parameter("wetness",.68 if weather==3 else 0.)
	if not avatar.material_override: Models.Person.drive(avatar,0.,0.)
	avatar.material_override.set_shader_parameter("winter",1. if season>=3 else 0.)
	if change_season or key=="season":
		for person in traffic.people: person.surface_get_material(0).set_shader_parameter("winter",1. if season>=3 else 0.)
		for a in traffic.agents:
			if a.kind and a.node.material_override: a.node.material_override.set_shader_parameter("winter",1. if season>=3 else 0.)
	var snow_cover=[0.,0.,0.,.70,1.][season]
	city.leaves.set_shader_parameter("snow",snow_cover)
	city.leaves.set_shader_parameter("season",float(season))
	city.broadleaves.set_shader_parameter("snow",snow_cover)
	city.broadleaves.set_shader_parameter("season",float(season))
	city.light_parameter("snow",snow_cover)
	city.biplane_glass.set_shader_parameter("snow",snow_cover)
	city.mat.set_shader_parameter("season",float(season))
	city.district.gp_jets.set_shader_parameter("season",float(season))
	traffic.auto_count=[0,10,25,40,60][int(online.effective("traffic",s.traffic))]
	var before_people:int=traffic.ped_count
	traffic.ped_count=[0,10,25,50,75,100,150,200][int(online.effective("people",s.people))]
	if mall.active and (key=="people" or traffic.ped_count!=before_people): mall.sync_people(self)
	if key=="labels" and active:
		if mall.active: mall.labels_changed=true
		else: refresh()
	if key=="distance" and active:
		city.last=Vector2i(999,999)
		city.update_area(p)
	if key=="quality" and active:
		city.apply_quality(p)
		frames.clear()
		frame_time=0
	if key=="model" and (car.visible or mall.active and mall.restored_car):
		var old:int=car.get_meta(&"road_pack").model
		if old!=s.model and not allowed_transport("car"):
			s.model=old
			ui.car_picker.select(old)
			return
		if old!=s.model and not drivetrain.fits_here(self,s.model):
			s.model=old
			ui.car_picker.select(old)
			tell("Здесь тесно  ·  выберите машину через G на улице")
			return
		VehiclePack.mount(car,ui.paint.color,s.model)
		align_lights()
		drivetrain.reset()
		speed=0.
	sound()
	print("EW SETTINGS ",key," ",s.get(key,""))

func tell(text):
	ui.note.text=text
	ui.fit_note()
	ui.note.visible=true
	last_message=Time.get_ticks_msec()

func change_view():
	if school.busy: return
	if plane.active: plane.key(self,KEY_V);return
	if driving:
		road_camera.reset()
		cabin=not cabin
		pitch=-.068 if cabin else -.21
	else:
		if seating.active:
			if third: seating.orbit=yaw
			yaw=seating.frame_yaw if third else seating.orbit
		third=not third
	print("EW VIEW ",third," ",cabin)

func fly():
	if school.inside or school.busy: return
	if plane.pilot_fall.active: return
	if mall.active: return
	if plane.active: return
	if driving: return
	flying=not flying
	vertical=0.
	if flying:
		helipad={}
		lift=maxf(lift,1.2)
	elif city.obstacle(p) and not Surface.can_walk(self,p,region.altitude(p)+lift,.28):
		flying=true
		tell("Поднимитесь над крышей или отойдите от стены")
	print("EW FLY ",flying)

func safe_spawn():
	if plane.active or plane.pilot_fall.active or not city.obstacle(p): return
	for i in range(1,86):
		for k in 12:
			var q=p+Vector2(i*1.6,0).rotated(k*TAU/12)
			if region.contains(q) and not city.obstacle(q):
				p=q
				tell("Старт перенесён на ближайшее свободное место")
				return

func sound():
	if driving and ui.settings.audio:
		if not audio.playing: audio.play()
	else: audio.stop()

func align_lights():
	road_camera.reset()
	var id:int=ui.settings.model
	lamp.position=Vector3(0.,[.71,.93,.56,.9,.265,.639,.684][id],-drivetrain.HALF_LENGTH[id]-.033)
	lamp.rotation.x=-.048 if id!=VehiclePack.FORMULA else -.012

func reset_car():
	if not car.visible and not allowed_transport("car"): return false
	if mall.active: return false
	if plane.active: return false
	var best=INF
	var target
	var angle
	for e in city.loaded.values():
		for r in e.roads:
			if r[4]<4: continue
			var a=Vector2(r[0],r[1])
			var b=Vector2(r[2],r[3])
			if a.distance_to(b)<5: continue
			var base=Geometry2D.get_closest_point_to_segment(p,a,b)
			if p.distance_to(base)>130: continue
			var way=traffic.direction_for(a,b,r[4])
			var dir=a.direction_to(b)
			if way<0 or (way==0 and dir.dot(Vector2.UP.rotated(-yaw))<0.): dir=-dir
			var offset=traffic.lane_shift(r[4],way!=0,0)
			var point=base+Vector2(-dir.y,dir.x)*offset
			var dist=p.distance_to(point)
			if dist>=best or dist>120 or not region.contains(point) or city.obstacle(point): continue
			if traffic.blocked(point,null,drivetrain.spawn_gap(ui.settings.model)) or not drivetrain.free_space(self,point,dir,ui.settings.model): continue
			best=dist
			target=point
			angle=atan2(-dir.x,-dir.y)
	if target==null:
		tell("Нет свободной дороги в радиусе 120 м")
		return false
	car_pos=target
	car_yaw=angle
	speed=0.
	drivetrain.reset()
	VehiclePack.mount(car,ui.paint.color,ui.settings.model)
	align_lights()
	car.show()
	if driving:
		p=car_pos
		yaw=car_yaw
	return true

func interact():
	if school.inside or school.busy: return
	hand_action.cancel(self)
	if plane.pilot_fall.active: return
	if seating.active:
		seating.stand(self)
		return
	if plane.active:
		plane.exit_here(self)
	elif driving:
		vehicle()
	elif mall.active:
		if not seating.sit(self,seating.closest(self)): mall.interact(self)
	elif not flying and plane.can_board(self):
		plane.board(self)
	elif drivetrain.can_board(self):
		vehicle()
	elif seating.sit(self,seating.closest(self)):
		return
	elif not flying and lift<.5 and mall.nearby(p,9.)>=0:
		mall.interact(self)
	elif seating.closest(self,true).is_finite():
		tell("Место занято")
	else:
		transport("choose")

func allowed_transport(kind:String)->bool:
	if online.spawn_allowed("aircraft" if kind=="air" else "cars"): return true
	tell("На сервере отключён спавн "+("авиации" if kind=="air" else "машин"))
	return false

func transport(kind:String):
	if school.inside or school.busy: return
	winter.cancel(self)
	hand_action.cancel(self)
	if seating.active:
		tell("Сначала встаньте  ·  E")
		return
	if kind=="air" and plane.coasting:
		tell("Дождитесь посадки самолёта")
		return
	if kind=="air" and plane.active:
		plane.toggle(self)
		return
	if kind=="car" and driving:
		vehicle()
		return
	if kind=="car" and plane.active: return
	if kind=="air" and not allowed_transport("air"): return
	if kind=="car" and not car.visible and not allowed_transport("car"): return
	if plane.pilot_fall.active:
		tell("Сначала дождитесь приземления")
		return
	if mall.active:
		tell("Внутри FORT доступна пешая прогулка   ·   V камера")
		return
	if driving or flying:
		tell("Сначала выйдите из машины или выключите свободный полёт")
		return
	if not active or ready_ms<0 or city.failure:
		tell("Дождитесь загрузки улиц")
		return
	if ui.pause_menu.visible:
		menu(false)
	menu_had_capture=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var index:int=ui.settings.aircraft if kind=="air" else ui.settings.model
	ui.transport_picker.show_picker(kind,0 if kind=="choose" else index)

func confirm_transport(kind:String,selection:int):
	if kind=="choose":
		transport("car" if selection==0 else "air")
		return
	if kind=="air":
		if not allowed_transport("air"): return
		ui.settings.aircraft=selection
		configure("aircraft")
		plane.toggle(self)
	else:
		var previous:int=ui.settings.model
		var changed:bool=previous!=selection or car.visible and car.get_meta(&"paint",ui.paint.color)!=ui.paint.color
		if (changed or not car.visible) and not allowed_transport("car"): return
		ui.settings.model=selection
		ui.car_picker.select(selection)
		var spawned:=false
		if changed and car.visible:
			if drivetrain.can_board(self) and drivetrain.fits_here(self,selection):
				configure("model")
			else:
				# Resolve the complete footprint before replacing the old mesh.
				# A failed road search must preserve the previous drive and car.
				if not reset_car():
					ui.settings.model=previous
					ui.car_picker.select(previous)
					return
				spawned=true
		vehicle(spawned)

func vehicle(spawned:=false):
	if plane.pilot_fall.active: return
	if mall.active: return
	if plane.active: return
	if flying:
		tell("Для посадки выключите полёт")
		return
	if driving:
		var target:=drivetrain.exit_point(self)
		if not target.is_finite():
			tell("Нет места для выхода")
			return
		p=target
		driving=false
		drivetrain.leave()
		if not drivetrain.rolling: speed=0.
		heading=yaw
		lift=0.
		vertical=0.
		pitch=.019
		ui.note.hide()
		sound()
	else:
		if not spawned and not drivetrain.can_board(self):
			if not reset_car(): return
		drivetrain.rolling=false
		road_camera.reset()
		p=car_pos
		helipad={}
		driving=true
		lift=0.
		vertical=0.
		pitch=-.068 if cabin else -.21
		yaw=car_yaw
		lamp.visible=sky.night>.45
		sound()
		if not ui.touch_control.enabled:
			tell("WASD  вождение   ·   Пробел  дрифт   ·   H  фары   ·   R  сброс   ·   E  выйти"+("   ·   Shift  нитро" if ui.settings.model==2 else ""))
	if ui.pause_menu.visible: menu(false)
	print("EW DRIVE ",driving)

func remove_car():
	car_incident.reset()
	drivetrain.reset()
	driving=false
	speed=0
	car.hide()
	sound()

func held(k):
	if ui.pause_menu.visible: return false
	if menu_blocked_keys.has(k):
		if Input.is_physical_key_pressed(k): return false
		menu_blocked_keys.erase(k)
	return Input.is_physical_key_pressed(k) or ui.touch_control.held(k)

func axis(plus,minus):
	return float(held(plus))-float(held(minus))

func _input(e):
	if e is InputEventKey and not e.pressed: menu_blocked_keys.erase(e.physical_keycode)
	if map_paused and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_M,KEY_ESCAPE]:
		resume_from_map()
		get_viewport().set_input_as_handled()
		return
	if not active: return
	if e is InputEventScreenTouch and e.pressed and not e.canceled and ui.touch_control.enabled and school.prompt and school.prompt.visible and not overlay_open() and school.prompt.get_global_rect().has_point(e.position):
		school.use(self)
		get_viewport().set_input_as_handled()
		return
	if ui.touch_control.consume(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		command(e.physical_keycode)

func command(k:int):
	if photo_loading and k not in [KEY_F2,KEY_M,KEY_ESCAPE]: return
	if ui.transport_picker.visible:
		ui.transport_picker.key(k)
		get_viewport().set_input_as_handled()
		return
	if ui.guide.visible:
		if k==KEY_ESCAPE:
			ui.guide.toggle()
			get_viewport().set_input_as_handled()
		return
	if k==KEY_ESCAPE:
		if Time.get_ticks_msec()<ignore_menu_escape_until:
			get_viewport().set_input_as_handled()
			return
		var facade:Control=ui.hud.get_node("Facade")
		if facade.visible: facade.hide()
		elif ui.pause_menu.visible:
			if ui.pause_menu.page=="main": menu(false)
			else: ui.pause_menu.show_page("main")
		else: menu(true)
		get_viewport().set_input_as_handled()
		return
	if k==KEY_F2:
		if ui.options.visible: menu(false)
		else: menu(true,"settings")
		get_viewport().set_input_as_handled()
		return
	if ui.pause_menu.visible: return
	if k==KEY_J and mall.active:
		ui.guide.toggle()
		get_viewport().set_input_as_handled()
		return
	if k in [KEY_1,KEY_2,KEY_3,KEY_4]:
		var preset=k-KEY_1
		ui.quality.select(preset)
		ui.settings.quality=preset
		configure("quality")
		tell("Графика   ·   "+ui.quality.get_item_text(preset))
		return
	if k==KEY_M:
		show_map()
		get_viewport().set_input_as_handled()
		return
	if k==KEY_F3:
		ui.stats.visible=not ui.stats.visible
		get_viewport().set_input_as_handled()
		return
	if ui.options.visible or ui.hud.get_node("Facade").visible: return
	if school.busy: return
	if k==KEY_P:
		school.use(self)
		get_viewport().set_input_as_handled()
		return
	if school.inside and k!=KEY_V: return
	if k==hand_action.TOUCH:
		hand_action.start(self)
		return
	if k==KEY_E:
		interact()
		get_viewport().set_input_as_handled()
		return
	if seating.active and k in [KEY_B,KEY_F,KEY_G,KEY_C,KEY_SPACE]:
		tell("E  встать")
		return
	if mall.active and k in [KEY_B,KEY_F,KEY_G,KEY_C,KEY_SPACE]:
		tell("Внутри FORT доступна пешая прогулка   ·   V камера")
		return
	if k==KEY_B: transport("air");return
	if plane.active: plane.key(self,k);return
	match k:
		KEY_V: change_view()
		KEY_F: fly()
		KEY_G: transport("car")
		KEY_R: if driving: reset_car()
		KEY_H: if driving: lamp.visible=not lamp.visible
		KEY_C:
			for i in range(1,110):
				var wall=city.obstacle(p+Vector2.UP.rotated(-yaw)*i,false)
				if wall:
					ui.edit_facade(wall)
					return
			tell("Направьте взгляд на фасад поближе")
		KEY_SPACE:
			if driving: return
			var now=Time.get_ticks_msec()
			if now-last_jump<320:
				last_jump=-1000
				fly()
			else:
				last_jump=now
				if not flying and Surface.grounded(self): vertical=5.3

func touch_look(relative:Vector2):
	if photo_loading or school.busy: return
	if plane.active:
		plane.look_touch(relative)
	else:
		yaw=wrapf(yaw-relative.x*.0055,-PI,PI)
		pitch=clampf(pitch-relative.y*.0055,-1.42,1.42)

func _unhandled_input(e):
	if plane.active or photo_loading: return
	if not active or overlay_open() or school.busy: return
	if e is InputEventMouseButton and winter.button(self,e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==1 and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if not ui.touch_control.enabled and not school.inside: hand_action.start(self)
	if (e is InputEventMouseMotion and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or (not ui.touch_control.enabled and e.button_mask&1))) or (e is InputEventScreenDrag and not ui.touch_control.enabled):
		yaw-=e.relative.x*.0027
		pitch=clampf(pitch-e.relative.y*.0027,-1.42,1.42)

func walk(dt):
	if seating.active: return
	if plane.pilot_fall.active:
		plane.pilot_fall.step(self,dt)
		return
	var mobile:Vector2=ui.touch_control.axes[0]
	var f=clampf(axis(KEY_W,KEY_S)-mobile.y,-1.,1.)
	var s=clampf(axis(KEY_D,KEY_A)+mobile.x,-1.,1.)
	var fast=held(KEY_SHIFT) and stance.crouch==0.
	var boost=held(KEY_CTRL)
	var direction:=Vector2(s,-f)
	var motion=(direction.normalized() if mobile==Vector2.ZERO else direction.limit_length()).rotated(-yaw)*stance.speed()
	if mall.active:
		mall.walk(self,motion,dt,fast)
		return
	if school.inside:
		school.walk(self,motion,dt,fast)
		return
	var step=motion*dt*((85 if boost else 24) if flying else (5.96 if fast else 1.94))
	if flying:
		var q:Vector2=p+step
		var next_lift:=clampf(lift+axis(KEY_SPACE,KEY_SHIFT)*dt*(35 if boost else 12),0.,Region.FLIGHT_CEILING_AGL)
		if not region.contains(q) and region.contains(p): q=p
		if not school.visible or not school.crosses(region.point(p,lift),region.point(q,next_lift)):
			p=q
			lift=next_lift
	else:
		Surface.walk(self,step,dt)

func pose(before:Vector2,dt):
	var delta=p-before
	var strides=not (mall.active and mall.ride) and not driving and not plane.active
	var distance=delta.length() if strides and delta.length()<8. else 0.
	var moving=distance>.0001
	var run=held(KEY_SHIFT) and not flying and stance.crouch==0.
	var face=atan2(-delta.x,-delta.y) if moving else yaw
	var turning=angle_difference(heading,face)
	var ease=1.-exp(-dt*10.)
	heading=lerp_angle(heading,face,ease)
	blend=lerpf(blend,1. if moving else 0.,ease)
	sprint=lerpf(sprint,1. if run else 0.,ease)
	flight_blend=move_toward(flight_blend,1. if flying else 0.,dt*3.3)
	banking=lerpf(banking,clampf(-turning*.47,-.46,.46),ease)
	if not flying: gait=fposmod(gait+distance*TAU/lerpf(lerpf(1.62,2.98,sprint),1.02,stance.crouch),TAU)
	if plane.pilot_fall.jump:
		heading=lerp_angle(heading,yaw,1.-exp(-dt*7.))
		blend=0.
	if third:
		if plane.pilot_fall.active:
			var phase:float=plane.pilot_fall.age
			Models.Person.drive(avatar,phase*2.8,0.)
			var tuck:float=clampf((-plane.pilot_fall.descending+2.)/18.,.64,.96)
			var open:float=plane.pilot_fall.inflate
			avatar.material_override.set_shader_parameter("falling",tuck*(1.-open))
			avatar.material_override.set_shader_parameter("canopy",open)
		else:
			Models.Person.drive(avatar,gait,blend,sprint,smoothstep(0.,1.,flight_blend),banking,axis(KEY_SPACE,KEY_SHIFT)*.41)
			avatar.material_override.set_shader_parameter("falling",0.)
			avatar.material_override.set_shader_parameter("canopy",0.)
	stance.pose(self,dt)

func drive(dt):
	var mobile:Vector2=ui.touch_control.axes[0]
	drivetrain.step(self,dt,clampf(axis(KEY_W,KEY_S)-mobile.y,-1.,1.),clampf(axis(KEY_A,KEY_D)-mobile.x,-1.,1.),held(KEY_SPACE),held(KEY_SHIFT))

func camera():
	var point=region.point(p,lift)
	if mall.active: point.y=mall.position.y+mall.elevation+.029
	if seating.active or seating.mix_pose>0.: point=seating.feet(self)
	sky.flakes.position=point+Vector3(0,10,0)
	sky.rain.position=point+Vector3(0,12,0)
	avatar.visible=third and not driving and not plane.active
	avatar.position=point
	avatar.rotation.y=heading
	if plane.pilot_fall.wing: plane.pilot_fall.show_canopy(self)
	if not mall.active and car.mesh and (driving or car.visible):
		car.position=region.point(car_pos,.115)
		car.visible=true
		driver.visible=driving and not cabin
		if driver.visible and driver.get_meta(&"seat",-1)!=ui.settings.model:
			driver.set_meta(&"seat",ui.settings.model)
			VehiclePack.seat(driver,ui.settings.model)
		if driving and cabin: VehiclePack.navigate(car,region,car_pos,car_yaw)
		drivetrain.pose(self)
	if plane.active: plane.camera(self);return
	cam.rotation=Vector3(pitch,yaw,0)
	var back=cam.basis.z
	cam.position=point+Vector3.UP*(stance.eye()-.41*seating.mix_pose)
	ui.dot.visible=not school.busy
	if school.inside or school.busy:
		school.camera(self)
		return
	if driving:
		road_camera.update(self,minf(get_process_delta_time(),.085))
	elif mall.active:
		if third:
			var eye=cam.position
			cam.position=mall.camera_limit(eye,eye+back*3.17+Vector3.UP*.39)
			cam.rotation.x=clampf(pitch-.16,-1.48,1.42)
			avatar.visible=cam.position.distance_to(eye)>.81
		return
	elif third:
		if plane.pilot_fall.active:
			var open:float=plane.pilot_fall.inflate
			cam.position+=back*(5.3+open*3.75)+cam.basis.x*1.02+Vector3.UP*(.62+open*1.2)
			cam.look_at(point+Vector3.UP*(.86+open*1.92))
			return
		if seating.active or seating.mix_pose>0.:
			var arm:Vector3=back*3.41+Vector3.UP*.48
			var free:float=road_camera.clearance(self,cam.position,arm,cam.basis.x)
			cam.position+=arm.normalized()*free
			avatar.visible=free>.79
			cam.rotation.x=clampf(pitch-.18,-1.47,1.42)
			return
		var t=smoothstep(0.,1.,flight_blend)
		cam.position+=back*(3.52+.28*t)+Vector3.UP*(.43+.84*t)+cam.basis.x*(1.11*t)
		cam.position+=cam.basis.x*(.96*stance.snow.z)
		cam.rotation.x=clampf(pitch-.135-.17*t,-1.48,1.42)
		cam.rotation.y+=.166*t
	cam.position.y=maxf(cam.position.y,region.altitude(Vector2(cam.position.x,cam.position.z))+.48)

func set_photo_loading(on:bool):
	if photo_loading==on: return
	photo_loading=on
	photo_count=-1
	get_viewport().disable_3d=on
	if on:
		ui.note.hide()
		ui.flight_meter.hide()
		frames.clear()
		frame_time=0
		print("EW PHOTO PREPARE 8KM")
	else:
		last_stats=0
		frame_time=0

var recording_time:=false

func _process(delta):
	var playing:bool=active and ready_ms>=0 and not ui.pause_menu.visible and not photo_loading
	if playing!=recording_time:
		recording_time=playing
		if ui.session_menu.player!=null: ui.session_menu.player.setPlaying(playing)
	ui.animate_glass(delta)
	ui.touch_control.sync()
	if not active: return
	if ui.pause_menu.visible and not online.connected and ready_ms>=0:
		frame_time=0
		return
	var dt=minf(delta,.085)
	var now=Time.get_ticks_msec()
	var automatic:bool=online.effective("light",ui.settings.light)==1
	if automatic and online.public_room and not online.world.is_empty():
		sky.clock=fposmod(online.synchronized_hour(now*.001)-delta/30.,24.)
	if automatic and sky.advance(delta,int(online.effective("weather",ui.settings.weather)),city.quality,city.radius):
		ui.set_night(sky.night)
		city.light_parameter("night",sky.night)
		city.letters.ink.set_shader_parameter("night",sky.night)
		city.district.gp_jets.set_shader_parameter("night",sky.night)
	if not mall.active:
		city.update_area(p,plane.stream_lead())
		var preload_photo:bool=city.radius==8000 and ready_ms>=0 and not online.connected and not ui.pause_menu.visible and not city.failure and (photo_loading or city.queue.size()>700)
		set_photo_loading(preload_photo)
		city.incremental=ready_ms>=0 and not photo_loading
		city.pump(9800 if photo_loading else 4200)
		school.sync(self)
		if photo_loading:
			if city.queue.is_empty() or city.failure:
				set_photo_loading(false)
				if not city.failure: print("EW PHOTO READY ",city.loaded.size())
			else:
				var percent:=roundi(100.*city.loaded.size()/maxi(1,city.loaded.size()+city.queue.size()))
				if photo_count!=percent:
					photo_count=percent
					ui.status.text="Фоторежим · 8 км · Загрузка %d%%"%percent
				return
	elif photo_loading: set_photo_loading(false)
	if ready_ms<0 and city.near_ready(p):
		safe_spawn()
		frames.clear()
		frame_time=0
		ready_ms=Time.get_ticks_msec()-started
		if mall.requested!="":
			mall.enter(self,0,mall.requested)
			mall.requested=""
		print("EW WORLD ",ready_ms," ms ",city.loaded.size()," cells")
	if ready_ms>=0 and not city.failure and not ui.guide.visible and not ui.transport_picker.visible and not ui.hud.get_node("Facade").visible:
		var before=p
		stance.update(self,dt)
		if plane.coasting: plane.tick_empty(self,dt)
		if not driving and not mall.active and car.visible: drivetrain.coast(self,dt)
		if plane.active: plane.tick(self,dt)
		elif school.busy: school.traverse(self,dt)
		else:
			yaw+=axis(KEY_LEFT,KEY_RIGHT)*dt*1.6
			pitch=clampf(pitch+axis(KEY_UP,KEY_DOWN)*dt,-1.42,1.42)
			if driving: drive(dt)
			else: walk(dt)
		car_incident.tick(self,dt)
		winter.pose(self,dt)
		pose(before,dt)
		seating.update(self,dt)
		hand_action.update(self,dt)
		if mall.active: mall.animate(dt,self)
		else: traffic.tick(p,dt)
	camera()
	contacts.update(self)
	winter.update(self,dt)
	school.hint(self,dt)
	var outdoors:bool=not school.inside and not school.busy and not mall.active and ready_ms>=0 and not plane.active
	city.green.follow(city,cam.position,outdoors and lift<30.)
	lawn.follow(city,cam.position,outdoors and sky.season<3 and lift<10.)
	ui.guide.update_path()
	ui.flight_meter.visible=(driving or plane.active) and not ui.pause_menu.visible and not ui.transport_picker.visible
	if ui.flight_meter.is_visible_in_tree():
		if plane.active:
			ui.flight_meter.sample(plane.travel_speed(),[240,1200,160][plane.selected],maxf(0.,lift))
		elif driving:
			var model:int=ui.settings.model
			var cap:float=drivetrain.TOP[model]+(13. if model==drivetrain.SPORT else 0.)
			ui.flight_meter.sample(drivetrain.velocity.length(),ceili(cap*3.6/50.)*50)
	if ui.note.visible and not plane.active and not ui.touch_control.enabled:
		ui.note.position.y=ui.hud.size.y-maxf(ui.note.size.y+16.,115. if ui.hud.size.x<545 else 92.)
		if ui.flight_meter.visible and ui.note.position.x+ui.note.size.x>ui.flight_meter.position.x:
			ui.note.position.y=minf(ui.note.position.y,ui.flight_meter.position.y-ui.note.size.y-9.)
	if driving and cabin: ui.note.hide()
	if plane.active: plane.hud(self)
	if now-last_message>6500: ui.note.hide()
	if ready_ms<0:
		ui.status.text="Подготовка улиц  ·  %d%%"%roundi(100.*city.loaded.size()/maxi(1,city.loaded.size()+city.queue.size()))
	if frame_time and now-frame_time<2000: frames.append(now-frame_time)
	frame_time=now
	if frames.size()>180: frames.pop_front()
	if ready_ms>=0 and now-last_stats>400:
		last_stats=now
		var name_="Авто" if driving else ("Полёт" if flying else "Прогулка")
		if school.busy: name_="Лестница"
		elif school.inside: name_="Коридор  ·  3 этаж" if school.in_corridor() else "Кабинет географии"
		elif seating.active: name_="Сидя  ·  E встать"
		elif seating.closest(self).is_finite() and not (drivetrain.can_board(self) or plane.can_board(self)): name_="E  сесть"
		elif plane.pilot_fall.jump: name_=("Парашют" if plane.pilot_fall.inflate>.1 else "Спуск")+"  %d м"%roundi(plane.pilot_fall.clearance)
		elif plane.active: name_=plane.NAMES[plane.selected]
		elif mall.active: name_="FORT   /   "+("Эскалатор" if mall.ride else "Этаж 0"+str(mall.level+1))
		elif not flying and not driving and lift<.5 and mall.nearby(p,9.)>=0: name_="FORT   ·   E войти"
		var geo=region.geo(p)
		ui.status.text=" СВАО   /   %s    ·    %03d° "%[name_,posmod(roundi(-rad_to_deg(yaw)),360)]
		if not mall.active and city.queue.size(): ui.status.text+="  %d/%d"%[city.loaded.size(),city.loaded.size()+city.queue.size()]
		if city.failure: ui.status.text="Ошибка данных · Обновите окружение"
		if ui.stats.visible and frames.size():
			var sorted=frames.duplicate()
			sorted.sort()
			var memory=OS.get_static_memory_usage()
			var memory_label="%.1f МиБ"%(memory/1048576.) if memory>0 else "н/д"
			ui.stats.text="FPS  %d    ·    P95  %.1f мс\n%.6f   %.6f   ·   %.1f м\nУчастки  %d    ·    Агенты  %d\nСтарт  %d мс    ·    Память  %s\nВызовы отрисовки  %d"%[Engine.get_frames_per_second(),sorted[int(.95*sorted.size())],geo.y,geo.x,cam.position.y-1.67 if mall.active else region.altitude(p)+lift,city.loaded.size(),mall.crowd.size() if mall.active else traffic.agents.size(),ready_ms,memory_label,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
			if build_revision!="": ui.stats.text+="\nВерсия  "+build_revision
			if plane.active:
				ui.stats.text+="\nТангаж  %+.1f°    ·    Над землёй  %.1f м"%[rad_to_deg(asin(clampf(-plane.attitude.z.y,-1.,1.))),lift]
				if plane.selected==1:
					ui.stats.text+="\nСкорость  %d км/ч   ·   Форсаж  %d%%"%[roundi(plane.speed*3.6),roundi(plane.boost*100.)]
				elif plane.selected==2:
					ui.stats.text+="\nСкорость  %d км/ч   ·   Вертикаль  %+.1f м/с"%[roundi(plane.travel_speed()*3.6),plane.vertical_speed]
			# Diagnostics only while the F3 overlay is open. Camera-relative
			# yaw in aircraft is deliberately separate from flight attitude.
			var debug_look:Vector2=plane.touch_look if plane.active else Vector2(yaw,pitch)
			print("EW STATS ",ui.stats.text.replace("\n"," ")," view=%.3f,%.3f"%[debug_look.x,debug_look.y])

# Same fixed view for CI and local profiling. Wall time excludes load and warm-up.
func benchmark(spot: int = 11):
	ui.atlas.choose(spot)
	ui.submit()
	for i in 500:
		await get_tree().process_frame
		if ready_ms>=0: break
	if ready_ms<0 or city.failure or city.obstacle(p):
		printerr("EW BENCH FAILED")
		if not OS.has_feature("web"): get_tree().quit(1)
		return
	for i in 30: await get_tree().process_frame
	var sample=[]
	var start=Time.get_ticks_usec()
	var last=start
	for i in 60:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		sample.append((now-last)*.001)
		last=now
	sample.sort()
	var context="headless" if DisplayServer.get_name()=="headless" else RenderingServer.get_video_adapter_name()
	var fps="n/a" if context=="headless" else "%.2f"%(60000000./(last-start))
	var route: String = {13:"korsakova",14:"khachaturyana12"}.get(spot,"metro")
	print("EW BENCH ",OS.get_name()," ",context," ",get_viewport().size," ",route," balanced frames=60 fps=",fps," p95_ms=%.2f"%sample[56]," load_ms=",ready_ms," agents=",traffic.agents.size())
	if not OS.has_feature("web"): get_tree().quit()
