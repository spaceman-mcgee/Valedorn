"""Index current Foundry grid export manifests without modifying the pack."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[2]
paths = (root / "assets/effects").rglob("manifest.json")
catalog = {}
for path in sorted(paths):
    if path.parent.name != "grid":
        continue
    manifest = json.loads(path.read_text())
    if manifest.get("schema") != "pvfx.fx.export-manifest/1":
        continue
    relative = path.relative_to(root / "assets/effects")
    program = manifest["program"]
    variant = relative.parts[3] if relative.parts[2] == "variants" else "default"
    key = f'{program}/{variant}/{manifest["tier"]}'
    if key in catalog:
        raise ValueError(f"Duplicate Foundry key: {key}")
    for frame in manifest["frames"]:
        if not (path.parent / frame["sheet"]["image"]).is_file():
            raise FileNotFoundError(path)
    catalog[key] = "res://" + path.relative_to(root).as_posix()
target = root / "combat/vfx/foundry_catalog.json"
target.write_text(json.dumps(catalog, indent=2) + "\n")
print(f"{len(catalog)} variants of {len({key.rsplit('/', 2)[0] for key in catalog})} effects")
