# bench-results

One directory per run, written by `strata bench run --suite standard-v1`. Nothing
in here is hand-edited: if a file disagrees with `results.json`, `results.json`
wins and CI fails.

## Naming

```
YYYY-MM-DD-standard-<gpu>-<run id>/        e.g. 2026-12-16-standard-rx-7900-xtx-d210cd6b
YYYY-MM-DD-<arm>-<gpu>-<run id>/           when a run needs a label beyond its id
```

The `-<run id>` suffix is the id the runner assigned (`run.id` inside
`results.json`, short form), so a folder name always maps back to exactly one run
record.

## What a run directory contains

| File | Written by | Meaning |
|---|---|---|
| `results.json` | runner | the whole record: protocol, hardware, software, model hashes, per-request metrics, per-case summaries |
| `README.md` | runner | the human-readable report for that single run |
| `outputs.jsonl` | runner | one JSON object per request: prompt, response, timings, token counts |
| `config.json` | runner | the serving configuration in force during the run |
| `engine.log` | runner | engine stdout/stderr, including VRAM headroom and expert-cache hit rates |
| `provenance/` | runner | `chat_template.jinja`, `corpus-build.json`, `corpus-manifest.sha256` |

Local user paths are redacted to `C:\Users\<user>\…` by the runner before it
writes `results.json`.

## Which runs belong to which arm

The folder name does not carry the configuration, on purpose — the configuration
lives in `results.json`. Group by:

- `model.quantization` — `UD-Q4_K_XL` or `UD-IQ4_XS`
- `configuration.prefill` / `configuration.kv_cache`
- `configuration.track_notes` — the free-text note recorded at run time

`tools/validate_results.py` groups on the first two and prints a pooled table;
that table is what `README.md` at the repository root quotes.

## Excluded from this folder

- `_logs/` — the harness console captures for the batch. They contain local
  filesystem paths, so they are sanitised before publication and kept out of the
  per-run record. Nothing in them is a measurement.
- `_failures/` — runs that failed to produce a measurement are moved there and
  documented individually, rather than quietly dropped. See
  `_failures/README.md`; one run in that folder is the only NaN event this
  archive has on record.

A run that failed to load the model never produced a token, so it is recorded in
the batch notes rather than published as a result.
