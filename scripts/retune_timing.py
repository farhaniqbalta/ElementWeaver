#!/usr/bin/env python3
"""Apply scripts/anim_timing.json to packs/gameplay/elemental/pack.json (M6.4a).

windup = contact, active = table, recovery = total - contact - active; each cancel entry opens at
contact + active + its old offset from the end of active (a strike chain: no earlier than the lab chain tick) and closes at total - 1.
Edits the text in place so the pack keeps its hand formatting. `--check`: exit 1 if the pack differs."""
import json, re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
PACK = ROOT / "packs/gameplay/elemental/pack.json"
TABLE = json.loads((ROOT / "scripts/anim_timing.json").read_text())
NON_DODGE = {"strike", "control", "manipulate", "ultimate"}


def retime(text: str, action: str, row: dict) -> str:
    start = text.index('{ "id": "%s",' % action)
    end = text.index('{ "id": "', start + 10)
    block = text[start:end]
    w, a = row["contact"], row["active"]
    r = row["total"] - w - a
    assert r >= 1, f"{action}: recovery {r}"
    block, n = re.subn(r'"windup": \d+, "active": \d+, "recovery": \d+', f'"windup": {w}, "active": {a}, "recovery": {r}', block, count=1)
    assert n == 1, f"{action}: no timing found"

    offsets = iter(row.get("cancel_offsets", []))

    def cancel(m):
        # The window keeps its offset from the end of `active` (held actions open theirs earlier, while
        # the channel's elapsed tick is pinned); a strike chain opens no earlier than the lab's chain tick.
        into = set(re.findall(r'"(\w+)"', m.group(3)))
        opens = max(0, w + a + next(offsets))
        if into & NON_DODGE:
            opens = max(opens, row.get("chain", 0))
        return f'{{ "from": {opens}, "to": {row["total"] - 1}, "into": [{m.group(3)}] }}'

    block = re.sub(r'\{ "from": (\d+), "to": (\d+), "into": \[([^\]]*)\] \}', cancel, block)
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
