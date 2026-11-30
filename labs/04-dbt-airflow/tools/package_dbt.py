"""Package the editable Lakehouse dbt project for native Fabric import."""

import argparse
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parents[1]


def package(output):
    files = [ROOT / "dbt_project.yml"]
    for folder in ("models", "macros"):
        files.extend(sorted(
            path for path in (ROOT / folder).rglob("*")
            if path.is_file() and path.suffix in {".sql", ".yml", ".yaml"}
        ))
    output.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(output, "w", ZIP_DEFLATED) as archive:
        for path in files:
            archive.write(path, path.relative_to(ROOT).as_posix())
    return len(files)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, default=ROOT / "fabric-dbt-hol-project.zip")
    args = parser.parse_args()
    print(f"{args.output}: {package(args.output)} project files")
