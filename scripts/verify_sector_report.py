"""Spatial edge cases for the evidence register (no network or asset downloads)."""
from json import loads
from pathlib import Path
from tempfile import TemporaryDirectory
from xml.etree import ElementTree
import shapely as shp

from otradnoye_audit import write_review_queue
from sector_report import districts, append_outline, append_plants, tile_key, draw_map


def main():
    # Concave district, one 64×64 cut-out and a rectangular interior courtyard.
    area = shp.Polygon([(-256, 0), (256, 0), (256, 192), (192, 192),
                        (192, 256), (-256, 256)],
                       [[(32, 32), (48, 32), (48, 48), (32, 48)]])
    rows = districts(area)
    assert set(rows) == {"-1,0", "0,0"}, rows
    assert rows["-1,0"]["overlap_m2"] == 65536
    assert rows["0,0"]["overlap_m2"] == 65536 - 4096 - 256
    assert tile_key(-.01, .01) == "-1,0" and tile_key(0., 0.) == "0,0"
    # Centroid belongs to the western tile; a streaming entry owned by the
    # eastern tile must stay in the western survey queue and not count twice.
    for status, way, x in (("frontage_reference", "314", -1), ("osm_only", "315", 10),
                            ("unclassified", "", 12)):
        append_outline(rows, {"cell":"0,0", "survey_cell":tile_key(x, 60),
                              "survey_status":status, "osm_ways":way})
    assert (rows["-1,0"]["outlines"], rows["-1,0"]["different_owner"],
            rows["-1,0"]["overrides"], rows["-1,0"]["linked"]) == (1, 1, 1, 1)
    assert rows["0,0"]["osm_only"] == rows["0,0"]["unclassified"] == 1
    # Positive source height is an OSM tree even when small. A generated
    # understory point must not inflate the canopy count even if the tile overlaps.
    append_plants(rows, area, [[40,40,8], [224,224,9], [-8,8,2], [14,14,-10]], "city")
    append_plants(rows, area, [[8,12,1.4], [-13,12,3], [48,39,1]], "district")
    assert rows["0,0"]["mapped_tree_sites"] == 0
    assert rows["-1,0"]["mapped_tree_sites"] == 1
    assert rows["0,0"]["scatter_tree_sites"] == 1
    assert rows["0,0"]["district_shrub_sites"] == 2  # Includes the boundary.
    assert rows["-1,0"]["district_tree_sites"] == 1
    assert sum(sum(t[k] for k in ("mapped_tree_sites","scatter_tree_sites",
                                    "district_shrub_sites","district_tree_sites")) for t in rows.values()) == 5
    sample = {"cell": "1,0", "survey_cell": "-1,0", "survey_status": "unclassified",
              "address": "", "low_rise_geometry_candidate": False, "osm_entrances": 0,
              "map_outline_area_m2": 20, "render_footprint_id": "edge"}
    with TemporaryDirectory() as td:
        path = Path(td) / "queue.json"
        write_review_queue([sample], path)
        doc = loads(path.read_text(encoding="utf-8"))
        svg = Path(td) / "grid.svg"
        draw_map(svg, rows, area)
        tree = ElementTree.parse(svg)
        assert len(tree.findall(".//{*}rect[@class='tile']")) == len(rows)
        assert tree.find(".//{*}clipPath/{*}path").get("d").count("M") == 2
        assert doc["blocks"][0]["cell"] == "-1,0"
        assert doc["blocks"][0]["items_to_compare"][0]["cell"] == "1,0"
    print("EW SECTOR AUDIT TEST OK")


if __name__ == "__main__":
    main()
