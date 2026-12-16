#!/usr/bin/env python3
"""Inventory mapped building footprints inside Otradnoye from the compiled local snapshot.

Addresses are optional metadata from a separate OSM overlap test. Identical rings
get one row; vector-tile fragments can remain separate. No network access.
"""
import argparse
import csv
import hashlib
import json
import math
from pathlib import Path
import zlib


HERE = Path(__file__).resolve().parents[1]
CENTER_LON, CENTER_LAT = 37.62, 55.87
# Anchors are in game metres and identify the compiled outline, rather than
# a map pin or the entire neighboring complex. Mark only matched geometry
# whose visible frontage has been reviewed. Interiors stay unclassified.
SURVEYS = [
    (-194., 224., 3.95, 4.05, "Северный бульвар, 10", "sever10"),
    (-173.1, 226., 3.95, 4.05, "Северный бульвар, 10", "sever10-side"),
    (-99.2, -118.5, 4.95, 5.05, "Юрловский проезд, 17Б", "yurlov17b-front"),
    (-1884.1, 899.6, 4.95, 5.05, "Каргопольская, 7", "karg7"),
    (-437.38, 870.66, 3.95, 4.05, "Пестеля, 1А", "pestelya1a"),
    (-1782.53, 1489.80, 7.95, 8.05, "Хачатуряна, 8к3", "khach8-office"),
    (-971., 511., 7.95, 8.05, "Декабристов, 15А", "market-otradnoye"),
    (-1710.3, 749.9, 4., 6., "Каргопольская, 14", "kargopolskaya"),
    (-930.2, 799.45, 2., 6., "Декабристов, 22Б", "chapel"),
    (-1607.85, 1451.43, 6., 10., "Хачатуряна, 10с1", "sport"),
]


def merc(lat):
    return math.asinh(math.tan(math.radians(lat)))


def nearby(lon, lat, scale):
    return ((lon - CENTER_LON) / 360 * scale,
            (merc(CENTER_LAT) - merc(lat)) / math.tau * scale)


def wgs(x, z, scale):
    return (CENTER_LON + 360 * x / scale,
            math.degrees(math.atan(math.sinh(merc(CENTER_LAT) - z * math.tau / scale))))


def contains(x, y, ring):
    result = False
    for (a, b), (c, d) in zip(ring, ring[1:] + ring[:1]):
        if (b > y) != (d > y) and x < a + (y - b) * (c - a) / (d - b):
            result = not result
    return result


def outline_area(ring):
    return abs(sum(a * d - b * c for (a, b), (c, d) in zip(ring, ring[1:] + ring[:1]))) * .5


def canonical_ring(ring):
    # Handles changed start vertex and winding, but does not conflate adjacent
    # structures, overlapping annexes or an incompletely clipped second ring.
    pts = tuple((round(x * 10), round(z * 10)) for x, z in ring)
    offset = pts.index(min(pts))
    forward = pts[offset:] + pts[:offset]
    return min(forward, forward[:1] + forward[:0:-1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", type=Path, default=HERE / "game/data")
    parser.add_argument("--output", type=Path, default=HERE / "build/otradnoye-inventory.csv")
    args = parser.parse_args()
    idx = json.loads((args.data / "index.json").read_bytes())
    data = (args.data / "city.bin").read_bytes()
    sidecar = args.data / "district.bin"
    extra = sidecar.read_bytes() if sidecar.exists() else b""
    boundary = json.loads((HERE / "game/world/otradnoye_boundary.json").read_bytes())
    poly = [list(map(lambda c: nearby(*c, idx["scale"]), r)) for r in boundary["geometry"]["coordinates"]]
    bounds = tuple(min(v) for v in zip(*poly[0])) + tuple(max(v) for v in zip(*poly[0]))
    rows = {}
    for key, (off, size, _) in idx["cells"].items():
        x, y = (256 * int(v) for v in key.split(","))
        if x > bounds[2] + 450 or x + 256 < bounds[0] - 450 or y > bounds[3] + 450 or y + 256 < bounds[1] - 450:
            continue
        fronts = {}
        if extra and key in idx.get("district", {}):
            p, n, _ = idx["district"][key]
            fronts = json.loads(zlib.decompress(extra[p:p+n])).get("fronts", {})
        for height, lower, _, rings, flat, _ in json.loads(zlib.decompress(data[off:off+size]))[0]:
            if height <= 0 or not rings or rings[0] < 3:
                continue
            root = list(zip(flat[::2], flat[1::2]))[:rings[0]]
            cx = sum(p[0] for p in root) / len(root)
            cz = sum(p[1] for p in root) / len(root)
            if not contains(cx, cz, poly[0]) or any(contains(cx, cz, r) for r in poly[1:]):
                continue
            ident = canonical_ring(root)
            if ident in rows:
                old = rows[ident]
                old["records"] += 1
                old["mesh_height_m"] = max(old["mesh_height_m"], height)
                old["low_rise_geometry_candidate"] &= height <= 7.4 and lower <= .01 and len(rings) == 1
                continue
            lon, lat = wgs(cx, cz, idx["scale"])
            address, tour = next(
                ((address, tour) for x, z, min_h, max_h, address, tour in SURVEYS
                 if min_h <= height <= max_h and contains(x, z, root)), ("", "")
            )
            candidates = fronts.get("%.1f,%.1f" % (flat[0] or 0, flat[1] or 0), [])
            meta = next((m for m in candidates if m.get("next") == flat[2:4]), {})
            linked = [meta, *meta.get("others", [])]
            names = [m.get("street", "") + ", " + m["number"] for m in linked
                     if m.get("street") and m.get("number")]
            rows[ident] = {
                "render_footprint_id": hashlib.sha256(repr(ident).encode()).hexdigest()[:16],
                "cell": key, "latitude": f"{lat:.6f}", "longitude": f"{lon:.6f}",
                "map_outline_area_m2": round(outline_area(root), 1),
                "mesh_height_m": height, "records": 1,
                "low_rise_geometry_candidate": 2.35 <= height <= 7.4 and lower <= .01 and len(rings) == 1,
                "address": address or " / ".join(names), "tour": tour,
                "survey_status": "frontage_reference" if address else ("osm_only" if meta else "unclassified"),
                "osm_ways": " ".join(str(m["osm"]) for m in linked if m),
                "osm_levels": meta.get("floors", ""),
                "osm_material": meta.get("material", ""),
                "osm_wall_color": meta.get("colour", ""),
                "osm_roof": meta.get("roof", ""),
                "osm_entrances": len(meta.get("doors", [])),
            }
    if not rows:
        raise SystemExit("No mapped buildings found in Otradnoye.")
    args.output.parent.mkdir(exist_ok=True, parents=True)
    with args.output.open("w", newline="", encoding="utf-8-sig") as file:
        out = csv.DictWriter(file, next(iter(rows.values())).keys())
        out.writeheader()
        out.writerows(sorted(rows.values(), key=lambda row: (row["latitude"], row["longitude"], row["render_footprint_id"])))
    print(f"Otradnoye inventory: {len(rows)} distinct rendered outlines; "
          f"{sum(row['low_rise_geometry_candidate'] for row in rows.values())} low-rise candidates. "
          f"{sum(bool(row['osm_ways']) for row in rows.values())} OSM matches, "
          f"{sum(bool(row['address']) for row in rows.values())} addressed, "
          f"{sum(row['osm_entrances'] for row in rows.values())} mapped entrances. "
          f"{sum(bool(row['tour']) for row in rows.values())} address-matched overrides in this batch. "
          f"These are outlines, not a count of physical or individually surveyed buildings. {args.output}")


if __name__ == "__main__":
    main()
