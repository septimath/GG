# Disposable copy only. Keep normal physics, animation, streaming and draw settings.
# Reset the starting pose before each step, to replay the same path over different
# driving controllers. This measures frames, it is not a handling test.
var _bench_route := ""
var _bench_frame := -1
var _bench_origin := Vector2.ZERO
var _bench_dir := Vector2.ZERO
var _bench_pass := 0
var _bench_results := []
var _bench_warm := 0
var _bench_last := 0
var _bench_stage := 0
var _bench_full := 0
var _bench_cold := []
var _bench_diag := ""
var _bench_cpu := 0
var _bench_stream := 0
var _bench_actor := 0
var _bench_before := 0

func _bench_begin(route:String):
	var words:=route.split("/")
	_bench_route=words[0]
	if words.size()>1: _bench_diag=words[1]
	match _bench_route:
		"walk":
			ui.atlas.choose(9)
			ui.submit()
			_bench_origin=p+Vector2(4.36,2.45)
			_bench_dir=Vector2.UP.rotated(-yaw)
			third=true
		"fort":
			_bench_dir=Vector2(1.,.578).normalized()
			_bench_origin=Vector2(-1135.63,548.31)+Vector2(-_bench_dir.y,_bench_dir.x)*2.05
			enter(_bench_origin)
			ui.settings.model=0
			VehiclePack.mount(car,ui.paint.color,0)
			car_pos=p
			car_yaw=atan2(-_bench_dir.x,-_bench_dir.y)
			yaw=car_yaw
			pitch=-.21
			driving=true
			car.show()
			sound()
		"jet":
			_bench_dir=Vector2(1.,-.526).normalized()
			_bench_origin=Vector2(-1980.,1188.)
			enter(_bench_origin)
			ui.settings.aircraft=1
			plane.selected=1
			plane.find_launch(self,p)
			plane.board(self,false)
			plane.grounded=false
			plane.throttle=1.
			plane.speed=180.
			plane.orbit=0.
			yaw=atan2(-_bench_dir.x,-_bench_dir.y)
			plane.attitude=Basis(Vector3.UP,yaw)
			plane.chase=plane.attitude
			lift=155.
			plane.position=region.point(p,lift)
		_:
			printerr("TRACE FAILURE route ",_bench_route)
			return
	heading=yaw
	camera()
	last_message=-10000
	_bench_last=Time.get_ticks_usec()
	print("TRACE START ",_bench_route," ",p," ",_bench_diag)

