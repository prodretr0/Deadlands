"""Checks every script in src/ against the hashes in manifest.json."""
import hashlib
import json
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
manifest = json.loads((root / "manifest.json").read_text(encoding="utf-8"))
problems = []
listed = set()
for item in manifest["scripts"]:
    listed.add(item["file"])
    path = root / item["file"]
    if not path.is_file():
        problems.append("missing: " + item["file"])
    elif hashlib.sha256(path.read_bytes()).hexdigest() != item["sha256"]:
        problems.append("changed: " + item["file"])
for path in (root / "src").rglob("*.luau"):
    if path.relative_to(root).as_posix() not in listed:
        problems.append("not in manifest: " + path.relative_to(root).as_posix())
print(f"{len(listed)} scripts listed, {len(problems)} problems")
print("\n".join(problems))
sys.exit(1 if problems else 0)
