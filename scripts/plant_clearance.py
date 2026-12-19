"""Offline trunk clearance for Otradnoye, including mapped trees across tile seams."""
import numpy as np
import shapely as shp


def footprint(row):
    # The same rounded shell and inner rings that the renderer triangulates.
    points = np.asarray(row[4]).reshape(-1, 2)
    rings = np.split(points, np.cumsum(row[3])[:-1])
    poly = shp.Polygon(rings[0], rings[1:])
    return poly if poly.is_valid else shp.make_valid(poly)


def road_surfaces(rows):
    # Mirror the end overlap and walkable margins in City.road. Inside the
    # divided section allow for the 9.48 m strip on either carriageway.
    roads = np.asarray(rows, dtype=float)
    a, b, widths = roads[:, :2], roads[:, 2:4], roads[:, 4]
    delta = b-a
    length = np.linalg.norm(delta, axis=1)
    axis = delta / length[:, None]
    extra = axis * np.minimum(.72, length*.25)[:, None]
    span = widths*.5 + np.where(widths >= 6, 1.65, 0.)
    divided = ((widths == 9) & (a[:, 0] >= -2043) & (a[:, 0] <= -1290)
               & (a[:, 1] >= 1250) & (a[:, 1] <= 1497))
    span[divided] += .24
    normal = np.column_stack([-axis[:, 1], axis[:, 0]]) * span[:, None]
    return shp.polygons(np.stack([a-extra-normal, b+extra-normal,
                                  b+extra+normal, a-extra+normal], axis=1))


def exclude_conflicts(cells, area):
    """Only filter points strictly inside the district. Keep the source order."""
    candidates = [cell for cell in cells.values() if cell[2]]
    if not candidates:
        return 0, 0
    rows = np.asarray([r for cell in candidates for r in cell[2]])
    inside = np.flatnonzero(shp.contains_xy(area, rows[:, 0], rows[:, 1]))
    if not len(inside):
        return 0, 0
    points = shp.points(rows[inside, :2])
    height = np.abs(rows[inside, 2])
    # Same collision radius as City.build_cell, plus rounding tolerance.
    radius = np.maximum(.34, height*.023)+.06
    blocked = np.zeros(len(rows), dtype=bool)
    roads = [r for cell in cells.values() for r in cell[1]]
    if roads:
        hits, _ = shp.STRtree(road_surfaces(roads)).query(points, predicate="dwithin", distance=radius)
        blocked[inside[hits]] = True
    shapes = [r for cell in cells.values() for r in cell[0]]
    if shapes:
        hits, ids = shp.STRtree([footprint(r) for r in shapes]).query(
            points, predicate="dwithin", distance=radius)
        # Preserve clearance below raised parts. Water is always excluded.
        base = np.asarray([r[1] if r[0] else 0 for r in shapes])
        blocked[inside[hits[height[hits] >= base[ids]]]] = True
    offset = 0
    for cell in candidates:
        stop = offset + len(cell[2])
        if blocked[offset:stop].any():
            cell[2] = [r for r, omit in zip(cell[2], blocked[offset:stop]) if not omit]
        offset = stop
    mapped = int(np.count_nonzero(blocked & (rows[:, 2] >= 0)))
    return mapped, int(blocked.sum())-mapped
