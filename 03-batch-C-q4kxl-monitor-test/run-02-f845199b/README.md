# Strata standard benchmark: AMD Radeon RX 7900 XTX

Protocol `strata-qwen38-thinking-v1-draft.1` (draft), run `20261212T120547Z-f845199b`, started 2026-12-12T12:05:47Z. **Status: complete.**

Written by `strata bench run`. The machine-readable result is [results.json](results.json); every request, its raw usage and timings and the client event offsets are in [outputs.jsonl](outputs.jsonl).

## Hardware and software

- GPU: AMD Radeon RX 7900 XTX (24.0 GiB dedicated)
- CPU: AMD Ryzen 7 7800X3D 8-Core Processor; RAM: 31.2 GiB
- Storage of the model files: ssd Samsung SSD 990 PRO 1TB (nvme)
- OS: Windows 10.0.26300; drivers: gpu-driver 32.0.32029.2010; runtime: not measured
- Strata commit: `d0974216df54da94e980d64c046f3c1e2699414b`; engine 0.1.49.1; release build
- Background work: Windows 11 desktop idle; second monitor physically unplugged from XTX and Strata server freshly restarted before this series; MyApp knowledge-engine launcher idle (port 8765); no other GPU load

## Model and configuration

- Model: qwen4-35b-a3b-ud-q4_k_xl; quantization UD-Q4_K_XL; revision 85a51187d937d87d799be9a10fa30732ee31432c; source revision not measured
- Files: `trunk40.gguf` `5b554d635155df5b...`
- Track: **custom** (3 consecutive standard-v1 runs, monitor+reset test: identical live server/config as batch 2 (UD-Q4_K_XL, thinking ON effort=high). Before this series: second monitor physically unplugged from the RX 7900 XTX (VRAM freed) and the Strata server freshly restarted (process start 07:00:32) so the expert cache was re-sized with the freed VRAM. No config changes, no restarts during the series. Engine: strata-q4-lite 0.1.49.1-windows-x86_64-hip-local (locally built HIP engine, installed 2026-12-11). Model: Qwen4-35B-A3B UD-Q4_K_XL (Unsloth GGUF, HF snapshot 85a51187d937d87d799be9a10fa30732ee31432c), Strata pack qwen4-35b-a3b-ud-q4_k_xl, trunk40.gguf + PLE shard 2-of-2 + expert-profile-40x256.bin. Drafting: DFlash2 q8_0 (--spec 8 --draft-conf 0.35 --lookup-chain 3). Serving: --prefill 4096 --kv int8 --kv-resident 32768 --max-context 131072 --vram-reserve-mib 1024 --expert-cache auto. Hardware: AMD RX 7900 XTX 24 GB (gfx1100), Ryzen 7 7800X3D, 32 GB DDR5, Windows 11. HTTP-only against the same live server. Optional concurrency stage included.)
- Context 131072 tokens; server capacity 1 slot(s)
- Sampling: temperature 1.0, top_p 0.95, top_k 20, min_p 0.0, presence_penalty 0.0, repetition_penalty 1.0, reasoning_effort xhigh; thinking on, preserved
- Engine options: `config.json`; chat template: `provenance/chat_template.jinja`

## Method

The frozen requests of `bench/prompts/standard-v1` (corpus `e75eff8b9feea04f...`) were sent over loopback HTTP, streaming, one at a time, in this order: 1 warm-up (excluded), 3 repetitions of the short, 4K and 16K prompts, and the twelve sanity checks. Prompt and decode speed are the engine's own `timings`; time to first token is the client's monotonic clock from dispatch to the first nonempty reasoning, answer or tool-call delta. No request was retried. Time after the model loaded: 0 min 42 s.

## Results

