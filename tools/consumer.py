"""Build a fresh downstream module against the local distribution or public release."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

root = Path(__file__).resolve().parents[1]
public = "--public" in sys.argv
with tempfile.TemporaryDirectory() as folder:
    work = Path(folder)
    app = work / "consumer"
    app.mkdir()
    if not public:
        subprocess.run(["moon", "package"], cwd=root, check=True)
        with zipfile.ZipFile(root / "_build/publish/TIMI0821-lotplan-0.1.0.zip") as archive:
            archive.extractall(work / "lib")
    (app / "moon.mod").write_text('''name = "local/consumer"
import {
  "TIMI0821/lotplan@0.1.0",
  "sun-zhao12/moon-mrp@0.3.0",
}
''')
    (app / "moon.pkg").write_text('''import {
  "TIMI0821/lotplan" @lp,
  "sun-zhao12/moon-mrp" @mrp,
}
pkgtype(kind: "executable")
''')
    shutil.copy(root / "examples/mrp.mbt.in", app / "main.mbt")
    if not public:
        subprocess.run(["moon", "work", "init", "lib", "consumer"], cwd=work, check=True)
    output = subprocess.check_output(["moon", "run", ".", "--target", "wasm-gc"], cwd=app, text=True)
    print(output.strip())
    assert output.strip() == "MRP=300 optimized=258"
