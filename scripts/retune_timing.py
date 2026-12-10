#!/usr/bin/env python3
"""Apply scripts/anim_timing.json to packs/gameplay/elemental/pack.json (M6.4a).

windup = contact, active = table, recovery = total - contact - active. Cancel windows come from the
pack's windows before the retime (`old_cancels`) and keep its gameplay policy, per destination:
each opens at the same offset from the end of `active` and closes at the same offset from the
action's last tick. Only a strike destination also waits for the lab's combo-chain tick (`chain`):
an entry whose destinations then open at different ticks is split, so dodge (and every other
destination) keeps its own, earlier, window.
Edits the text in place so the pack keeps its hand formatting. `--check`: exit 1 if the pack differs."""
import json, re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
PACK = ROOT / "packs/gameplay/elemental/pack.json"
TABLE = json.loads((ROOT / "scripts/anim_timing.json").read_text())


def cancels(row: dict) -> list:
    """The retimed windows [(from, to, [into])] for one table row."""
    ow, oa, orec = row["old"]
    w, a, total = row["contact"], row["active"], row["total"]
    out = []
    for old_from, old_to, into in row["old_cancels"]:
        opens = max(0, w + a + old_from - (ow + oa))
        closes = total - 1 + old_to - (ow + oa + orec - 1)
        chain = max(opens, row.get("chain", 0))
        rest = [d for d in into if d != "strike"]
        if "strike" in into and chain > opens and rest:
            out.append((opens, closes, rest))
            out.append((chain, closes, ["strike"]))
        else:
            out.append((chain if "strike" in into else opens, closes, into))
    for f, t, into in out:
        assert 0 <= f <= t < total, (row, f, t)
    return out


def retime(text: str, action: str, row: dict) -> str:
    start = text.index('{ "id": "%s",' % action)
    end = text.index('{ "id": "', start + 10)
    block = text[start:end]
    w, a = row["contact"], row["active"]
    r = row["total"] - w - a
    assert r >= 1, f"{action}: recovery {r}"
    block, n = re.subn(r'"windup": \d+, "active": \d+, "recovery": \d+', f'"windup": {w}, "active": {a}, "recovery": {r}', block, count=1)
    assert n == 1, f"{action}: no timing found"
    windows = ", ".join('{ "from": %d, "to": %d, "into": [%s] }' % (f, t, ", ".join('"%s"' % d for d in into)) for f, t, into in cancels(row))
    block, n = re.subn(r'"cancels": \[ \{.*?\} \]', lambda m: f'"cancels": [ {windows} ]', block, count=1)
    assert n == (1 if row["old_cancels"] else 0), f"{action}: cancels {n}"
    return text[:start] + block + text[end:]


def main() -> int:
    text = PACK.read_text()
    out = text
    for action, row in TABLE.items():
        if not action.startswith("_"):
            out = retime(out, action, row)
    json.loads(out)
    if "--check" in sys.argv:
        return 0 if out == text else 1
    PACK.write_text(out)
    return 0


sys.exit(main())
