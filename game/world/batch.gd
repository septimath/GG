extends RefCounted

var st = SurfaceTool.new()
var count = 0
var kind = Vector2(4,0)
var tint = Color.WHITE
var stride = 0.
var paving # Only set for near buildings with handmade school/chapel aprons.

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func vertex(p,n,uv):
	st.set_normal(n)
	st.set_tangent(Plane(Vector3.RIGHT if abs(n.x)<.98 else Vector3.FORWARD,1))
	st.set_color(tint)
	st.set_uv(uv)
	st.set_uv2(kind if stride==0 else Vector2(13,stride))
	st.add_vertex(p)
	count+=1

func quad(a,b,c,d,n,u=Vector2.ZERO,v=Vector2.ONE):
	if n.y==1. and paving!=null and (kind.x==1. or kind.x==10.):
		var x=Vector2(b.x-a.x,b.z-a.z)
		var z=Vector2(d.x-a.x,d.z-a.z)
		paving.append([Vector2(a.x+c.x,a.z+c.z)*.5,Vector2(x.length(),z.length())*.5,-x.angle()])
	vertex(a,n,u)
	vertex(b,n,Vector2(v.x,u.y))
	vertex(c,n,v)
	vertex(d,n,Vector2(u.x,v.y))
	for i in [0,1,2,0,2,3]: st.add_index(count-4+i)

func tri(a,b,c):
	var n = (c-a).cross(b-a).normalized()
	vertex(a,n,Vector2.ZERO)
	vertex(b,n,Vector2.RIGHT)
	vertex(c,n,Vector2.ONE)
	for i in 3: st.add_index(count-3+i)

func box(p,size,col,yaw=0.0,lit=false):
	tint = col
	kind = Vector2(5 if lit else 4,0)
	var x = Vector3.RIGHT.rotated(Vector3.UP,yaw)*size.x*.5
	var z = Vector3.BACK.rotated(Vector3.UP,yaw)*size.z*.5
	var y = Vector3.UP*size.y*.5
	var a=p-x-z
	var b=p+x-z
	var c=p+x+z
	var d=p-x+z
	quad(a-y,b-y,b+y,a+y,-z.normalized())
	quad(b-y,c-y,c+y,b+y,x.normalized())
	quad(c-y,d-y,d+y,c+y,z.normalized())
	quad(d-y,a-y,a+y,d+y,-x.normalized())
	quad(a+y,b+y,c+y,d+y,Vector3.UP)
	quad(d-y,c-y,b-y,a-y,Vector3.DOWN)

func mesh(mat):
	if not count: return null
	st.set_material(mat)
	return st.commit()

func attach(parent,mat):
	if not count: return null
	var node = MeshInstance3D.new()
	node.mesh = mesh(mat)
	parent.add_child(node)
	return node
