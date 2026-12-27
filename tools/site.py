"""Build only the public assets. Run moon build --release --target js first."""
import json
from pathlib import Path
import shutil

root = Path(__file__).resolve().parents[1]
out = root / "_build/site"
out.mkdir(parents=True, exist_ok=True)
for name in ("index.html", "style.css", "app.js"):
    shutil.copyfile(root / "web" / name, out / name)
samples = {k: json.loads((root / f"examples/{k}.json").read_text(encoding="utf-8-sig"))
           for k in ("cartons", "deliveries")}
engine = (root / "_build/js/release/build/cmd/browser/browser.js").read_text(encoding="utf-8-sig")
(out / "engine.js").write_text(engine + "\n;window.samples=" + json.dumps(samples) + ";\n", encoding="utf-8")
assert {p.name for p in out.iterdir()} == {"index.html", "style.css", "app.js", "engine.js"}, "Unexpected site files"

