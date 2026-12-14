extends RefCounted
## Local façade study for the mapped apartment blocks around Rimskogo-Korsakova 11.
## World x/z and height are selective: nearby schools, garages and warehouses keep their existing meshes.

const ESTATE = Rect2(-1368, -713, 390, 272)
const EAST = Vector2(-1045, -603)
const WEST = Vector2(-1308, -563)
const SOUTH = Vector2(-1240, -463)

static func center(points: PackedVector2Array) -> Vector2:
	var c = Vector2.ZERO
	for p in points: c += p
	return c / maxf(points.size(), 1)

static func palette(points: PackedVector2Array, height: float) -> int:
	var c = center(points)
	if height < 40 or not ESTATE.has_point(c): return -1
	if c.y > -500: return 2
	return 0 if c.x < -1210 else 1

static func datum(style: int) -> Vector2:
	return [WEST, EAST, SOUTH][style]

static func remove_overlays(polys: Array) -> Array:
	# The building and building:part layers occasionally carry the same ring at
	# different heights. Suppress only coordinate-matched rings, never a true annex.
	var candidates: Array = []
	for i in polys.size():
		var p = polys[i]
		if p[0] <= 0 or p[1] > 0 or p[3].size() != 1: continue
		var pts := PackedVector2Array()
		for j in range(0, p[4].size(), 2): pts.append(Vector2(p[4][j], p[4][j + 1]))
		if ESTATE.has_point(center(pts)): candidates.append([i, pts])
	if candidates.size() < 2: return polys
	var hidden: Dictionary = {}
	for lower in candidates:
		for upper in candidates:
			if polys[upper[0]][0] < 40 or polys[lower[0]][0] >= polys[upper[0]][0]: continue
			if same_ring(lower[1], upper[1]): hidden[lower[0]] = true
	if hidden.is_empty(): return polys
	var output: Array = []
	for i in polys.size():
		if not hidden.has(i): output.append(polys[i])
	return output

static func same_ring(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size(): return false
	for p in a:
		var found = false
		for q in b:
			if p.distance_squared_to(q) < .04:
				found = true
				break
		if not found: return false
	return true

static func facade(batch, p: Vector3, q: Vector3, normal: Vector3, up: Vector3,
		base: float, style: int, tint: Color, ring: PackedVector2Array, region, distant:=false) -> void:
	var origin := datum(style)
	var tangent := (q - p).normalized()
	# Canonical east/south UV orientation keeps the step pattern aligned across tile cuts.
	if tangent.x < -.1 or (absf(tangent.x) <= .1 and tangent.z < 0): tangent = -tangent
	var a := Vector2(p.x, p.z) - origin
	var d := Vector2(q.x, q.z) - origin
	var axis := Vector2(tangent.x, tangent.z)
	var bottom := p.y - base
	var top := bottom + up.y
	batch.tint = tint
	var width := p.distance_to(q)
	batch.kind = Vector2(15, style + (3 if width < 15.0 else 0))
	batch.quad(p, q, q + up, p + up, normal, Vector2(a.dot(axis), bottom), Vector2(d.dot(axis), top))

	if distant or width < 17 or absf(p.z - q.z) < .18: return
	var out := normal
	var mid := (p + q) * .5
	if Geometry2D.is_point_in_polygon(Vector2(mid.x, mid.z) + Vector2(out.x, out.z) * .25, ring): out = -out
	var yaw := atan2(out.x, out.z)
	var accent := Color("bb642a") if style == 0 else (Color("769436") if style == 1 else Color("327b94"))
	# Entry portals, plinth, and coping are part of the existing cell batch, not extra nodes.
	batch.box(mid + out * .02 + Vector3.UP * (top - bottom - .16),
		Vector3(width, .32, .34), Color("babdb8"), yaw)
	for n in range(1, maxi(2, int(width / 16.0))):
		var start := p.lerp(q, float(n) / float(maxi(2, int(width / 16.0))))
		start.y = region.altitude(Vector2(start.x, start.z) + Vector2(out.x, out.z) * .55)
		var frame := start + Vector3.UP * 1.86 + out * .12
		for side in [-1, 1]:
			batch.box(frame + tangent * (.99 * side), Vector3(.20, 3.52, .49), Color("434643"), yaw)
		batch.box(start + Vector3.UP * 3.58 + out * .44, Vector3(2.58, .26, 1.13), accent, yaw)
		batch.box(start + Vector3.UP * .08 + out * .48, Vector3(2.45, .16, 1.02), Color("8c8a83"), yaw)
		batch.tint = Color("a3b7c1")
		batch.kind = Vector2(6, 0)
		var glass := frame + out * .11
		var left := glass - tangent * .86
		var right := glass + tangent * .86
		batch.quad(left - Vector3.UP * 1.65, right - Vector3.UP * 1.65, right + Vector3.UP * 1.49,
			left + Vector3.UP * 1.49, out)
		batch.box(glass + out * .018 - Vector3.UP * .08, Vector3(.07, 3.13, .08), Color("303434"), yaw)
