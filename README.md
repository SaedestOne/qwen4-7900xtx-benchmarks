# Strata Benchmark Master Archive — RX 7900 XTX / Qwen4-35B-A3B

**Date:** 2026-12-12 · **Suite:** `standard-v1` (draft.1 protocol) · **Engine:** strata-q4-lite 0.1.49.1-windows-x86_64-hip-local (locally built HIP engine, commit `d0974216`)
**Hardware:** AMD RX 7900 XTX 24 GiB (gfx1100) · Ryzen 7 7800X3D · 32 GB DDR5 · Samsung 990 PRO NVMe · Windows 11 (10.0.26300), driver 32.0.32029.2010
**Total:** 20 runs, 440 requests, 0 failed, 0 skipped, all exit codes 0.

## Contents

| Folder | Config | Runs | Notes |
|---|---|---|---|
| `01-batch-A-iq4xs-thinking-off/` | UD-IQ4_XS, thinking OFF (max-speed profile) | 9 | Two monitors attached; server PID from ~05:50. Run-01 (`c4741fdb`) carries Q4_K_XL metadata but ran against the IQ4_XS server — mislabeled artifact of a mid-batch fix, kept for honesty (see caveat below). |
| `02-batch-B-q4kxl-thinking-on/` | UD-Q4_K_XL, thinking ON (effort=high) | 5 | Two monitors; expert cache 9,523/10,240 (93%) + VRAM-free warnings 444–578 MiB. |
| `03-batch-C-q4kxl-monitor-test/` | UD-Q4_K_XL, thinking ON | 3 | **Second monitor unplugged** + server restart 07:00:32 (PID 20756). Expert cache re-sized with freed VRAM; zero shortfall warnings. |
| `04-batch-D-iq4xs-monitor-off/` | UD-IQ4_XS, thinking OFF | 3 | One monitor + server restart 07:12:47 (PID 10572). **All 10,240 experts resident in VRAM** — the max-speed condition. |
| `05-engine-logs/` | Engine log excerpts per run/batch | 11 files | Batch B = cumulative snapshots after each run; C/D = per-run excerpts (VRAM warnings, expert cache, draft acceptance). |
| `06-console-output/` | Bench CLI console output for batches C & D | 6 files | Per-request lines as printed by `strata bench run`. |

Each run folder contains: `results.json` (machine-readable), `outputs.jsonl` (every request + raw usage/timings), `README.md` (per-run report written by the CLI), `config.json`, `provenance/`.

## Headline results (pooled per-request medians)

| Batch | Config | short decode | 4k decode | 16k decode | prefill 4k / 16k | TTFT 16k | sanity |
|---|---|---|---|---|---|---|---|
| **A** (n=9) | IQ4_XS, thinking off, 2 monitors | **248.4** | 220.8 | 228.8 | 6,355 / 7,060 | ~2.34 s | 10–11/12 |
| **B** (n=5) | Q4_K_XL, thinking on, 2 monitors | 227.7 | 208.0 | 188.9 | 6,248 / 6,914 | ~2.39 s | 10–11/12 |
| **C** (n=3) | Q4_K_XL, thinking on, 1 monitor + reset | 244.5 | 209.1 | 186.6 | 6,314 / 6,983 | ~2.36 s | 10/12 ×3 |
| **D** (n=3) | IQ4_XS, thinking off, 1 monitor + reset | **249.0** | **219.6** | **231.6** | 6,270 / 7,064 | ~2.34 s | 11/12 ×3 |

### What the comparison shows

1. **Thinking-off IQ4_XS is the fastest config everywhere** (batch D): 249 short / 220 4k / 232 16k decode. It beats thinking-on Q4_K_XL by ~8% on short and **+24% at 16k** (232 vs 187).
2. **Unplugging the second monitor + fresh server reset fixed VRAM pressure for both configs:**
   - Batch C (Q4_K_XL): zero VRAM-free warnings, no expert-shortfall lines (vs 444–578 MiB warnings in B); short decode +7% (244.5 vs 227.7). The 16k ceiling (~187) did **not** move — that dip is long-context attention cost, not VRAM.
   - Batch D (IQ4_XS): the smaller trunk (17.50 GiB vs 18.77) let **all 10,240 experts fit in VRAM** with one monitor; 16k decode improved to its best-ever 231.6 and held across all three runs.
3. **Prefill is config-independent** (~6.3k / ~7.0k tok/s everywhere) — it's compute-bound, not memory-bound.
4. **Quality is stable** (sanity 10–11/12 in every run; the single failure is I2's strict-JSON fence quirk, present in all 20 runs across all configs).

## Caveats & provenance notes

- **Run A1 (`c4741fdb`)**: metadata says UD-Q4_K_XL (the mid-batch labeling error we corrected), but timings match the IQ4_XS server. Kept in batch A with this note rather than deleted or re-labeled.
- **Batch D free VRAM** sits at ~1,003–1,063 MiB — right at the 1,024 MiB reserve line (one benign warning at 1,003 MiB during verify). Stable, but no headroom; if anything else grabs VRAM, expert paging returns.
- **Draft acceptance** ~44–55% depending on config; lookup-chain drafts rarely hit (1–2 of 194–239 windows).
- **Concurrency** stage included in every run (4 requests at once, server capacity 1): batch D rounds finished in 8.5–8.9 s vs 9.1–10.4 s on Q4_K_XL.
- Engine logs for batches A/B predate the per-run excerpt convention; B's cumulative snapshots are in `05-engine-logs/`.

## Reproduction

```powershell
strata bench run --url http://127.0.0.1:8080 --suite standard-v1 --track custom \
  --track-notes "<config description>" --quantization "<QUANT>" --model-revision "<REV>" \
  --custom-pack "<pack description>" --background "<system state>" --optional-concurrency
```

Run from `C:\Projects\MyApp` (results land in `<cwd>/bench-results/`). ~90–120 s per run; 15 s pause between runs. First run after a server restart is partly cold — warm-up included in batches C/D by design.