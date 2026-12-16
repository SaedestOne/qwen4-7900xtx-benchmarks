# AI Access Guide

This repository is the published benchmark archive for Qwen4-35B-A3B on a single
AMD RX 7900 XTX. This file tells another AI agent — or a fresh session with no
memory of how it was built — how to read it, trust it, extend it, and push to it.

- **Repo:** https://github.com/SaedestOne/qwen4-7900xtx-benchmarks
- **Owner:** `SaedestOne` (GitHub user ID `368194621`)
- **Visibility:** public — reading needs no credentials
- **Local clone:** `C:\Projects\qwen4-7900xtx-benchmarks`
- **Licence:** MIT for `tools/` and `.github/`; CC BY 4.0 for all measurements

## Read access (no login)

```powershell
git clone https://github.com/SaedestOne/qwen4-7900xtx-benchmarks.git
```

```
https://raw.githubusercontent.com/SaedestOne/qwen4-7900xtx-benchmarks/main/README.md
https://api.github.com/repos/SaedestOne/qwen4-7900xtx-benchmarks
```

## Write access

`gh` is installed and authenticated on this machine for `SaedestOne` with scopes
`repo`, `read:org`, `gist`. The token is in the Windows keyring; never paste it
into a file.

`gh` is **not on the PATH of already-running shells**:

```powershell
$env:PATH += ";$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GitHub.cli_Microsoft.Winget.Source_8wekyb3d8bbwe\bin"
gh auth status
```

Git identity is set globally to
`SaedestOne <368194621+SaedestOne@users.noreply.github.com>`, and `gh auth
setup-git` has configured the credential helper, so `git push` just works.

## Repository map

| Path | What it is |
|---|---|
| `README.md` | headline results, conditions, anomalies — start here |
| `METHODOLOGY.md` | the instrument, the workload, metric definitions, every limitation |
| `bench-results/` | one directory per run, machine-readable, validated by CI |
| `bench-results/_failures/` | runs that failed, kept as evidence rather than deleted |
| `archive/2026-12-12-xtx-qwen4/` | the earlier series, quarantined and marked non-comparable |
| `tools/validate_results.py` | recomputes every published median; the CI gate |
| `tools/run-bench.ps1` | the harness used for this batch |
| `tools/probe-display.ps1` | reports which GPU is driving the display |
| `LICENSE`, `LICENSE-DATA`, `CITATION.cff` | licensing and citation metadata |

Ignored on purpose: `bench-results/_logs/` (harness console captures containing
local paths; sanitised versions are committed under `bench-results/_logs/` only
when a batch is published).

## Reading a run

Each `bench-results/<date>-<arm>-<gpu>-<runid>/` contains `results.json`,
`README.md`, `outputs.jsonl`, `config.json`, `engine.log`, `provenance/`.

`results.json` top level:

| Key | Use |
|---|---|
| `protocol` | protocol id, runner commit, corpus hash, model-card revision (`null` = not pinned) |
| `run` | run id, status, timings, and the exact command line, with user paths redacted |
| `hardware` / `software` | GPU, driver, OS, engine version, `build_kind`, Strata commit |
| `model` | quantisation, HF revision, SHA-256 of every model file actually loaded |
| `configuration` | track, prefill, kv cache, expert cache, sampling the protocol requested |
| `requests` | one record per request: status, tokens, `timings`, `metrics` |
| `summaries` | per case + metric: median, min, max, n, and the request ids it covers |
| `quality` | sanity checks passed / total, with per-category breakdown |

To audit one number: take an id from `summaries[].included_request_ids`, find the
same `id` in `requests`, then the same `request_id` in `outputs.jsonl` to read
the actual prompt and the actual output.

Two traps:

- `summaries` values can be `null` with a non-zero `n` when every request was
  capped before producing that signal (e.g. `first_answer_s` for a thinking run).
  `null` means "no such event", not "missing data".
- `run.status` can be `complete` while requests inside it failed — the IQ4_XS
  NaN run does exactly this. Always check `requests[].status` and
  `quality.passed / total`, not just `run.status`.

## Reproducing or extending

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run-bench.ps1 `
  -ConfigPath <run config>.json -Label <arm> -Runs 5 `
  -Notes "<engine; quant; thinking; settings; display>" `
  -Quant <quant> -Revision <hf revision> -CustomPack "<pack description>"
```

Then:

```powershell
python tools\validate_results.py --root bench-results
```

Exit code 0 means every published median agrees with the records behind it. CI
runs this on every push; a mismatch fails the build, so do not "fix" a failing
summary by editing the number — rebuild the summary from the requests.

## Machine

AMD RX 7900 XTX 24 GiB (gfx1100), Ryzen 7 7800X3D, 32 GB DDR5, Samsung 990 PRO
NVMe, Windows 10.0.26300, driver 32.0.32029.2010, engine `strata-q4-lite`
component 0.1.49.1 (`BUILD.json`: `"source": "prebuilt"`; the `-local` folder
suffix is a packaging label, not a local build), DFlash2 q8_0 drafting.

The display is driven by the CPU's integrated GPU during benchmark runs so the
XTX carries no scanout.

## Known anomalies — documented, do not "fix"

- Sanity check `I2` fails in almost every run, and `R4` in most: the model wraps
  JSON in markdown fences at temperature 1.0. It is a suite quirk, present in
  both arms.
- One IQ4_XS run hit a non-finite output on long prompts (#879) and was moved to
  `bench-results/_failures/`. Do not delete it and do not pool it.
- `test`'s serving profile declares thinking off; the protocol's request body
  overrides it. This is verified in METHODOLOGY §3, and it is why the arm is
  labelled a protocol run rather than a max-speed run.
- The December archive's "locally built engine" and "second monitor" claims are
  retracted in `archive/2026-12-12-xtx-qwen4/README.md`. Do not repeat them.
