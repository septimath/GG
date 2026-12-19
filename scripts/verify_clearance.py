"""Check mapped and scattered trunks against cross-cell polygon and road data."""
import shapely as shp
from plant_clearance import exclude_conflicts


def check():
    shell = [249, 10, 275, 10, 275, 40, 249, 40]
    court = [251, 16, 251, 30, 268, 30, 268, 16]
    roof = [248, 52, 261, 52, 261, 58, 248, 58]
    houses = [[21, 0, "", [4, 4], shell+court, []], [18, 10, "", [4], roof, []]]
    keep = [[253, 23, 9], [249, 34, 8], [253, 53, -6], [254, 67.2, 10]]
    conflicts = [[253, 13, 8], [254, 35, -10], [251.1, 20, 8], [254, 55, 13],
                 [254, 66, 11], [254, 61, -8]]
    trees = [[], [], keep+conflicts]
    cells = {(0, 0): trees, (1, 0): [houses, [[241, 61, 289, 61, 8]], []]}
    area = shp.box(250, 0, 400, 80)
    assert exclude_conflicts(cells, area) == (4, 2)
    assert trees[2] == keep
    assert exclude_conflicts(cells, area) == (0, 0)
    split = {(0, 0): [[], [[-1600, 1350, -1550, 1350, 9]],
                      [[-1570, 1356.7, 9], [-1570, 1357.1, 9]]]}
    assert exclude_conflicts(split, shp.box(-1610, 1330, -1540, 1370)) == (1, 0)
    assert split[0, 0][2] == [[-1570, 1357.1, 9]]
    print("EW CLEARANCE OK")


if __name__ == "__main__":
    check()
