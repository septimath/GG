#!/usr/bin/env python3
"""Inventory mapped building footprints inside Otradnoye from the compiled local snapshot.

Addresses are optional metadata from a separate OSM overlap test. Identical rings
get one row; vector-tile fragments can remain separate. No network access.
"""
import argparse
import csv
from collections import Counter, defaultdict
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
    (-605.75, 1050.4, 4.95, 5.05, "Пестеля, 5с1 · дворовая постройка", "pest5s1"),
    (-614.0, 1007.0, 43.95, 44.05, "Декабристов, 26 · сквозной проезд", "dek26-pass"),
    (-636.9, 925.3, 3.95, 4.05, "Декабристов, 20к3с1 · дворовая постройка", "dek20k3s1"),
    (-570.0, 913.0, 62.95, 63.05, "Декабристов, 20к3 · два фасада", "dek20k3-street"),
    (-697.9, 834., 51.95, 52.05, "Декабристов, 20к2 · дворовой фасад", "dek20k2"),
    (-804.71, 842.38, 3.95, 4.05, "Декабристов, вл. 22 · дворовая постройка", "dek-vl22"),
    (-777.23, 852.85, 3.95, 4.05, "Декабристов, 20А · южный фасад", "dek20a"),
    (-753., 989.52, 3.95, 4.05, "Декабристов, 24А с1 · дворовый корпус", "dek24as1"),
    (-776.04, 1051.28, 3.95, 4.05, "Декабристов, 26Б · дворовый корпус", "dek26b"),
    (-833., 1062.9, 3.95, 4.05, "Хачатуряна, вл. 18Б · дворовая ограда", "khach18b"),
    (-964.475, 949., 3.95, 4.05, "Хачатуряна, 18с1 · дворовый корпус", "khach18s1"),
    (-1035.15, 831.15, 3.95, 4.05, "Метро Отрадное · выход № 7 у FORT", "metro7-fort"),
    (-1065.575, 1058.40, 43.95, 44.05, "Хачатуряна, 16 · западная торговая галерея", "khach16-gallery"),
    (-1027.7, 984.683, 4.95, 5.05, "Хачатуряна, 16 · северная торговая пристройка", "khach16-shop"),
    (-1248.98, 798.64, 3.95, 4.05, "Декабристов, 12с1 · павильон в парке", "dek12-health"),
    (-1046.55, 1104.15, 3.95, 4.05, "Отрадная, 1Б · дворовая стена", "otradnaya1b"),
    (-821.51, 946.02, 7.95, 8.05, "Хачатуряна, 22Б · кирпичный дом", "khach22b"),
    (-890.82, 751.20, 3.95, 4.05, "Хачатуряна, 20А · торговый ряд", "khach20a"),
    (-1015.3875, 956.9375, 3.95, 4.05, "Хачатуряна, 18А · ВкусВилл", "khach18a"),
    (-210.0, 2022.0, 10.95, 11.05, "Олонецкая, 13 · уличная сторона", "olon13-street"),
    (-2140., 1917., 18.95, 19.05, "Алтуфьевское шоссе, 8 · ТЦ Алтуфьевский", "alt8-mall"),
    (-935.20, 999.20, 43.95, 44.05, "Хачатуряна, 18", "khach18"),
    (-1976.98, 1403.64, 4.95, 5.05, "Хачатуряна, 5", "khach5"),
    (-2034.10, 1541.83, 43.95, 44.05, "Хачатуряна, 2", "khach2"),
    (-1929.42, 1606.42, 58.95, 59.05, "Хачатуряна, 4", "khach4"),
    (-1752.72, 1637.95, 4.95, 5.05, "Нововладыкинский проезд, 17", "darkey"),
    (-1063.36, 503.72, 4.95, 5.05, "Декабристов, 15 · Евроспар", "spar15-front"),
    (-790.2, 346.9, 29.95, 30.05, "Северный бульвар, 9А", "sever9a-corner"),
    (-820.0, 423.7, 14.95, 15.05, "Северный бульвар, 7Г с1", "sever7gs1-front"),
    (-832.3, 381.1, 4.95, 5.05, "Северный бульвар, 7Г с2", "sever7gs2-entry"),
    (-940., -91., 4.95, 5.05, "Бестужевых, 15", "best15"),
    (-1474.2, 276.9, 3.95, 4.05, "Бестужевых, 2Б", "best2b"),
    (-519.15, -22., 4.95, 5.05, "Бестужевых, 14А", "best14a"),
    (-1263., -127., 4.95, 5.05, "Бестужевых, 9Б", "icebird"),
    (-1090., -22.45, 3.95, 4.05, "Бестужевых, 11А", "best11a"),
    (-1202., 29.7, 4.95, 5.05, "Бестужевых, 7к1", "best7k1"),
    (-1401.0, 64.6, 4.95, 5.05, "Бестужевых, 3с2 (OSM: 5)", "best3s2"),
    (-853.8, 258.9, 7.95, 8.05, "Северный бульвар, 7Б", "sever7b-front"),
    (-750.2, 946.2, 4.95, 5.05, "Декабристов, 24", "gp107"),
    (-320.4, 565.9, 4.95, 5.05, "Пестеля, 6Г", "pestelya6g-front"),
    (-887.7, 961.3, 10.95, 11.05, "Декабристов, 22А", "dek22a"),
    (-1737.65, 550.66, 4.95, 5.05, "Каргопольская, 13А", "karg13a"),
    (-265.5, -3.1, 4.95, 5.05, "Северный бульвар, 17А", "sever17a-front"),
    (-1627., 612.7, 7.95, 8.05, "Каргопольская, 18с1", "karg18s1"),
    (-1620.5, 701.1, 4.95, 5.05, "Каргопольская, 14к2", "karg14k2"),
    (-407.29, 183.56, 4.95, 5.05, "Северный бульвар, 17Б", "sever17b-front"),
    (320.558, 231.958, 3.95, 4.05, "Юрловский проезд, 6с1 · ледовая арена", "yurlov6-ice"),
    (364.8, 238.1, 7.95, 8.05, "Юрловский, вл6 · красный малый манеж", "yurlov6-red"),
    (234.525, 8.325, 3.95, 4.05, "Юрловский проезд, 10с1", "yurlov10s1"),
    (152.46, 231.98, 7.95, 8.05, "Юрловский проезд, 13", "yurlov13-front"),
    (357.51, 508.92, 4.95, 5.05, "Юрловский проезд, 5", "yurlov5-front"),
    (-1843.3, 844.1, 4.95, 5.05, "Каргопольская, 9А", "karg9a"),
    (-1882.45, 830.2, 4.95, 5.05, "Каргопольская, 9", "karg9"),
    (-2.45, 1595.825, 3.95, 4.05, "Олонецкая, 21Б · деревянный павильон", "olon21b-front"),
    (-157.771, 1861.614, 7.95, 8.05, "Олонецкая, 15А · двухэтажный корпус", "olon15a-corner"),
    (-142.4, 1856.65, 3.95, 4.05, "Олонецкая, 15А · одноэтажная пристройка", "olon15a-corner"),
    (-552.8, 994.05, 3.95, 4.05, "Проезд Якушкина, 7 · торговый корпус", "yakushkina7"),
    (-459.275, 1034.8, 3.95, 4.05, "Проезд Якушкина, 10 · торговый корпус", "yakushkina10"),
    (-81.3, 1699.5, 3.95, 4.05, "Отрадная улица, 17", "otradnaya17-front"),
    (-194., 224., 3.95, 4.05, "Северный бульвар, 10", "sever10"),
    (-173.1, 226., 3.95, 4.05, "Северный бульвар, 10", "sever10-side"),
    (-99.2, -118.5, 4.95, 5.05, "Юрловский проезд, 17Б", "yurlov17b-front"),
    (-2090.75, 1606.38, 4.95, 5.05, "Алтуфьевское шоссе, 14А", "alt14a"),
    (-1884.1, 899.6, 4.95, 5.05, "Каргопольская, 7", "karg7"),
    (-437.38, 870.66, 3.95, 4.05, "Пестеля, 1А", "pestelya1a"),
    (-1782.53, 1489.80, 7.95, 8.05, "Хачатуряна, 8к3", "khach8-office"),
    (-971., 511., 7.95, 8.05, "Декабристов, 15А", "market-otradnoye"),
    (-992.525, 560.175, 4.95, 5.05, "Декабристов, 15Б · ТЦ МАЛ", "mal15b-front"),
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



