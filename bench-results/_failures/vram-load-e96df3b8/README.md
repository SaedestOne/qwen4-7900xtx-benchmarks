# Strata standard benchmark: AMD Radeon RX 7900 XTX

Protocol `strata-qwen38-thinking-v1-draft.1` (draft), run `20261216T101204Z-e96df3b8`, started 2026-12-16T10:12:04Z. **Status: partial.**

Written by `strata bench run`. The machine-readable result is [results.json](results.json); every request, its raw usage and timings and the client event offsets are in [outputs.jsonl](outputs.jsonl).

This run is not a complete standard result:

- the warm-up request failed (server_error); the measured stages were not run

## Hardware and software

- GPU: AMD Radeon RX 7900 XTX (24.0 GiB dedicated)
- CPU: AMD Ryzen 7 7800X3D 8-Core Processor; RAM: 31.2 GiB
- Storage of the model files: ssd Samsung SSD 990 PRO 1TB (nvme)
- OS: Windows 10.0.26300; drivers: gpu-driver 32.0.32029.2010; runtime: not measured
- Strata commit: `d0974216df54da94e980d64c046f3c1e2699414b`; engine 0.1.49.1; release build
- Background work: single display 1x 2560x1440 attached; RadeonSoftware UI closed; power plan High performance; no other GPU clients

## Model and configuration

- Model: qwen4-35b-a3b-ud-q4_k_xl; quantization UD-Q4_K_XL; revision 85a51187d937d87d799be9a10fa30732ee31432c; source revision not measured
- Files: `Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf` `e726deb276e49404...`; `Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf` `419b93856e79a6f2...`; `draft_vocab.bin` `b1e1d3a7a9e4bf86...`; `expert-profile-40x256.bin` `2d2b771dcf90d3a9...`; `qwen4-35b-a3b-dflash2-q8_0.pack` `5c4d43d07f0c8a52...`; `trunk40.gguf` `5b554d635155df5b...`
- Track: **custom** (Strata 0.2.29 / component 0.1.73-hip-rdna3 (stock); Qwen4-35B-A3B UD-Q4_K_XL; thinking on, protocol request effort xhigh; DFlash2 q8_0 --spec 8; 131072 ctx; kv int8; expert-cache auto)
- Context 131072 tokens; server capacity 1 slot(s)
- Sampling: temperature 1.0, top_p 0.95, top_k 20, min_p 0.0, presence_penalty 0.0, repetition_penalty 1.0, reasoning_effort xhigh; thinking on, preserved
- Engine options: `config.json`; chat template: `provenance/chat_template.jinja`

## Method

The frozen requests of `bench/prompts/standard-v1` (corpus `e75eff8b9feea04f...`) were sent over loopback HTTP, streaming, one at a time, in this order: 1 warm-up (excluded), 3 repetitions of the short, 4K and 16K prompts, and the twelve sanity checks. Prompt and decode speed are the engine's own `timings`; time to first token is the client's monotonic clock from dispatch to the first nonempty reasoning, answer or tool-call delta. No request was retried. Time after the model loaded: 0 min 3 s.

## Results

| Case | Prompt tok/s | Decode tok/s | TTFT s | First answer s | Total s | Capped |
| --- | --- | --- | --- | --- | --- | --- |
| short | n/a | not measured | not measured | not measured | not measured | 0/3 |
| prompt-4k | not measured | not measured | not measured | not measured | not measured | 0/3 |
| prompt-16k | not measured | not measured | not measured | not measured | not measured | 0/3 |

Cells are median (min-max) n=samples. Short is a prompt of about 80 tokens: its prompt rate is dominated by the fixed cost of a request, so it is not shown; read prompt speed from prompt-4k and prompt-16k. Capped = requests that reached the 512-token cap, reasoning and answer together. A capped request's total time is the time to the cap, not to an answer, and it has no first-answer time when it was still reasoning.

| Phase | Planned | Completed | Truncated | Failed | Skipped |
| --- | ---: | ---: | ---: | ---: | ---: |
| warmup | 1 | 0 | 0 | 1 | 0 |
| performance | 9 | 0 | 0 | 0 | 9 |
| sanity | 12 | 0 | 0 | 0 | 12 |
| concurrency | 12 | 0 | 0 | 0 | 12 |

Sanity checks: **0 of 12**.

| Case | Result | Reason |
| --- | --- | --- |
| I1 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| I2 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| I3 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| I4 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| R1 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| R2 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| R3 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| R4 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| T1 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| T2 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| T3 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |
| T4 | fail | the request was skipped: the warm-up request failed (server_error); the measured stages were not run |

Concurrency rounds (four requests released together):

| Round | Wall s | Output tokens | Aggregate tok/s | Failed |
| ---: | ---: | ---: | ---: | ---: |
| 1 | None | None | None | 0 |
| 2 | None | None | None | 0 |
| 3 | None | None | None | 0 |

## Failures, exclusions and limitations

- warmup failed: server_error (verify: layer 15 never rang (unspecified launch failure))
- Excluded from speed summaries: concurrency-r1-c1: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r1-c2: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r1-c3: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r1-c4: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r2-c1: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r2-c2: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r2-c3: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r2-c4: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r3-c1: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r3-c2: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r3-c3: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: concurrency-r3-c4: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-prompt-16k-r1: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-prompt-16k-r2: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-prompt-16k-r3: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-prompt-4k-r1: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-prompt-4k-r2: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-prompt-4k-r3: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-short-r1: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-short-r2: skipped: the warm-up request failed (server_error); the measured stages were not run
- Excluded from speed summaries: performance-short-r3: skipped: the warm-up request failed (server_error); the measured stages were not run
- Prompt-prefix reuse is the shared template prefix only; the cache was not emptied between requests, and the expert cache stays warm and evolves. These are not cold-model measurements.
- Output caps include reasoning; a request that reaches its cap is `truncated` and fails its sanity check.
- The runner cannot see other programs on the machine, the repeat-stop and loop-recovery switches of the server, or the quantization repository's revision; see `missing` in results.json for every value it could not read.
- The server had answered no request before this run (a freshly loaded engine).
