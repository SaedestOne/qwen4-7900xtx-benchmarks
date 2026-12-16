#!/usr/bin/env python3
"""Validate standard-suite results and rebuild the pooled table.

Checks every ``results.json`` under ``bench-results/`` against the parts of the
result contract this archive depends on, recomputes each published summary from
its own per-request records, and prints a pooled table.

Exit codes: 0 = every run valid, 1 = at least one problem (printed).

    python tools/validate_results.py
    python tools/validate_results.py --root archive
"""

from __future__ import annotations

import argparse
import json
import statistics
import sys
from pathlib import Path

FORMAT = "strata-standard-benchmark"
CASES = ("short", "prompt-4k", "prompt-16k")
REQUIRED_TOP = (
    "format", "schema_version", "protocol", "run", "hardware", "software",
    "model", "configuration", "request_counts", "requests", "summaries",
    "quality",
)
REQUIRED_REQUEST = ("id", "phase", "case_id", "status", "tokens", "metrics")
# published summary medians must agree with the records they cite
TOLERANCE = 1e-6


class Problems:
    def __init__(self) -> None:
        self.items: list[str] = []

    def add(self, run: str, message: str) -> None:
        self.items.append(f"{run}: {message}")

    def __bool__(self) -> bool:
        return bool(self.items)


def check_run(path: Path, problems: Problems) -> dict | None:
    name = path.parent.name
    try:
        doc = json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001 - report and continue
        problems.add(name, f"not readable as JSON ({exc})")
        return None

    if not isinstance(doc, dict):
        problems.add(name, "top level is not an object")
        return None

    missing = [k for k in REQUIRED_TOP if k not in doc]
    if missing:
        problems.add(name, f"missing top-level keys: {', '.join(missing)}")
        return None

    if doc["format"] != FORMAT:
        problems.add(name, f"format is {doc['format']!r}, expected {FORMAT!r}")

    protocol = doc.get("protocol") or {}
    if not protocol.get("id"):
        problems.add(name, "protocol.id is empty")

    requests = doc.get("requests") or []
    if not requests:
        problems.add(name, "no requests recorded")
        return None

    by_id = {}
    for req in requests:
        miss = [k for k in REQUIRED_REQUEST if k not in req]
        if miss:
            problems.add(name, f"request {req.get('id', '?')} missing {', '.join(miss)}")
            continue
        if req["id"] in by_id:
            problems.add(name, f"duplicate request id {req['id']}")
        by_id[req["id"]] = req

    failed = [r["id"] for r in requests if r.get("status") in ("failed", "error", "skipped")]
    if failed:
        problems.add(name, f"{len(failed)} request(s) not ok: {', '.join(failed[:5])}")

    def value_of(req: dict, metric: str) -> float | None:
        """A metric lives in `metrics` (engine rates) or `timings` (client times)."""
        for block in ("metrics", "timings"):
            value = (req.get(block) or {}).get(metric)
            if isinstance(value, (int, float)):
                return float(value)
        return None

    # Recompute every summary from the request records it claims to summarise.
    for summary in doc.get("summaries") or []:
        metric = summary.get("metric")
        ids = summary.get("included_request_ids") or []
        values = []
        for rid in ids:
            req = by_id.get(rid)
            if req is None:
                problems.add(name, f"summary cites unknown request {rid}")
                continue
            value = value_of(req, metric)
            if value is not None:
                values.append(value)
        if not values:
            # a null median is legitimate (e.g. every request was capped, so there
            # is no first-answer time); only a claimed median with no evidence is a fault
            if summary.get("median") is not None:
                problems.add(
                    name,
                    f"summary {summary.get('case_id')}/{metric} reports a median but no usable values",
                )
            continue
        recomputed = statistics.median(values)
        published = summary.get("median")
        if not isinstance(published, (int, float)):
            problems.add(name, f"summary {summary.get('case_id')}/{metric} has no median")
        elif abs(recomputed - float(published)) > TOLERANCE:
            problems.add(
                name,
                f"summary {summary.get('case_id')}/{metric}: published {published} "
                f"!= recomputed {recomputed}",
            )
        if summary.get("n") not in (None, len(values)):
            problems.add(
                name,
                f"summary {summary.get('case_id')}/{metric}: n={summary.get('n')} "
                f"but {len(values)} values",
            )

    quality = doc.get("quality") or {}
    if isinstance(quality.get("passed"), int) and isinstance(quality.get("total"), int):
        if quality["passed"] > quality["total"]:
            problems.add(name, "quality.passed exceeds quality.total")

    return doc


