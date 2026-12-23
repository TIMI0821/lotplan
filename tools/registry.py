"""Repeat the metadata screen after moon update. Inspect candidate APIs manually."""
import json
from pathlib import Path
import re

root = Path.home() / ".moon/registry/index/user"
paths = sorted(root.rglob("*.index"))
if not paths:
    raise SystemExit("No index found. Run moon update first.")
pattern = re.compile(
    r"lot.?siz|\blotplan|inventory|replenish|procurement|order quantity|stockout|"
    r"safety stock|production plan|order planning|wagner.whitin|reorder point|"
    r"采购|库存|排产|补货|备货|订货|批量计划|缺货|进销存|\bmrp\b", re.I)
print(f"Screening {len(paths)} index files")
for path in paths:
    for line in reversed(path.read_text(encoding="utf-8").splitlines()):
        if not line.strip():
            continue
        d = json.loads(line)
        fields = " ".join(str(d.get(k, "")) for k in ("name", "description", "keywords"))
        if pattern.search(fields):
            print(d["name"], d["version"], d.get("description") or "")
            break
