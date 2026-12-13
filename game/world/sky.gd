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
	environment.fog_depth_curve=1.43
	environment.fog_light_energy=.82
	add_child(sun)
	sun.shadow_enabled=true
	sun.shadow_bias=.028
	sun.shadow_normal_bias=.94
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

var season=1
var clock=16.
var since_update=0.
var night=0.

func precipitation(weather:int,snow:int,quality:int):
	var strength=maxi(snow,1 if weather==5 else 0)
	flakes.emitting=strength>0
	flakes.amount=[1,180,480,750][strength]
	flakes.gravity=Vector3(strength*.48,-1.65,0.)
	rain.emitting=weather==3
	rain.amount=[260,480,720,1024][quality]

func advance(dt:float,weather:int,quality:int,radius:float)->bool:
	clock=fposmod(clock+dt/30.,24.)
	since_update+=dt
	if since_update<.4: return false
	since_update=0.
	apply(clock,weather,quality,radius,true)
	return true

# The hour slider is a seasonal preview, not a calendar ephemeris. The summer
# day still runs 05:12–20:12. EarthWalk axes are +X east, +Z south.
const LAT=55.86*PI/180.
const NOON=12.7
const DAY_LENGTH=[14.,15.,12.,9.5,9.5]

func solar_direction(hour:float)->Vector3:
	var half_day=DAY_LENGTH[clampi(season,0,4)]*PI/24.
	var declination=atan(-cos(half_day)/tan(LAT))
	var angle=(hour-NOON)*PI/12.
	var north=sin(declination)
	var meridian=cos(declination)*cos(angle)
	return Vector3(-cos(declination)*sin(angle),sin(LAT)*north+cos(LAT)*meridian,
		sin(LAT)*meridian-cos(LAT)*north)

func apply(hour:float,weather:int,quality:int,radius:float,automatic:=false):
	var direction=solar_direction(clock if automatic else hour)
	var h=direction.y
	# A single continuous elevation drives both horizons, street lamps and fog.
	# Do not clamp the solar disc above the skyline after sunset.
	var daylight=smoothstep(-.17,.20,h)
	var twilight=smoothstep(-.16,.002,h)*(1.-smoothstep(.025,.34,h))
	night=1.-smoothstep(-.165,.115,h)
	var w=clampi(weather,0,5)
	var cloud=[.805,.49,.23,.115,.27,.165][w]
	var sun_trans=[1.,.73,.19,.075,.09,.13][w]
	var grey=[0.,.11,.58,.72,.69,.65][w]
	var warmth=twilight*(1.-grey)
	# The illuminated horizon survives the disk; ground illumination does not.
	var blue_hour=smoothstep(-.20,-.105,h)*(1.-smoothstep(-.065,.085,h))
	var golden=(1.-smoothstep(.035,.275,h))*smoothstep(-.006,.045,h)*(1.-grey)
	var snow=[0.,0.,0.,.70,1.][clampi(season,0,4)]

	var day_h=Color("c0d5e0").lerp(Color("acbbc5"),grey)
	# Keep the anti-solar horizon and fog cool. Put the amber scattering
	# at the solar azimuth, even just after the sun has gone below ground.
	var horizon=Color("253960").lerp(day_h,daylight).lerp(Color("8794b9"),blue_hour*.49).lerp(Color("d5a7ad"),warmth*.22)
	var sunset=horizon.lerp(Color("fca266"),warmth)
	var zenith=Color("071326").lerp(Color("245fa1").lerp(Color("899da9"),grey*.78),daylight)
	zenith=zenith.lerp(Color("254574"),blue_hour*.44)
	var cloud_color=Color("29344b").lerp(Color("fffdf5").lerp(Color("8091a1"),grey*.72),daylight)
	cloud_color=cloud_color.lerp(Color("647496"),blue_hour*.42)

	# Mirror only the dim night fill. The two lobes meet at zero energy, with
	# no jump in shadow direction at dawn, dusk or the midnight wrap.
	sun.rotation=Vector3(-asin(absf(h)),atan2(direction.x,direction.z),0.)
	var direct=(.23*smoothstep(0.,.085,h)+.42*smoothstep(.02,.46,h))*(1.-snow*.19)
	var moon=.072*smoothstep(.03,.23,-h)
	sun.light_energy=direct*sun_trans+moon*(1.-grey)
	var sunlight=Color("fff1d2").lerp(Color("ff9448"),golden)
	sun.light_color=Color("a7c3ff").lerp(sunlight,smoothstep(-.03,0.,h))
	# Tame grazing-angle glints on grass and snow as long shadows fade.
	sun.light_specular=lerpf(.065,1.,smoothstep(.084,.226,absf(h)))
	sun.shadow_enabled=quality>0 and sun_trans>.12
	sun.shadow_opacity=(.14+.86*smoothstep(.012,.18,absf(h)))*(1.-grey*.55)
	sun.directional_shadow_max_distance=[0.,76.,140.,205.][quality]
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality==3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

	sky_mat.set_shader_parameter("night",night)
	sky_mat.set_shader_parameter("horizon",horizon)
	sky_mat.set_shader_parameter("sunset",sunset)
	sky_mat.set_shader_parameter("zenith",zenith)
	sky_mat.set_shader_parameter("cloud_color",cloud_color)
	sky_mat.set_shader_parameter("coverage",cloud)
	sky_mat.set_shader_parameter("warmth",warmth)
	sky_mat.set_shader_parameter("sun_dir",direction)
	sky_mat.set_shader_parameter("sun_azimuth",Vector2(direction.x,direction.z).normalized())
	sky_mat.set_shader_parameter("clear_sky",sun_trans*smoothstep(-.045,.03,h))
	# Sky bounce preserves shapes on shaded walls; do not tint it like the
	# sun-facing key. Keep night and noon brightness at their old levels.
	environment.ambient_light_color=Color("8099ce").lerp(Color("d1e1f0"),daylight).lerp(Color("a7bedc"),blue_hour*.47)
	environment.ambient_light_energy=(lerpf(.253,.416+grey*.24,daylight)+blue_hour*.026)*(1.-snow*.07)
	environment.fog_light_color=horizon
	environment.fog_depth_begin=radius*[.26,.23,.17,.10,.035,.15][w]
	environment.fog_depth_end=radius*[1.,.98,.87,.64,.27,.65][w]