func _bench_step():
	_bench_before=Time.get_ticks_usec()
	if _bench_route=="" or _bench_stage==3: return
	var interval:=(_bench_before-_bench_last)*.001
	_bench_last=_bench_before
	if city.failure or (_bench_route=="jet" and not plane.active):
		printerr("TRACE FAILURE interrupted route")
		_bench_stage=3
		return
	var info := [interval,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		city.queue.size(),traffic.agents.size(),city.loaded.size(),_bench_cpu,_bench_stream,_bench_actor]
	if _bench_stage==0:
		_bench_cold.append(info)
		if ready_ms>=0 and city.queue.is_empty():
			_bench_full=Time.get_ticks_msec()-started
			_bench_stage=1
			print("TRACE COLD ",ready_ms," ",_bench_full)
	elif _bench_stage==1:
		_bench_warm+=1
		if _bench_warm==20:
			if _bench_diag=="nohud": ui.hud.hide()
			if _bench_diag=="noshadow": sky.sun.shadow_enabled=false
			if _bench_diag=="noleaves":
				for child in city.get_children():
					if child is MultiMeshInstance3D and child.multimesh.mesh.surface_get_material(0)==city.leaves:
						child.hide()
				for e in city.loaded.values():
					for child in e.node.get_children():
						if child is MultiMeshInstance3D and child.multimesh.mesh.surface_get_material(0)==city.leaves:
							child.hide()
		if _bench_warm>=100 and traffic.agents.size()>=50:
			_bench_stage=2
			_bench_frame=0
			print("TRACE WARM ",cam.transform)
	elif _bench_stage==2:
		_bench_results.append(info)
		_bench_frame+=1
		if _bench_frame==240:
			_bench_stage=3
			print("TRACE FIRST " if _bench_pass==0 else "TRACE DATA ",JSON.stringify({"route":_bench_route,"diag":_bench_diag,"settings":ui.settings,
				"viewport":str(get_viewport().size),"scale":get_viewport().scaling_3d_scale,
				"point":str(p),"origin":str(_bench_origin),"camera":str(cam.transform),"ready_ms":ready_ms,
				"full_ms":_bench_full,"cold":_bench_cold,"frames":_bench_results,"engine_bytes":OS.get_static_memory_usage()}))
			set_process(false)
			if _bench_pass==0: _bench_again.call_deferred()
			return
	var tick:=maxi(0,_bench_frame)
	match _bench_route:
		"walk":
			# The walking input drives the existing gait and walk code.
			p=_bench_origin+_bench_dir*(float(tick)*1.94/30.)
			ui.touch_control.axes[0]=Vector2.UP if _bench_frame>=0 else Vector2.ZERO
		"fort":
			p=_bench_origin+_bench_dir*(float(tick)*.7)
			car_pos=p
			car_yaw=atan2(-_bench_dir.x,-_bench_dir.y)
			yaw=car_yaw
			speed=21. if _bench_frame>=0 else 0.
			drivetrain.velocity=_bench_dir*speed
		"jet":
			p=_bench_origin+_bench_dir*(tick*6.)
			lift=155.
			plane.speed=180.
			plane.throttle=1.
			plane.attitude=Basis(Vector3.UP,atan2(-_bench_dir.x,-_bench_dir.y))
			plane.position=region.point(p,lift)
			plane.chase=plane.attitude
			plane.rates=Vector3.ZERO
			plane.vertical_speed=0.
			plane.boost=0.
	_bench_cpu=Time.get_ticks_usec()
	_bench_stream=0
	_bench_actor=0

func _bench_end():
	if _bench_route=="" or _bench_stage==3: return
	# A fixed path and camera also exercise streaming on precisely the same frames.
	var tick:=maxi(0,_bench_frame)
	if _bench_route=="fort":
		car_pos=_bench_origin+_bench_dir*(float(tick)*.7)
		p=car_pos
		car.position=region.point(p,contacts.ground(self,p))
		cam.rotation=Vector3(-.21,atan2(-_bench_dir.x,-_bench_dir.y),0.)
		cam.position=region.point(p,2.62)+cam.basis.z*7.3
	elif _bench_route=="walk":
		p=_bench_origin+_bench_dir*(float(tick)*1.94/30.)
		cam.rotation=Vector3(.085-.135,-.512,0.)
		cam.position=region.point(p,2.10)+Basis.from_euler(Vector3(.085,-.512,0.)).z*3.52
	elif _bench_route=="jet":
		p=_bench_origin+_bench_dir*(tick*6.)
		plane.position=region.point(p,155.)
		plane.chase=Basis(Vector3.UP,atan2(-_bench_dir.x,-_bench_dir.y))
		plane.camera(self)
	_bench_cpu=Time.get_ticks_usec()-_bench_cpu

# Keep the same WebGL context so program compilation on first visibility is
# reported separately. Reset the scene, RNG and route, including the cell queue.
func _bench_again():
	var next:=_bench_route+("/"+_bench_diag if _bench_diag!="" else "")
	_bench_route=""
	_bench_pass=1
	active=false
	map_paused=true
	discard_walk()
	await get_tree().process_frame
	traffic.rng.seed=1252558
	traffic.phase=0.
	traffic.frame=0
	traffic.last_cells=-1
	_bench_results.clear()
	_bench_cold.clear()
	_bench_frame=-1
	_bench_warm=0
	_bench_stage=0
	_bench_stream=0
	_bench_actor=0
	_bench_cpu=0
	gait=0.
	sprint=0.
	banking=0.
	_bench_begin(next)
	set_process(true)
