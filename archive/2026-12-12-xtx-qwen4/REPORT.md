**Reproduction status:** Measured locally

## What I measured

Full `standard-v1` suite (draft.1 protocol), **20 runs on one RX 7900 XTX across two Qwen4-35B-A3B configs on the same day**, same engine build, no config changes or restarts mid-series:

- **Config A — UD-IQ4_XS, thinking OFF** (max-speed profile): 12 runs total (9 with two monitors attached, 3 after unplugging the second monitor + server reset)
- **Config B — UD-Q4_K_XL, thinking ON** (effort=high): 8 runs total (5 with two monitors, 3 after the same unplug+reset)

Pooled decode medians (short / prompt-4k / prompt-16k), all on the same machine/day/engine:

| Config | short | 4k | 16k | prefill 4k / 16k | TTFT 16k | sanity |
|---|---|---|---|---|---|---|
| **A: IQ4_XS, thinking off** (2 monitors) | 248 | 221 | 229 | 6,355 / 7,060 | ~2.34 s | 10–11/12 |
| **B: Q4_K_XL, thinking on** (2 monitors) | 228 | 208 | 189 | 6,248 / 6,914 | ~2.39 s | 10–11/12 |
| **B: Q4_K_XL, thinking on** (1 monitor + reset) | 245 | 209 | 187 | 6,314 / 6,983 | ~2.36 s | 10/12 ×3 |
| **A: IQ4_XS, thinking off** (1 monitor + reset) | **249** | **220** | **232** | 6,270 / 7,064 | ~2.34 s | 11/12 ×3 |

Key findings:

- **Thinking-off IQ4_XS is the fastest config everywhere**: +8% short decode vs thinking-on Q4_K_XL, **+24% at 16k** (232 vs 187 tok/s). Prefill is within ~2% across all configs — it's compute-bound, not memory-bound.
- **Display load matters more than expected**: unplugging the second monitor + a fresh server restart eliminated all VRAM-free warnings and expert-cache shortfall lines on Q4_K_XL (was 9,523/10,240 slots + 444–578 MiB free), and let IQ4_XS fit **all 10,240 experts in VRAM** (17.50 GiB trunk vs 18.77). Short decode on Q4_K_XL gained ~7%; IQ4_XS's 16k decode hit its best-ever 232 tok/s and held across all three runs.
- **The 16k ceiling on Q4_K_XL (~187) did not move** with fully-resident experts — that dip is long-context attention cost at temp 1.0, not VRAM (consistent with the QSA-attention finding in #8288).

## Environment

- GPU: AMD Radeon RX 7900 XTX 24 GiB (gfx1100), driver 32.0.32029.2010
- CPU: AMD Ryzen 7 7800X3D 8-core · RAM: 32 GB DDR5 · model files on NVMe (Samsung 990 PRO 1TB)
- OS: Windows 10.0.26300
- Engine **0.1.49.1 `windows-x86_64-hip-local`** — a **locally built HIP engine** (commit `d0974216`), *not* the signed components feed
- Drafting: DFlash2 q8_0 (`--spec 8 --draft-conf 0.35 --lookup-chain 3`)

## Model + configuration

- `unsloth/Qwen4-35B-A3B-GGUF`, served via Strata pack + native/PLE split + `expert-profile-40x256.bin`, `--expert-cache auto`, `--max-context 131072`, `--kv int8`
  - **Config A:** quant `UD-IQ4_XS`, revision `3260a77d…`, thinking **off** (effort=off), `--prefill 6144 --kv-resident 20480`
  - **Config B:** quant `UD-Q4_K_XL`, revision `85a51187…`, thinking **on** (effort=high), `--prefill 4096 --kv-resident 32768`
- Sampling: suite defaults (T 1.0 / top_p 0.95 / top_k 20), reasoning_effort per config; server capacity 1

## Runs

```
strata bench run --url http://127.0.0.1:8080 --suite standard-v1 --track custom --track-notes … --custom-pack … --model-revision … --quantization … --optional-concurrency
```

9× config A (2 monitors), then 5× config B (2 monitors); server restart + second monitor unplugged; then 3× config B, then 3× config A. 15 s pause between runs; prefix/KV cache warm from run 2 onward. 22/22 required requests per run, 0 failed, 0 skipped, all rc 0.

## Results

Pooled per-request medians (min–max, engine-side):

**Config A — UD-IQ4_XS, thinking OFF (n=12):**

| Case | Decode tok/s | Prompt tok/s | TTFT s | Capped |
|---|---|---|---|---|
| short | **248.4** (222–263) | — | ~0.11 | 12/12 |
| prompt-4k | **220.5** (203–264) | **6,342** (6,072–6,540) | ~0.66 | 12/12 |
| prompt-16k | **229.5** (204–267) | **7,062** (6,817–7,154) | ~2.34 | 12/12 |

**Config B — UD-Q4_K_XL, thinking ON (n=8):**

| Case | Decode tok/s | Prompt tok/s | TTFT s | Capped |
|---|---|---|---|---|
| short | **228.9** (190–261) | — | ~0.12 | 8/8 |
| prompt-4k | **208.3** (183–235) | **6,268** (6,083–6,360) | ~0.67 | 8/8 |
| prompt-16k | **188.3** (172–227) | **6,922** (6,885–7,009) | ~2.38 | 8/8 |

Concurrency (4 requests at once, server capacity 1): config A 234–246 tok/s total/round; config B 197–226 tok/s total/round.

## Caveats

- **Config B VRAM pressure (2-monitor runs):** expert cache residency **9,523 / 10,240 (93%)** — 717 experts computed from RAM per token; only **444–578 MiB VRAM free** at request start (below the 1024 MiB reserve) → wider decode spread and the 16k dip. After unplugging the second monitor + restart: zero shortfall warnings, but free VRAM still tight (~1 GiB).
- **Config D free VRAM** sits right at the 1,024 MiB reserve line (one benign warning at 1,003 MiB during verify) — stable, but no headroom.
- DFlash2 draft acceptance ~**44–55%**; lookup-chain drafts rarely hit (1–2 of 194–239 windows).
- One run (`c4741fdb`, first of the IQ4_XS series) carries Q4_K_XL metadata due to a mid-batch labeling fix, but ran against the IQ4_XS server; kept with that note rather than deleted.

## Quality

- Sanity 10–11/12 in every run (instruction 3–4/4, retrieval 4/4, tool calls 4/4).
- **I2** fails strict-JSON parse in **every** run across **both** configs — a suite quirk (model answers correctly but wraps in markdown fences at T 1.0), not config-specific.
- 0 failed requests, 0 skipped, 0 broken streams across all 20 runs.

## Comparison

- [#9028](https://github.com/Niko1221/Strata/issues/9028) (routhjim): same GPU, Qwen4-35B-A3B UD-Q4_K_XL, 286 tok/s greedy with MTP + local patches. Different engine/build and greedy vs T 1.0 sampling — directional only, not a controlled delta.
- [#8330](https://github.com/Niko1221/Strata/issues/8330): RX 7900 XTX + Qwen4-35B-A3B UD-Q4_K_XL community thread.

## Artifacts

Per-run `README.md` + `results.json` + `outputs.jsonl`, post-run engine logs, and console output for all 20 runs (available on request / attachable as a gist).