| Case | Prompt tok/s | Decode tok/s | TTFT s | First answer s | Total s | Capped |
| --- | --- | --- | --- | --- | --- | --- |
| short | n/a | 244.5 (208.9-258.0) n=3 | 0.14 (0.12-0.14) n=3 | not measured | 2.2 (2.1-2.6) n=3 | 3/3 |
| prompt-4k | 6279.4 (6211.2-6289.1) n=3 | 209.1 (183.0-219.9) n=3 | 0.67 (0.66-0.69) n=3 | not measured | 3.1 (3.0-3.5) n=3 | 3/3 |
| prompt-16k | 6970.9 (6951.1-6994.2) n=3 | 186.6 (172.5-226.9) n=3 | 2.36 (2.36-2.39) n=3 | not measured | 5.1 (4.6-5.3) n=3 | 3/3 |

Cells are median (min-max) n=samples. Short is a prompt of about 80 tokens: its prompt rate is dominated by the fixed cost of a request, so it is not shown; read prompt speed from prompt-4k and prompt-16k. Capped = requests that reached the 512-token cap, reasoning and answer together. A capped request's total time is the time to the cap, not to an answer, and it has no first-answer time when it was still reasoning.

| Phase | Planned | Completed | Truncated | Failed | Skipped |
| --- | ---: | ---: | ---: | ---: | ---: |
| warmup | 1 | 0 | 1 | 0 | 0 |
| performance | 9 | 0 | 9 | 0 | 0 |
| sanity | 12 | 12 | 0 | 0 | 0 |
| concurrency | 12 | 0 | 12 | 0 | 0 |

Sanity checks: **10 of 12**.

| Case | Result | Reason |
| --- | --- | --- |
| I1 | pass | the expected JSON value |
| I2 | fail | the answer is not one strict JSON value (Expecting value: line 1 column 1 (char 0)) |
| I3 | pass | the expected JSON value |
| I4 | pass | the exact expected text |
| R1 | pass | the exact expected text |
| R2 | pass | the exact expected text |
| R3 | pass | the exact expected text |
| R4 | fail | the answer is not one strict JSON value (Expecting value: line 1 column 1 (char 0)) |
| T1 | pass | the expected tool call |
| T2 | pass | the expected tool call |
| T3 | pass | the expected tool call |
| T4 | pass | the expected tool call |

Concurrency rounds (four requests released together):

| Round | Wall s | Output tokens | Aggregate tok/s | Failed |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 9.907 | 2048 | 206.722519 | 0 |
| 2 | 9.938 | 2048 | 206.077682 | 0 |
| 3 | 9.796 | 2048 | 209.064924 | 0 |

## Failures, exclusions and limitations

- No request failed.
- Excluded from speed summaries: concurrency-r1-c1: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r1-c2: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r1-c3: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r1-c4: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r2-c1: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r2-c2: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r2-c3: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r2-c4: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r3-c1: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r3-c2: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r3-c3: first_answer_s is not available for this request
- Excluded from speed summaries: concurrency-r3-c4: first_answer_s is not available for this request
- Excluded from speed summaries: performance-prompt-16k-r1: first_answer_s is not available for this request
- Excluded from speed summaries: performance-prompt-16k-r2: first_answer_s is not available for this request
- Excluded from speed summaries: performance-prompt-16k-r3: first_answer_s is not available for this request
- Excluded from speed summaries: performance-prompt-4k-r1: first_answer_s is not available for this request
- Excluded from speed summaries: performance-prompt-4k-r2: first_answer_s is not available for this request
- Excluded from speed summaries: performance-prompt-4k-r3: first_answer_s is not available for this request
- Excluded from speed summaries: performance-short-r1: first_answer_s is not available for this request
- Excluded from speed summaries: performance-short-r2: first_answer_s is not available for this request
- Excluded from speed summaries: performance-short-r3: first_answer_s is not available for this request
- Prompt-prefix reuse is the shared template prefix only; the cache was not emptied between requests, and the expert cache stays warm and evolves. These are not cold-model measurements.
- Output caps include reasoning; a request that reaches its cap is `truncated` and fails its sanity check.
- The runner cannot see other programs on the machine, the repeat-stop and loop-recovery switches of the server, or the quantization repository's revision; see `missing` in results.json for every value it could not read.
- The server had answered 70 request(s) before this run.
