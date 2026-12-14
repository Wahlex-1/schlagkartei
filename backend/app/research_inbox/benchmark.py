"""Rough comparison values from the donated datasets (ADR-059).

Per farm, season and fixed work type: working hours per hectare and pass (field time
of everyone including helpers, without travel), like the farm's own report. Only the
median and the middle half over all farms leave the inbox, and only where at least
`MIN_FARMS` farms have a value, so no single farm can be read from them.
"""

import csv
import io
import statistics
import zipfile
from collections import defaultdict
from datetime import date
from pathlib import Path
from typing import Any

MIN_FARMS = 5
# Only farms the researcher has checked count, so made-up farms cannot single
# out a real one through the median.
APPROVED = "approved"
# Less area than this in a season makes a farm's value too random to count.
MIN_AREA_M2 = 5000


def season_of(day: date) -> int:
    """Named after the vintage: November to October (as the reports)."""
    return day.year + 1 if day.month >= 11 else day.year


def _number(value: str) -> float:
    return float(value) if value else 0.0


def training_group(training: str) -> str | None:
    """Both bows together; own wording does not count (as app.models.plots)."""
    if training in ("flat_bow", "half_bow"):
        return "bow"
    return training if training in ("cordon", "minimal", "reverse") else None


def farm_values(archives: list[Path]) -> dict[tuple[int, str, str], float]:
    """AKh/ha per (season, work type key, training group) of one farm, from all its
    datasets. The group "" holds all plots; the others only plots with that training
    in the wine year (ADR-099)."""
    plot_area: dict[str, float] = {}
    training: dict[tuple[str, int], str] = {}
    rows: list[dict[str, str]] = []
    for path in sorted(archives):
        with zipfile.ZipFile(path) as archive:
            names = archive.namelist()
            if "plots.csv" in names:
                for p in csv.DictReader(io.StringIO(archive.read("plots.csv").decode())):
                    plot_area[p["plot"]] = _number(p["area_m2"])
            if "plot_seasons.csv" in names:
                text = archive.read("plot_seasons.csv").decode()
                for s in csv.DictReader(io.StringIO(text)):
                    if (group := training_group(s["training"])) and s["season"].isdigit():
                        training[(s["plot"], int(s["season"]))] = group
            if "work.csv" in names:
                rows += csv.DictReader(io.StringIO(archive.read("work.csv").decode()))

    def groups(plot: str, season: int) -> tuple[str, ...]:
        group = training.get((plot, season))
        return ("", group) if group else ("",)

    hours: dict[tuple[int, str, str], float] = defaultdict(float)
    # Area of one pass: each entry once, a plot at most once per work type and day.
    pass_area: dict[tuple[str, str, str], float] = defaultdict(float)
    counted: set[tuple[str, str]] = set()
    for r in rows:
        key = r["work_type_key"]
        if not key or r["source"] == "check" or r["counts_area"] != "true":
            continue
        season = season_of(date.fromisoformat(r["date"]))
        field_s = _number(r["field_time_s"])
        entry = (r["session"], r["plot"])
        first = entry not in counted
        counted.add(entry)
        helpers = int(_number(r["helpers"])) if first else 0
        for group in groups(r["plot"], season):
            hours[(season, key, group)] += field_s * (1 + helpers) / 3600
        if first and r["plot"]:
            pass_key = (r["date"], key, r["plot"])
            limit = plot_area.get(r["plot"])
            m2 = _number(r["worked_area_m2"])
            if limit:
                m2 = max(0.0, min(m2, limit - pass_area[pass_key]))
            pass_area[pass_key] += m2

    area: dict[tuple[int, str, str], float] = defaultdict(float)
    for (day, key, plot), m2 in pass_area.items():
        season = season_of(date.fromisoformat(day))
        for group in groups(plot, season):
            area[(season, key, group)] += m2
    return {
        k: hours[k] / (m2 / 10_000) for k, m2 in area.items() if m2 >= MIN_AREA_M2 and hours.get(k)
    }


def coarse(value: float) -> float:
    """Rounded, so small shifts cannot be traced back to one farm."""
    return round(value, 2 if value < 1 else 1)


def _spread(farms: list[float]) -> dict[str, Any]:
    q1, median, q3 = statistics.quantiles(farms, n=4, method="inclusive")
    return {"farms": len(farms), "median": coarse(median), "p25": coarse(q1), "p75": coarse(q3)}


def benchmarks(participants: Path) -> dict[str, dict[str, dict[str, Any]]]:
    """{season: {work type key: {farms, median, p25, p75, by_training}}} with enough
    farms; by_training holds the same per training group, again only with enough farms."""
    values: dict[tuple[int, str, str], list[float]] = defaultdict(list)
    if participants.is_dir():
        for folder in participants.iterdir():
            if not (folder / APPROVED).is_file():
                continue
            archives = list(folder.glob("*.zip"))
            if archives:
                for k, v in farm_values(archives).items():
                    values[k].append(v)
    out: dict[str, dict[str, dict[str, Any]]] = defaultdict(dict)
    for (season, key, group), farms in sorted(values.items()):
        if group or len(farms) < MIN_FARMS:
            continue
        by_training = {
            g: _spread(f)
            for (s, k, g), f in sorted(values.items())
            if g and s == season and k == key and len(f) >= MIN_FARMS
        }
        out[str(season)][key] = _spread(farms) | {"by_training": by_training}
    return dict(out)
