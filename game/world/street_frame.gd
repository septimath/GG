extends RefCounted
## Local X goes to the right when viewed from the street. Positive Z
## projects out of the front wall. Share a tile's batches and glyph atlas.
const Models = preload("res://art/models.gd")
var b
var letters
var origin: Vector3
var right: Vector3
var normal: Vector3
var yaw: float

func _init(batch, center := Vector3.ZERO, angle := 0., lettering = null):
	b = batch
	letters = lettering
	origin = center
	yaw = angle
	right = Vector3(cos(yaw), 0., -sin(yaw))
	normal = Vector3(sin(yaw), 0., cos(yaw))

func at(x: float, y: float, z: float) -> Vector3:
	return origin + right*x + Vector3.UP*y + normal*z

func box(x, y, z, w, h, depth, color: Color, lit := false):
	b.box(at(x, y, z), Vector3(w, h, depth), color, yaw, lit)

func panel(x, y, z, w, h, color: Color, kind := 4, style := 0., uv := Vector2.ONE):
	var p := at(x, y, z)
	var a := right * float(w) * .5
	var v := Vector3.UP * float(h) * .5
	b.kind = Vector2(kind, style)
	b.tint = color
	b.quad(p+a-v, p-a-v, p-a+v, p+a+v, normal, Vector2.ZERO, uv)

func disc(x, y, z, r, color: Color, segments := 20):
	var p := at(x, y, z)
	b.kind = Vector2(4, 0)
	b.tint = color
	var a: Vector3 = p + right*r
	for i in range(1, segments+1):
		var u := TAU*i/segments
		var q: Vector3 = p + (right*cos(u)+Vector3.UP*sin(u))*r
		b.tri(p, q, a)
		a = q

func bar(x, y, u, v, z, r, color: Color):
	var side := Vector2(y-v, u-x).normalized() * float(r) * .5
	var dx := right*side.x + Vector3.UP*side.y
	var a := at(x, y, z)
	var d := at(u, v, z)
	b.kind = Vector2(4, 0)
	b.tint = color
	b.quad(a-dx, d-dx, d+dx, a+dx, normal)

func tube(a: Vector3, d: Vector3, r: float, color: Color):
	Models.limb(b, at(a.x,a.y,a.z), at(d.x,d.y,d.z), r, r, color)

func word(x, y, z, text: String, height, width, color := Color.WHITE):
	if letters: letters.line(at(x,y,z), yaw, text, height, width, color)

func plate(x, y, z, number: String, street := ""):
	if number.is_empty(): return
	var w := clampf(.135 * number.length() + .18, .41, 1.18)
	var blue := Color("194c9c")
	box(x, y, z, w+.05, .493, .055, Color("eeeeea"))
	panel(x, y, z+.035, w, .449, blue)
	word(x, y+.018, z+.051, number, .255, w-.067)
	if not street.is_empty():
		var nameplate := clampf(street.length()*.083, 1.1, 2.34)
		var left: float = x-w*.5-nameplate*.5-.077
		box(left, y, z, nameplate+.045, .36, .055, Color("eeeeea"))
		panel(left, y, z+.035, nameplate, .314, blue)
		word(left, y+.008, z+.051, street.to_upper(), .132, nameplate-.075)
