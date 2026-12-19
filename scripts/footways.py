"""Clip raised pavement to the flat sidewalk ribbons already drawn by City.road.

The sample index spans the buffered district, not just the owner cell. Output
is relative to the immutable road rows in city.bin, including their direction.
"""
import math
import numpy as np
import shapely as shp


def bake(layer, cells, area, avoid, conflicts):
    rows = [(key, i, edge) for key, data in cells.items()
            for i, edge in enumerate(data[1])]
    if not rows:
        return
    roads = np.asarray([r[2] for r in rows], dtype=float)
    lines = shp.linestrings(roads[:, :4].reshape(-1, 2, 2))
    widths = roads[:, 4]
    index = shp.STRtree(lines)
    # The complete raised cross section fits within 0.81 m of its sampling
    # axis. A 0.6 m sampling interval, 0.01 m quantization and the extra 0.24 m
    # of carriageway on divided Khachaturyana leave a conservative margin.
    clearance = widths * .5 + np.where(widths >= 6., 2.92, 1.36)
    excluded = [(g, r + 1.36) for g, r in avoid]
    # Hand-authored zebra pair not in the automatic junction stream.
    excluded.append((shp.LineString([(-1581., 1338.), (-1573., 1368.)]), 4.7))
    for data in cells.values():
        for row in data[0]:
            shell = np.asarray(row[4]).reshape(-1, 2)[:row[3][0]]
            if len(shell) >= 3:
                excluded.append((shp.Polygon(shell), 1.36))
        for x, z, key, *_ in data[4]:
            excluded.append((shp.Point(x, z), 4.3 if key == "bus_stop" else 7.))
    blocked = conflicts(*zip(*excluded))

    runs = []
    groups = []
    samples = []
    directions = np.empty_like(roads[:, :2])
    lengths = shp.length(lines)
    directions[:] = (roads[:, 2:4] - roads[:, :2]) / lengths[:, None]
    for i in np.flatnonzero((widths >= 6.) & (widths <= 11.) & (lengths >= 5.)):
        a = roads[i, :2]
        d = directions[i]
        offset = np.array([-d[1], d[0]]) * (widths[i] * .5 + .82)
        distances = np.linspace(0., lengths[i], 1 + math.ceil(lengths[i] / .6))
        for side in (-1, 1):
            runs.append((i, side, distances, len(samples)))
            samples.extend(a + distances[:, None] * d + side * offset)
            groups.extend([i] * len(distances))
    if not runs:
        return

    points = shp.points(samples)
    owners = np.asarray(groups)
    shp.prepare(area)
    valid = shp.contains(area, points) & ~blocked(points)
    # No raised strip over a service drive, across a footpath, inside a
    # narrow median, or in a different cell's crossing. Ignore only the
    # supporting carriageway and straight joins sharing its exact endpoint.
    for start in range(0, len(points), 8192):
        u, v = index.query(points[start:start+8192], predicate="dwithin",
                           distance=clearance.max())
        u += start
        same = owners[u] == v
        i = owners[u]
        joins = (np.abs(np.sum(directions[i] * directions[v], axis=1)) > .99999)
        touches = ((roads[i, :2] == roads[v, :2]).all(axis=1) |
                   (roads[i, 2:4] == roads[v, :2]).all(axis=1) |
                   (roads[i, :2] == roads[v, 2:4]).all(axis=1) |
                   (roads[i, 2:4] == roads[v, 2:4]).all(axis=1))
        near = ~same & ~(joins & touches & (widths[i] == widths[v]))
        u, v = u[near], v[near]
        valid[u[shp.distance(points[u], lines[v]) < clearance[v]]] = False

    total = 0.
    count = 0
    for i, side, distances, offset in runs:
        key, index_in_cell, _ = rows[i]
        mask = valid[offset:offset + len(distances)]
        edges = np.flatnonzero(np.diff(np.r_[False, mask, False])).reshape(-1, 2)
        for start, stop in edges:
            a = round(float(distances[start]), 2)
            b = round(float(distances[stop-1]), 2)
            if b - a < 4.8:
                continue
            layer[key]["footways"].append([index_in_cell, side, a, b])
            total += b - a
            count += 1
    print("Otradnoye footways:", count, "candidate runs,", round(total), "m before runway/median checks")
