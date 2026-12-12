extends RefCounted
## Low-rise fallback, not an address-level survey. Retains the mapped roof
## outline, heights and collision rings. Address-matched meshes run first.

const BOUNDARY = "res://world/otradnoye_boundary.json"
const SHORT_EDGE = 2.8
const SURFACE = 17
const SERVICE = 0
const WINDOWS = 1
const WIDER_WINDOWS = 2
const ROOF = 3

var outline := PackedVector2Array()
var limits := Rect2()

func setup(region):
	var raw = JSON.parse_string(FileAccess.get_file_as_string(BOUNDARY))
	if not raw or not raw.has("geometry") or raw.geometry.type != "Polygon": return
	for coord in raw.geometry.coordinates[0]:
		outline.append(region.project(coord[0], coord[1]))
	if not outline.is_empty():
		limits = Rect2(outline[0], Vector2.ZERO)
		for p in outline: limits = limits.expand(p)

func eligible(points: PackedVector2Array, h: float, lower: float, ring_count: int) -> bool:
	if outline.is_empty() or h < 2.35 or h > 7.4 or lower > .01 or ring_count != 1 or points.size() < 3: return false
	var center := Vector2.ZERO
	for point in points: center += point
	center /= points.size()
	return limits.has_point(center) and Geometry2D.is_point_in_polygon(center, outline)

static func face_pattern(width: float, h: float, facing: bool) -> int:
	if width < SHORT_EDGE or h < 2.75: return SERVICE
	return WIDER_WINDOWS if facing and width >= 8. and h >= 3.2 else WINDOWS

# Pack the quarter-metre top into the surface selector without another
# vertex attribute or draw pass. The low four bits retain the material pattern.
static func wall_style(style:int,h:float)->float:
	return float(16*roundi(h*4.)+style)

static func facade(batch, a: Vector3, d: Vector3, up: Vector3, normal: Vector3,
		p: Vector2, q: Vector2, ring: PackedVector2Array, base: float, h: float,
		tint: Color, long_face: bool) -> void:
	var width := p.distance_to(q)
	if width < .12: return
	var outward := normal
	if Geometry2D.is_point_in_polygon((p+q)*.5+Vector2(normal.x,normal.z)*.14,ring):
		outward = -normal
	var style := face_pattern(width, h, long_face)
	var bays := maxi(1, roundi(width / (2.65 if style==WIDER_WINDOWS else 3.0)))
	# UV.x covers the actual face with a whole number of bays: clipped corners
	# never inherit a window, and the final pane never gets sliced by a seam.
	batch.tint = tint
	batch.kind = Vector2(SURFACE, wall_style(style,h))
	batch.quad(a,d,d+up,a+up,normal,Vector2(0.,a.y-base),Vector2(bays,h))
	if width < .55: return
	# A narrow raised parapet with real thickness, following the original
	# outline. A strip, not another coplanar face on top of the roof.
	var start := a + up
	var end := d + up
	var lip := outward * .085
	var inner := outward * -.053
	var rim := Vector3.UP * .123
	batch.tint = tint.darkened(.24)
	batch.kind = Vector2(4,0)
	batch.quad(start+lip,end+lip,end+lip+rim,start+lip+rim,outward)
	batch.quad(start+lip+rim,end+lip+rim,end+inner+rim,start+inner+rim,Vector3.UP)
	batch.quad(end+inner,start+inner,start+inner+rim,end+inner+rim,-outward)
