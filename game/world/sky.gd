extends WorldEnvironment

var sun=DirectionalLight3D.new()
var sky_mat=ProceduralSkyMaterial.new()
var flakes=CPUParticles3D.new()

func _ready():
	environment=Environment.new()
	environment.background_mode=Environment.BG_SKY
	environment.sky=Sky.new()
	environment.sky.sky_material=sky_mat
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_sky_contribution=0.
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure=1.1
	environment.fog_enabled=true
	environment.fog_mode=Environment.FOG_MODE_DEPTH
	environment.fog_depth_curve=1.75
	environment.fog_light_energy=1.05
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

func apply(light,quality,radius):
	sky_mat.sky_top_color=Color(["387cbd","46518e","8394a0","081029"][light])
	var horizon=Color(["cee5ee","ffb278","d5dadd","253960"][light])
	sky_mat.sky_horizon_color=horizon
	sky_mat.ground_horizon_color=horizon
	sky_mat.ground_bottom_color=horizon.darkened(.24)
	sky_mat.sky_curve=.22
	environment.fog_light_color=horizon
	environment.fog_depth_begin=radius*.23
	environment.fog_depth_end=radius*.91
	environment.ambient_light_color=Color(["cbdcec","afafdb","ebf2fd","738dcf"][light])
	environment.ambient_light_energy=[.76,.67,.92,.32][light]
	sun.rotation_degrees=Vector3([-40,-13,-55,-37][light],-35,0)
	sun.light_color=Color(["ffedcf","ffac65","fff5ef","a3c4ff"][light])
	sun.light_energy=[1.36,1.61,.39,.16][light]
	sun.shadow_enabled=quality>0 and light!=2
	sun.directional_shadow_max_distance=140 if quality==2 else 76
