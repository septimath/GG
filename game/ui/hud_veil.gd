extends RefCounted
## Small vertex-colour fades for vector HUD text and scales over bright scenery.
## The mesh is shared; there is no screen read, blur, shader, or backing box.
const SHADE=Color("132123")
const SIDES=24
const STOPS=[Vector2(.40,1.),Vector2(.62,.85),Vector2(.82,.35),Vector2(1.,0.)]
static var geometry:ArrayMesh

static func draw(layer:CanvasItem,center:Vector2,radii:Vector2,opacity:float):
	if geometry==null: geometry=make_mesh()
	var transform:=Transform2D(Vector2(radii.x,0.),Vector2(0.,radii.y),center)
	layer.draw_mesh(geometry,null,transform,Color(1.,1.,1.,opacity))

static func make_mesh()->ArrayMesh:
	var points:=PackedVector2Array([Vector2.ZERO])
	var colors:=PackedColorArray([SHADE])
	var indices:=PackedInt32Array()
	for ring in STOPS.size():
		var stop:Vector2=STOPS[ring]
		var tint:=Color(SHADE,stop.y)
		var start:=1+ring*SIDES
		for i in SIDES:
			points.push_back(Vector2.from_angle(TAU*i/SIDES)*stop.x)
			colors.push_back(tint)
			var a:=start+i
			var b:=start+(i+1)%SIDES
			if ring==0:
				indices.append_array(PackedInt32Array([0,a,b]))
			else:
				indices.append_array(PackedInt32Array([a-SIDES,a,b,b,b-SIDES,a-SIDES]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh
