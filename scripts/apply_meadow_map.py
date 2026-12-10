#!/usr/bin/env python3
"""Write the "meadow" map (boundary + prop colliders from the Arena 04 stage) into the pack.
Usage: godot --headless --path godot -s res://arena/export_map.gd -- /tmp/meadow.json
       scripts/apply_meadow_map.py /tmp/meadow.json
Replaces the meadow map block in packs/gameplay/elemental/pack.json; everything else is untouched."""
import json, re, sys

PACK = "packs/gameplay/elemental/pack.json"
data = json.load(open(sys.argv[1]))
cx, cy = data["player_start"]
# Spawn lanes: 65 % of the way from the island's centre to the outline along each bearing.
import math
poly = data["boundary"]
def reach(angle):
    dx, dy = math.cos(angle), math.sin(angle)
    best = math.inf
    for i in range(len(poly)):
        (ax, ay), (bx, by) = poly[i], poly[(i + 1) % len(poly)]
        ex, ey = bx - ax, by - ay
        den = dx * ey - dy * ex
        if abs(den) < 1e-9:
            continue
        t = ((ax - cx) * ey - (ay - cy) * ex) / den
        u = ((ax - cx) * dy - (ay - cy) * dx) / den
        if t > 0 and 0 <= u <= 1:
            best = min(best, t)
    return best
lanes = {"east": 0, "se": 45, "south": 90, "sw": 135, "west": 180, "nw": 225, "north": 270, "ne": 315}
spawns = ", ".join('{ "id": "%s", "pos": [%d, %d] }' % (k, cx + math.cos(math.radians(a)) * .65 * reach(math.radians(a)), cy + math.sin(math.radians(a)) * .65 * reach(math.radians(a))) for k, a in lanes.items())
cols = ",\n".join('        { "shape": "circle", "center": %s, "radius": %d }' % (json.dumps(c["center"]), c["radius"]) for c in data["colliders"])
pts = ", ".join("[%d, %d]" % tuple(p) for p in data["boundary"])
block = f'''    {{ "id": "meadow", "width": 7200, "height": 4800, "nav_cell": 32, "player_start": [{cx}, {cy}],
      "boundary": [{pts}],
      "colliders": [
{cols}
      ],
      "spawn_points": [ {spawns} ],
      "sources": [] }}'''
text = open(PACK).read()
# keeps whatever followed the block (a comma when another map comes after it)
new, n = re.subn(r'    \{ "id": "meadow", "width".*?"sources": \[\] \}', lambda m: block, text, count=1, flags=re.S)
assert n == 1, "meadow map block not found"
open(PACK, "w").write(new)
json.loads(new)
print("meadow map: %d boundary points, %d colliders" % (len(data["boundary"]), len(data["colliders"])))
