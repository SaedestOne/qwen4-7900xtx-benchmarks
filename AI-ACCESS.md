# AI Access Guide

This repository is the published archive of the RX 7900 XTX / Qwen4-35B-A3B benchmark
series. This file tells another AI agent (or a fresh session) how to find, read, and
extend it.

- **Repo:** https://github.com/SaedestOne/qwen4-7900xtx-benchmarks
- **Owner:** `SaedestOne` (GitHub user ID `368194621`)
- **Visibility:** public — read access needs no credentials
- **Local clone:** `C:\Projects\qwen4-7900xtx-benchmarks`
- **Source of truth:** `C:\Projects\MyApp\bench-results-master` (original, unmodified)

## Read access (no login required)

Clone anonymously:

```powershell
git clone https://github.com/SaedestOne/qwen4-7900xtx-benchmarks.git
```

Fetch individual files over HTTPS:

```
https://raw.githubusercontent.com/SaedestOne/qwen4-7900xtx-benchmarks/main/README.md
https://raw.githubusercontent.com/SaedestOne/qwen4-7900xtx-benchmarks/main/REPORT.md
```

Public REST API (unauthenticated, 60 requests/hour per IP):

```
https://api.github.com/repos/SaedestOne/qwen4-7900xtx-benchmarks
https://api.github.com/repos/SaedestOne/qwen4-7900xtx-benchmarks/contents/04-batch-D-iq4xs-monitor-off
```

## Write access (push, open issues, create releases)

The `gh` CLI is installed and already authenticated on this machine for `SaedestOne`
with scopes `repo`, `read:org`, `gist`. The token lives in the Windows keyring, so no
token needs to be pasted or stored in a file.

`gh` is **not on the PATH of already-running shells**. Use the full path, or refresh
`PATH` first:

```powershell
$gh = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GitHub.cli_Microsoft.Winget.Source_8wekyb3d8bbwe\bin\gh.exe"

# or, in a fresh shell:
$env:PATH += ";$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GitHub.cli_Microsoft.Winget.Source_8wekyb3d8bbwe\bin"
```

Verify identity:

```powershell
gh auth status
gh api user --jq .login      # -> SaedestOne
```

Push changes (credential helper is configured globally via `gh auth setup-git`):

```powershell
git -C C:\Projects\qwen4-7900xtx-benchmarks add -A
git -C C:\Projects\qwen4-7900xtx-benchmarks commit -m "Describe the change"
git -C C:\Projects\qwen4-7900xtx-benchmarks push
```

Git identity is set globally to `SaedestOne <368194621+SaedestOne@users.noreply.github.com>`.

If authentication ever breaks, re-run device login (prints a one-time code, opens the
browser, waits for approval):

```powershell
gh auth login --hostname github.com --git-protocol https --web
```

## What is in here

Top-level:

| Path | Contents |
|---|---|
| `README.md` | Master archive report: provenance, batch table, headline medians, caveats |
| `REPORT.md` | Issue-ready writeup (the text intended for the Strata issue) |
| `01-batch-A-iq4xs-thinking-off/` | 9 runs, UD-IQ4_XS, thinking OFF, two monitors attached |
| `02-batch-B-q4kxl-thinking-on/` | 5 runs, UD-Q4_K_XL, thinking ON (effort=high), two monitors |
| `03-batch-C-q4kxl-monitor-test/` | 3 runs, Q4_K_XL after second-monitor unplug + server restart |
| `04-batch-D-iq4xs-monitor-off/` | 3 runs, IQ4_XS after same unplug + restart (best-case config) |
| `05-engine-logs/` | Engine log excerpts (VRAM warnings, expert cache, draft acceptance) |
| `06-console-output/` | `strata bench run` console output for batches C and D |

Every `run-NN-<hash>/` folder contains:

| File | Meaning |
|---|---|
| `results.json` | Machine-readable per-case medians (decode, prefill, TTFT, sanity) |
| `outputs.jsonl` | One JSON object per request: prompt, response, timings, usage |
| `README.md` | Per-run report as written by the bench CLI |
| `config.json` | Sampling/server defaults captured at run time |
| `provenance/` | `chat_template.jinja`, `corpus-build.json`, `corpus-manifest.sha256` |

Total: 20 runs, 440 requests, 0 failed, 0 skipped, all exit codes 0.

## Fast orientation for an agent

1. Read `README.md` for the headline table and caveats — it is self-contained.
2. Read `REPORT.md` for the narrative that was written for publication.
3. To compare configs numerically, parse `*/run-*/results.json`; the case names are
   `short`, `prompt-4k`, `prompt-16k`, plus the concurrency stage.
4. To audit a single number, go from `results.json` to the matching `outputs.jsonl`
   line and then to the engine log in `05-engine-logs/`.

Known anomalies, already documented — do not "fix" them:

- `01-batch-A-iq4xs-thinking-off/run-01-c4741fdb` carries `UD-Q4_K_XL` metadata
  because of a mid-batch labeling fix, but it ran against the IQ4_XS server.
- Batch D free VRAM sits at ~1,003–1,063 MiB, right at the 1,024 MiB reserve line.
- Test `I2` fails strict-JSON parsing in every run of both configs; it is a suite
  quirk (markdown fences at temperature 1.0), not a config-specific regression.

## Machine used for the runs

AMD RX 7900 XTX 24 GiB (gfx1100), Ryzen 7 7800X3D, 32 GB DDR5, Samsung 990 PRO NVMe,
Windows 10.0.26300, driver 32.0.32029.2010, engine `0.1.49.1
windows-x86_64-hip-local` (locally built, commit `d0974216`), DFlash2 q8_0 drafting.
