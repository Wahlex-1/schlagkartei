"""Joins all received datasets into one table per file, for the evaluation (ADR-058).

    python -m app.research_inbox.collect --out /srv/research/auswertung

Every row gets the columns `participant` and `quarter`. work.csv comes from all
datasets; plots.csv, plot_crops.csv, plot_seasons.csv and farms.csv from each farm's
latest dataset only.
"""

import argparse
import csv
import io
import json
import zipfile
from pathlib import Path
from typing import Any

from app.research_inbox.main import get_inbox_settings

LATEST = ("plots.csv", "plot_crops.csv", "plot_seasons.csv", "farms.csv")


def collect(inbox_dir: Path, out: Path) -> dict[str, int]:
    out.mkdir(parents=True, exist_ok=True)
    tables: dict[str, list[dict[str, Any]]] = {name: [] for name in (*LATEST, "work.csv")}
    for folder in sorted((inbox_dir / "participants").iterdir()):
        datasets = sorted(folder.glob("*.zip"))
        for i, path in enumerate(datasets):
            latest = i == len(datasets) - 1
            with zipfile.ZipFile(path) as archive:
                meta = json.loads(archive.read("meta.json"))
                extra = {"participant": meta["participant"], "quarter": meta["quarter"]}
                names = ["work.csv"] + ([n for n in LATEST if n != "farms.csv"] if latest else [])
                for name in names:
                    if name not in archive.namelist():
                        continue
                    reader = csv.DictReader(io.StringIO(archive.read(name).decode()))
                    tables[name].extend({**extra, **row} for row in reader)
                if latest:
                    tables["farms.csv"].append({**extra, "schema_version": meta["schema_version"],
                                                **meta["farm"]})  # fmt: skip
    counts = {}
    for name, rows in tables.items():
        columns: list[str] = []
        for row in rows:
            columns += [c for c in row if c not in columns]
        with (out / name).open("w", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=columns or ["participant"])
            writer.writeheader()
            writer.writerows(rows)
        counts[name] = len(rows)
    return counts


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    counts = collect(Path(get_inbox_settings().inbox_dir), args.out)
    for name, n in counts.items():
        print(f"{name}: {n} Zeilen")


if __name__ == "__main__":
    main()
