extends WorldEnvironment

var sun=DirectionalLight3D.new()
var sky_mat=ShaderMaterial.new()
var flakes=CPUParticles3D.new()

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
	apply(0,1,490)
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

var clock=0.
var since_update=0.
var night=0.

func advance(dt,quality,radius):
	clock=fmod(clock+dt,720.)
	since_update+=dt
	if since_update<.5: return false
	since_update=0.
	apply(4,quality,radius)
	return true

func apply(light,quality,radius):
	var a=light
	var b=light
	var t=0.
	var azimuth=-35.
	if light==4:
		# Day, sunset, night, dawn. Ease through keyframes in 12 real minutes.
		var phase=clock/720.
		var keys=[0,0,1,3,3,1,0]
		var times=[0.,.14,.28,.38,.62,.72,1.]
		for i in 6:
			if phase<times[i+1]:
				a=keys[i]
				b=keys[i+1]
				t=smoothstep(times[i],times[i+1],phase)
				break
		azimuth-=phase*360.
	night=lerpf(float(a==3),float(b==3),t)
	var horizons=["c1d5df","ffb278","d5dadd","253960"]
	var zeniths=["2363a4","363c72","8596a3","060e22"]
	var clouds=["fffaf2","f29569","fafbfc","283044"]
	var ambient=["cbdcec","afafdb","ebf2fd","738dcf"]
	var sunlight=["ffedcf","ffac65","fff5ef","a3c4ff"]
	var horizon=Color(horizons[a]).lerp(Color(horizons[b]),t)
	sky_mat.set_shader_parameter("horizon",horizon)
	sky_mat.set_shader_parameter("zenith",Color(zeniths[a]).lerp(Color(zeniths[b]),t))
	sky_mat.set_shader_parameter("cloud_color",Color(clouds[a]).lerp(Color(clouds[b]),t))
	sky_mat.set_shader_parameter("coverage",blend([.46,.45,.16,.58],a,b,t))
	sky_mat.set_shader_parameter("night",night)
	environment.fog_light_color=horizon
	environment.fog_depth_begin=radius*.23
	environment.fog_depth_end=radius*.91
	environment.ambient_light_color=Color(ambient[a]).lerp(Color(ambient[b]),t)
	environment.ambient_light_energy=blend([.43,.44,.67,.27],a,b,t)
	sun.rotation_degrees=Vector3(blend([-40.,-13.,-55.,-37.],a,b,t),azimuth,0)
	sun.light_color=Color(sunlight[a]).lerp(Color(sunlight[b]),t)
	sun.light_energy=blend([.61,1.04,.24,.13],a,b,t)
	sun.shadow_enabled=quality>0 and light!=2
	sun.directional_shadow_max_distance=140 if quality==2 else 76
	sky_mat.set_shader_parameter("sun_dir",sun.basis.z)
	sky_mat.set_shader_parameter("clear_sky",0. if light==2 else 1.)

func blend(values,a,b,t):
	return lerpf(values[a],values[b],t)