def write_review_queue(rows, target):
    """Group footprint candidates into blocks for a manual panorama pass."""
    groups = defaultdict(list)
    for row in rows:
        groups[row["survey_cell"]].append(row)
    blocks = []
    for cell, local in sorted(groups.items(), key=lambda item: tuple(map(int, item[0].split(",")))):
        statuses = Counter(row["survey_status"] for row in local)
        pending = [row for row in local if row["survey_status"] != "frontage_reference"]
        pending.sort(key=lambda r: (
            not bool(r["address"]), not r["low_rise_geometry_candidate"],
            not bool(r["osm_entrances"]), -r["map_outline_area_m2"], r["render_footprint_id"],
        ))
        blocks.append({"cell": cell, "outline_count": len(local),
                       "status_counts": dict(sorted(statuses.items())), "items_to_compare": pending})
    target.parent.mkdir(exist_ok=True, parents=True)
    data = {
        "meaning": "Candidates are rendered outlines, not verified buildings. "
                   "An anchored frontage may have unseen sides. No review is inferred from a map link.",
        "outline_count": sum(block["outline_count"] for block in blocks),
        "blocks": blocks,
    }
    target.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", type=Path, default=HERE / "game/data")
    parser.add_argument("--output", type=Path, default=HERE / "build/otradnoye-inventory.csv")
    parser.add_argument("--review-queue", type=Path,
                        help="also write a block-by-block queue for manual panorama comparison")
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
                "cell": key, "survey_cell": f"{math.floor(cx/256)},{math.floor(cz/256)}",
                "latitude": f"{lat:.6f}", "longitude": f"{lon:.6f}",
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
    if args.review_queue:
        write_review_queue(rows.values(), args.review_queue)
    print(f"Otradnoye inventory: {len(rows)} distinct rendered outlines; "
          f"{sum(row['low_rise_geometry_candidate'] for row in rows.values())} low-rise candidates. "
          f"{sum(bool(row['osm_ways']) for row in rows.values())} OSM matches, "
          f"{sum(bool(row['address']) for row in rows.values())} addressed, "
          f"{sum(row['osm_entrances'] for row in rows.values())} mapped entrances. "
          f"{sum(bool(row['tour']) for row in rows.values())} address-matched overrides in this batch. "
          f"These are outlines, not a count of physical or individually surveyed buildings. {args.output}")


if __name__ == "__main__":
    main()
