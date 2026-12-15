extends RefCounted

const OPAQUE_CITY:=preload("res://art/city.gdshader")

const FIXTURE_SHADER=preload("res://art/fort_glass.gdshader")
var fixtures_only:=true
var st := SurfaceTool.new()
var count := 0
var kind := Vector2(4,0)
var tint := Color.WHITE
var stride := 0.
const Support=preload("res://world/walk_surface.gd")
var support:Support
var seats:=PackedVector4Array()
var paving # Only set for near buildings with handmade school/chapel aprons.

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

# SurfaceTool retains these attributes until changed. Set them once per
# flat face, not 3–4 times, preserving vertex order and hard edges.
func face(n:Vector3):
	if fixtures_only and (stride!=0. or not (kind.x>=4. and kind.x<=7. or kind.x==9. or kind.x==11.)):
		fixtures_only=false
	st.set_normal(n)
	st.set_tangent(Plane(Vector3.RIGHT if absf(n.x)<.98 else Vector3.FORWARD,1))
	st.set_color(tint)
	st.set_uv2(kind if stride==0 else Vector2(13,stride))

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,u:=Vector2.ZERO,v:=Vector2.ONE):
	if n.y==1. and paving!=null and (kind.x==1. or kind.x==10.):
		var x=Vector2(b.x-a.x,b.z-a.z)
		var z=Vector2(d.x-a.x,d.z-a.z)
		paving.append([Vector2(a.x+c.x,a.z+c.z)*.5,Vector2(x.length(),z.length())*.5,-x.angle()])
	if support and n.y>=Support.MIN_SLOPE and kind.x!=3. and (b-a).cross(d-a).length_squared()>.000625:
		support.faces.append(a)
		support.faces.append(b)
		support.faces.append(c)
		support.faces.append(a)
		support.faces.append(c)
		support.faces.append(d)
	face(n)
	st.set_uv(u)
	st.add_vertex(a)
	st.set_uv(Vector2(v.x,u.y))
	st.add_vertex(b)
	st.set_uv(v)
	st.add_vertex(c)
	st.set_uv(Vector2(u.x,v.y))
	st.add_vertex(d)
	st.add_index(count)
	st.add_index(count+1)
	st.add_index(count+2)
	st.add_index(count)
	st.add_index(count+2)
	st.add_index(count+3)
	count+=4

func tri(a:Vector3,b:Vector3,c:Vector3):
	var normal:=(c-a).cross(b-a).normalized()
	# Data triangles and hand-built roof fans use both windings.
	if support and absf(normal.y)>=Support.MIN_SLOPE and kind.x!=3.:
		support.faces.append(a)
		support.faces.append(b)
		support.faces.append(c)
	face(normal)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(a)
	st.set_uv(Vector2.RIGHT)
	st.add_vertex(b)
	st.set_uv(Vector2.ONE)
	st.add_vertex(c)
	st.add_index(count)
	st.add_index(count+1)
	st.add_index(count+2)
	count+=3

func box(p:Vector3,size:Vector3,col:Color,yaw:=0.0,lit:=false):
	tint = col
	kind = Vector2(5 if lit else 4,0)
	var x := Vector3.RIGHT.rotated(Vector3.UP,yaw)*size.x*.5
	var z := Vector3.BACK.rotated(Vector3.UP,yaw)*size.z*.5
	var y := Vector3.UP*size.y*.5
	var a:=p-x-z
	var b:=p+x-z
	var c:=p+x+z
	var d:=p-x+z
	quad(a-y,b-y,b+y,a+y,-z.normalized())
	quad(b-y,c-y,c+y,b+y,x.normalized())
	quad(c-y,d-y,d+y,c+y,z.normalized())
	quad(d-y,a-y,a+y,d+y,-x.normalized())
	quad(a+y,b+y,c+y,d+y,Vector3.UP)
	quad(d-y,c-y,b-y,a-y,Vector3.DOWN)

# Cushion centre in the same coordinates as the authored furniture.
# Forward is local -Z. A row marker has no rendering or physics instances.
func seat_line(cushion:Vector3,yaw:float,places:=1,gap:=.687):
	var step:=Vector3.RIGHT.rotated(Vector3.UP,yaw)*gap
	for i in places:
		var p:=cushion+step*(i-(places-1)*.5)
		seats.append(Vector4(p.x,p.y,p.z,yaw))

func mesh(mat):
	if not count: return null
	if fixtures_only and mat and mat.has_meta(&"fixture_variant"):
		mat=mat.get_meta(&"fixture_variant")
	st.set_material(mat)
	return st.commit()

# GLES can now share its default depth program for the opaque city.
# Keep the old shader's two-sided shadow culling when it does.
static func preserve_shadow_sides(node:GeometryInstance3D,mat:Material):
	if mat is ShaderMaterial and (mat.shader==OPAQUE_CITY or mat.shader==FIXTURE_SHADER):
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func attach(parent,mat):
	if not count: return null
	var node = MeshInstance3D.new()
	node.mesh = mesh(mat)
	preserve_shadow_sides(node,mat)
	parent.add_child(node)
	return node
