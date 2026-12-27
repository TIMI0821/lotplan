"""Cross-platform guard for the December minimum compiler version."""
import re
import subprocess


def supported(value):
    match = re.fullmatch(r"v?(\d+)\.(\d+)\.(\d+)(?:-rc(\d+))?(?:\+[^\s]+)?", value)
    if not match:
        return False
    major, minor, patch, rc = match.groups()
    version = (int(major), int(minor), int(patch))
    return version > (1, 0, 0) or (version == (1, 0, 0) and (rc is None or int(rc) >= 3))


assert not supported("v1.0.0-rc2+test")
assert supported("v1.0.0-rc3+test")
assert supported("v1.0.0")
version = subprocess.check_output(["moonc", "-v"], text=True, stderr=subprocess.STDOUT).split()[0]
if not supported(version):
    raise SystemExit(f"Expected moonc >= 1.0.0-rc3, got {version}")
print(f"Compiler accepted: {version}")
