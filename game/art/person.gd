extends RefCounted
## All visible parts share one surface, a texture atlas and the same GPU pose.
## See scripts/people for rig transfer, mesh reduction and asset provenance.
const ShaderBody=preload("res://art/person.gdshader")
const COUNT=8
const DRAW_NEAR=.017
const DRAW_MID=.052
static var templates:Dictionary={}
static var outfits:Dictionary={}

static func _read_actor(k:int) -> ArrayMesh:
	var file=FileAccess.open("res://art/cast/%d.ewp"%k,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="EWP2":
		push_error("Invalid actor data %d"%k)
		return null
	var atlas_bytes=file.get_32()
	var unpacked=file.get_32()
	var atlas=Image.new()
	var error=atlas.load_webp_from_buffer(file.get_buffer(atlas_bytes))
	if error!=OK:
		push_error("Invalid actor texture %d"%k)
		return null
	atlas.generate_mipmaps()
	var mat=ShaderMaterial.new()
	mat.shader=ShaderBody
	mat.set_shader_parameter(&"atlas",ImageTexture.create_from_image(atlas))
	var raw=file.get_buffer(file.get_length()-file.get_position()).decompress(unpacked,FileAccess.COMPRESSION_DEFLATE)
	var count=raw.decode_u32(0)
	var full=raw.decode_u32(4)
	var mid=raw.decode_u32(8)
	var far=raw.decode_u32(12)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var head=16
	a[Mesh.ARRAY_VERTEX]=raw.slice(head,head+count*12).to_vector3_array()
	head+=count*12
	a[Mesh.ARRAY_NORMAL]=raw.slice(head,head+count*12).to_vector3_array()
	head+=count*12
	a[Mesh.ARRAY_TEX_UV]=raw.slice(head,head+count*8).to_vector2_array()
	head+=count*8
	a[Mesh.ARRAY_TEX_UV2]=raw.slice(head,head+count*8).to_vector2_array()
	head+=count*8
	a[Mesh.ARRAY_COLOR]=raw.slice(head,head+count*16).to_color_array()
	head+=count*16
	a[Mesh.ARRAY_INDEX]=raw.slice(head,head+full*4).to_int32_array()
	head+=full*4
	var medium=raw.slice(head,head+mid*4).to_int32_array()
	head+=mid*4
	var low=raw.slice(head,head+far*4).to_int32_array()
	assert(head+far*4==raw.size())
	if k in [0,4,5]: fit_webbing(a,k)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{DRAW_NEAR:medium,DRAW_MID:low})
	mesh.surface_set_material(0,mat)
	mesh.custom_aabb=AABB(Vector3(-.76,-.18,-1.56),Vector3(1.52,2.53,3.12))
	return mesh

# Cross-sections sampled on the baked coat at shoulder, chest and waist.
# Fit only the accessory island, before the shared LODs are created. Keep
# the metal sliders on the same webbing, and the bag face flat on the coat.
static func fit_webbing(a:Array,k:int):
	var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var anchors:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var frame:=Basis(Vector3.RIGHT,-.049)
	var center:=Vector3(0.,1.185,.20)
	for i in verts.size():
		if uv[i].x<7.: continue
		var p:=verts[i]
		if p.y>1.58: continue # Eyewear
		if k==0:
			# Rigid pack resting on the coat (14.4 cm at the lumbar seam,
			# 13.6 cm at the shoulder blades). Only the straps interpolate.
			var load_weight:=smoothstep(.014,.096,p.z)
			anchors[i].x=4.+load_weight
			var loaded:=center+frame*(p-center)+Vector3(0.,.022,.028)
			normals[i]=normals[i].lerp(frame*normals[i],load_weight).normalized()
			var shoulder:=smoothstep(1.432,1.499,p.y)
			p.y+=shoulder*.032*(1.-smoothstep(.039,.135,absf(p.z)))
			if p.z<-.049:
				var chest:=smoothstep(1.12,1.23,p.y)*(1.-smoothstep(1.318,1.435,p.y))
				p.z+=chest*(.011+.011*smoothstep(1.25,1.318,p.y))-.009*shoulder
				p.x*=1.-.041*chest
			if p.y<1.17: p.x*=.979
			p=p.lerp(loaded,load_weight)
		else:
			# Different jackets on both shoulder-bag variants.
			p.y+=.045*smoothstep(1.422,1.481,p.y)
			p.z+=smoothstep(.043,.132,p.z)*(.027 if k==4 else .013)
			if p.z<-.08: p.z+=(.009 if k==4 else .024)*(1.-smoothstep(1.34,1.433,p.y))
		verts[i]=p
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV2]=anchors

func build(color:Color,variant:int,_player:bool) -> ArrayMesh:
	var k=posmod(variant,COUNT)
	if not templates.has(k): templates[k]=_read_actor(k)
	# Keep geometry and texture shared across the crowds, FORT and online peers.
	var mesh:ArrayMesh=templates[k]
	var key=StringName(("%d_"%k)+color.to_html(false))
	if outfits.has(key): return outfits[key]
	var style=mesh if not mesh.has_meta("styled") else mesh.duplicate()
	mesh.set_meta("styled",true)
	var mat=mesh.surface_get_material(0).duplicate()
	mat.set_shader_parameter(&"dye",Vector3(color.r,color.g,color.b))
	mat.set_shader_parameter(&"style",float(k))
	style.surface_set_material(0,mat)
	outfits[key]=style
	return style

static func drive(body,phase,amount,run=0.,flight=0.,bank=0.,climb=0.):
	if not body.material_override:
		body.material_override=body.mesh.surface_get_material(0).duplicate()
	body.material_override.set_shader_parameter("motion",Vector4(phase,amount,run,flight))
	if flight>0.:
		body.material_override.set_shader_parameter("lean",bank)
		body.material_override.set_shader_parameter("climb",climb)