def arm_of(doc: dict) -> str:
    """Group runs into arms without needing a label file."""
    model = doc.get("model") or {}
    cfg = doc.get("configuration") or {}
    quant = model.get("quantization") or model.get("name") or "unknown-quant"

    prefill = cfg.get("prefill")
    if isinstance(prefill, dict):
        prefill = prefill.get("--prefill")
    kv = cfg.get("kv_cache") if isinstance(cfg.get("kv_cache"), dict) else {}
    kv_type = kv.get("--kv")
    kv_res = kv.get("--kv-resident")

    bits = [str(quant)]
    if prefill:
        bits.append(f"prefill {prefill}")
    if kv_type:
        bits.append(f"kv {kv_type}/{kv_res}" if kv_res else f"kv {kv_type}")
    return " · ".join(bits)


def pooled(docs: list[tuple[str, dict]]) -> str:
    lines = []
    arms: dict[str, list[dict]] = {}
    for _, doc in docs:
        arms.setdefault(arm_of(doc), []).append(doc)

    lines.append("| arm | case | decode tok/s (median) | range | n | prefill tok/s (median) |")
    lines.append("|---|---|---|---|---|---|")
    for arm in sorted(arms):
        for case in CASES:
            decodes, prompts = [], []
            for doc in arms[arm]:
                for req in doc.get("requests") or []:
                    if req.get("phase") != "performance" or req.get("case_id") != case:
                        continue
                    metrics = req.get("metrics") or {}
                    if isinstance(metrics.get("decode_tps"), (int, float)):
                        decodes.append(float(metrics["decode_tps"]))
                    if isinstance(metrics.get("prompt_tps"), (int, float)):
                        prompts.append(float(metrics["prompt_tps"]))
            if not decodes:
                continue
            d_med = statistics.median(decodes)
            # `short` is an ~80-token prompt: its rate is dominated by per-request
            # fixed cost, so the runner suppresses it and so does this table.
            p_med = statistics.median(prompts) if prompts and case != "short" else None
            lines.append(
                f"| {arm} | {case} | {d_med:.1f} | "
                f"{min(decodes):.1f}-{max(decodes):.1f} | {len(decodes)} | "
                f"{'-' if p_med is None else f'{p_med:,.0f}'} |"
            )
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", default="bench-results", help="folder of run directories")
    parser.add_argument("--write-summary", action="store_true",
                        help="also write <root>/pooled.md")
    args = parser.parse_args()

    root = Path(args.root)
    if not root.is_dir():
        print(f"no such folder: {root}", file=sys.stderr)
        return 1

    paths = sorted(root.glob("*/results.json"))
    if not paths:
        print(f"no results.json under {root}", file=sys.stderr)
        return 1

    problems = Problems()
    valid: list[tuple[str, dict]] = []
    for path in paths:
        doc = check_run(path, problems)
        if doc is not None:
            valid.append((path.parent.name, doc))

    print(f"validated {len(valid)}/{len(paths)} run(s) under {root}\n")
    table = pooled(valid)
    print(table)

    if args.write_summary and valid:
        (root / "pooled.md").write_text(
            "# Pooled results\n\nRebuilt from `results.json` by "
            "`tools/validate_results.py`.\n\n" + table + "\n",
            encoding="utf-8",
        )
        print(f"\nwrote {root / 'pooled.md'}")

    if problems:
        print("\nPROBLEMS", file=sys.stderr)
        for item in problems.items:
            print(f"  - {item}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
