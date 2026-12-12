extends WorldEnvironment

var sun=DirectionalLight3D.new()
var sky_mat=ShaderMaterial.new()
var flakes=CPUParticles3D.new()
var rain=CPUParticles3D.new()

func _ready():
	environment=Environment.new()
	environment.background_mode=Environment.BG_SKY
	environment.sky=Sky.new()
	environment.sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky_mat.shader=preload("res://art/clouds.gdshader")
	sky_mat.set_shader_parameter("field",preload("res://world/region.gd").new().texture("cloud"))
	environment.sky.sky_material=sky_mat
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_sky_contribution=0.
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure=.90
	environment.fog_enabled=true
	environment.fog_sky_affect=0.
	environment.fog_mode=Environment.FOG_MODE_DEPTH
	environment.fog_depth_curve=1.75
	environment.fog_light_energy=.82
	add_child(sun)
	sun.shadow_enabled=true
	sun.shadow_bias=.045
	sun.shadow_normal_bias=1.35
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=95
	apply(16.,1,1,1000.)
	flakes.emitting=false
	flakes.amount=750
	flakes.lifetime=5
	flakes.preprocess=4
	flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents=Vector3(12,2,12)
	flakes.gravity=Vector3(.12,-1.7,.05)
	flakes.mesh=BoxMesh.new()
	flakes.mesh.size=Vector3(.037,.056,.037)
	add_child(flakes)
	rain.emitting=false
	rain.amount=480
	rain.lifetime=.55
	rain.preprocess=.55
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(20,1,20)
	rain.direction=Vector3(.17,-1,0)
	rain.spread=5.
	rain.initial_velocity_min=26.
	rain.initial_velocity_max=36.
	rain.gravity=Vector3.ZERO
	rain.mesh=BoxMesh.new()
	rain.mesh.size=Vector3(.017,.63,.017)
	var drops=StandardMaterial3D.new()
	drops.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	drops.albedo_color=Color("acc8dc")
	rain.mesh.material=drops
	add_child(rain)

var clock=16.
var since_update=0.
var night=0.

func precipitation(weather:int,snow:int,quality:int):
	var strength=maxi(snow,1 if weather==5 else 0)
	flakes.emitting=strength>0
	flakes.amount=[1,180,480,750][strength]
	flakes.gravity=Vector3(strength*.48,-1.65,0.)
	rain.emitting=weather==3
	rain.amount=[260,480,720][quality]

func advance(dt:float,weather:int,quality:int,radius:float)->bool:
	clock=fposmod(clock+dt/30.,24.)
	since_update+=dt
	if since_update<.4: return false
	since_update=0.
	apply(clock,weather,quality,radius,true)
	return true

func apply(hour:float,weather:int,quality:int,radius:float,automatic:=false):
	var time=clock if automatic else hour
	# Seasonal dates are deliberately not inferred from the real world. This is
	# a summer-style 24-hour preview with twilight around 05:00 and 20:00.
	var solar=sin((time-5.2)*PI/15.0) if time>=5.2 and time<=20.2 else -1.
	var sun_up=smoothstep(-.07,.20,solar)
	var twilight=(1.-smoothstep(.15,.55,solar))*maxf(
		1.-smoothstep(.18,1.8,absf(time-5.4)), 1.-smoothstep(.18,1.8,absf(time-19.85)))
	night=1.-clampf(sun_up+twilight*.72,0.,1.)
	var clamp_weather=int(clampi(weather,0,5))
	var cloud=[.76,.46,.20,.10,.27,.15][clamp_weather]
	var sun_trans=[1.,.73,.19,.075,.09,.13][clamp_weather]
	var grey=[0.,.11,.58,.72,.69,.65][clamp_weather]
	var day_h=Color("c0d5e0").lerp(Color("acbbc5"),grey)
	var horizon=Color("253960").lerp(day_h,1.-night).lerp(Color("ec9f6b"),twilight*.73*(1.-grey*.63))
	var zenith=Color("071326").lerp(Color("2866a2"),1.-night).lerp(Color("899da9"),grey*(1.-night)*.78)
	var cloud_color=Color("29344b").lerp(Color("fffdf5").lerp(Color("8091a1"),grey*.72),1.-night)
	cloud_color=cloud_color.lerp(Color("ebac8a"),twilight*.48*(1.-grey))
	sun.rotation_degrees=Vector3(-maxf(2.4,8.+solar*45.) if night<.78 else -29.,-27.-(time-16.)*11.,0.)
	sun.light_energy=lerpf(.096, .82*sun_trans,sun_up)+twilight*.27*sun_trans
	sun.light_color=Color("a7c3ff").lerp(Color("fff1d2"),1.-night).lerp(Color("ffb578"),twilight*.75)
	sun.shadow_enabled=quality>0 and sun_trans>.12
	sun.directional_shadow_max_distance=140 if quality==2 else 76
	sky_mat.set_shader_parameter("horizon",horizon)
	sky_mat.set_shader_parameter("zenith",zenith)
	sky_mat.set_shader_parameter("cloud_color",cloud_color)
	sky_mat.set_shader_parameter("coverage",cloud)
	sky_mat.set_shader_parameter("night",night)
	sky_mat.set_shader_parameter("sun_dir",sun.basis.z)
	sky_mat.set_shader_parameter("clear_sky",sun_trans)
	environment.ambient_light_color=Color("7d93c7").lerp(Color("dbe7ee"),1.-night)
	environment.ambient_light_energy=lerpf(.26,.45+grey*.23,1.-night)
	environment.fog_light_color=horizon
	environment.fog_depth_begin=radius*[.26,.23,.17,.10,.035,.15][clamp_weather]
	environment.fog_depth_end=radius*[.95,.91,.80,.62,.27,.65][clamp_weather]
