"""Bundle the two reviewed dbt skills with portable shared-document links."""

import argparse
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NAMES = ("dbt-authoring-cli", "dbt-consumption-cli")
COMMON_URL = "https://github.com/microsoft/skills-for-fabric/blob/main/common/"


def bundle(source):
    files = []
    for name in NAMES:
        folder = source / "skills" / name
        if not (folder / "SKILL.md").is_file():
            raise FileNotFoundError(f"Missing skill: {folder}")
        files.extend((path, Path(name) / path.relative_to(folder))
                     for path in sorted(folder.rglob("*.md")))
    license_path = source / "LICENSE"
    if not license_path.is_file():
        raise FileNotFoundError(f"Missing upstream license: {license_path}")
    for path, relative in files:
        text = path.read_text(encoding="utf-8").replace("](../../common/", f"]({COMMON_URL}")
        output = ROOT / "skills" / relative
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(text, encoding="utf-8")
    (ROOT / "skills" / "LICENSE").write_bytes(license_path.read_bytes().rstrip(b"\r\n") + b"\n")
    return len(files)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True, type=Path,
                        help="Reviewed skills-for-fabric checkout")
    args = parser.parse_args()
    print(f"Bundled {bundle(args.source)} Markdown files and the upstream license")
