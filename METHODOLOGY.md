# Methodology

How every number in `bench-results/` was produced, what it means, and what it does
not mean. If you want to challenge a result, this file is the thing to attack.

## 1. Instrument

All runs come from one command:

```
strata bench run --profile <run-config> --suite standard-v1 --track custom ...
```

The runner is part of Strata itself (`strata 0.2.29`, protocol
`strata-qwen38-thinking-v1-draft.1`, runner commit recorded per run in
`results.json → protocol.git_commit`). It is **not** a script in this repo: this
repo only invokes it, collects its output, and validates it. That matters for
reproducibility — the instrument is public, versioned, and identical across
runs, so a third party can run the same thing and compare.

The runner starts the engine itself (`strata serve --profile <config>`) as a
child process, so each run gets a cold engine and a fresh model load. Model load
time is excluded from every reported number; `run.required_duration_s` is the
timed window. Because the engine is cold every time, there is no cross-run cache
warmth to control for: a "cold cache" arm would measure the same thing as every
other run in this archive.

## 2. Workload

The `standard-v1` suite is fixed and shipped with the runner. Per run:

| Phase | Requests | Output cap | Purpose |
|---|---|---|---|
| `warmup` | 1 | 128 tok | populate prompt cache / compile graphs; never reported |
| `performance` | 9 — `short` ×3, `prompt-4k` ×3, `prompt-16k` ×3 | 512 tok | the speed numbers |
| `sanity` | 12 — instruction ×4, retrieval ×4, tool-call ×4 | 2048 tok | correctness, not speed |
| `concurrency` | 12 — 4 requests × 3 rounds | 2048 tok | queuing behaviour, optional |

Inputs are generated from a pinned corpus
(`protocol.corpus_sha256 = e75eff8b…8407`), so prompt content is byte-identical
across machines. Prompts are not chosen by this repo.

`performance` requests are deliberately capped at 512 output tokens. Most
thinking-mode responses still reach the cap, which is recorded as
`finish_reason: "length"` and reported as `capped`. A capped number is an honest
"tokens per second over 512 generated tokens" — it is **not** time-to-answer.

## 3. Sampling and thinking settings

The runner injects the protocol's sampling into every request body, overriding
whatever the serving profile defaults to:

```json
{"temperature": 1.0, "top_p": 0.95, "top_k": 20, "min_p": 0.0,
 "presence_penalty": 0.0, "repetition_penalty": 1.0, "reasoning_effort": "xhigh"}
```

```json
{"enable_thinking": true, "preserve_thinking": true}
```

Consequences worth stating plainly:

- **No profile was edited to run these benchmarks.** The `test` arm's server
  profile has thinking off and effort off; the request-level overrides turn both
  on for the duration of a run. Its result therefore describes *IQ4_XS under the
  standard protocol*, not the profile's everyday behaviour.
- The `strataai` arm's server profile sets effort to `high`; the request sets
  `xhigh`. Request-level wins, so the run is protocol-conformant.
- Because settings are fixed by the protocol, the two arms are **not** a
  comparison of sampling choices. They differ in quantisation, thinking, and
  memory layout — see §6.

This override was **verified from the data, not assumed**. In all four published
IQ4_XS runs, every `prompt-4k` performance request ended with
`finish_reason: "length"`, an empty `final_answer`, roughly 2,000 characters of
reasoning, and no first-answer time. That combination is only possible if the
model was thinking — the profile on its own would have answered immediately.
So the `test` arm's numbers are genuinely protocol runs, not thinking-off runs.

## 4. Metric definitions

| Metric | Definition | Where it comes from |
|---|---|---|
| `prompt_tps` | `read_tokens / prompt_s`, cached tokens excluded | engine's own timing |
| `decode_tps` | `decode_tokens / decode_s` | engine's own timing |
| `ttft_s` | request sent → first streamed delta | client clock |
| `first_answer_s` | request sent → first non-reasoning token | client clock |
| `total_s` | request sent → stream closed | client clock |

`prompt_tps` excludes cached tokens, so a 4k prompt re-sent three times does not
report a fantasy number from cache hits. The `short` case (~80 tokens) is
dominated by per-request fixed cost; the runner suppresses its prompt rate and
this repo does not publish one.

Per case, per arm: 3 repetitions per run × 5 runs = **15 samples**. Summaries
use the **median**, with min–max and `n` shown so the spread is visible. Medians
are computed by the runner per run and re-verified pooled by
`tools/validate_results.py`, which recomputes every published median from the
per-request records and fails the build if they disagree.

## 5. Two arms

| | `strataai` | `test` |
|---|---|---|
| Run config | `strata-qwen4-35b-a3b-ud-q4_k_xl.json` | `strata-qwen4-aai-iq4xs-no-vision.json` |
| Quantisation | UD-Q4_K_XL (~20 GiB) | UD-IQ4_XS (~17 GiB) |
| Model revision | `85a51187…432c` | `3260a77d…0fad` |
| Server effort / thinking | `high` / on | `off` / off (overridden per request) |
| `--prefill` | 4096 | 6144 |
| `--kv-resident` | 32768 | 20480 |
| Speculation | DFlash2 `--spec 8` | DFlash2 `--spec 8` |
| Context | 131072, kv `int8` | 131072, kv `int8` |
| Track | `custom` | `custom` |

Both are reported with `--track custom`, not `standard-v1`'s own track, because
neither is the reference profile: the protocol pins
`profile: qwen3.8-flash-next-thinking` and no model-card revision
(`protocol.model_card_revision: null` in every run file). Claiming standard
track would assert conformance this hardware/config cannot yet assert.

`--custom-pack` and `--quantization` are recorded per run, as are SHA-256 hashes
of all six model files, so a reader can prove which bytes were measured.

## 6. What the comparison can and cannot claim

The two arms are the two configurations actually used day to day, not a
controlled experiment. **Five things differ at once**: quantisation, on/off
thinking, server effort, `--prefill`, and `--kv-resident`. Therefore:

- Valid: "config A and config B produce these numbers on this card."
- Valid: "under the standard protocol, both stay at or above *N* tok/s."
- **Invalid:** "thinking off is faster than thinking on." That would need a
  single-variable A/B, which this is not.
- **Invalid:** "IQ4_XS is faster than Q4_K_XL." Same reason.
- Part of any decode gap is speculation acceptance, not raw compute: draft
  acceptance depends on the text being generated, and thinking-mode text differs
  from answer-only text. Per-request acceptance is not in the result contract, so
  it cannot be separated out here.

## 7. Test conditions

Recorded per run in `results.json → hardware` and `→ run.command`:

- AMD Radeon RX 7900 XTX 24 GiB (`gfx1100`); GPU driver `32.0.32029.2010`;
  OS `Windows 10.0.26300`.
- Engine: the `strata-q4-lite` shape component, **version 0.1.49.1**
  (`software.engine_version` in every run file). Its own `BUILD.json` declares
  `"source": "prebuilt"`, `"archs": ["gfx1100"]`, ROCm `10.2.0a20260930` — i.e. a
  prebuilt binary, not something compiled on this machine. The component's
  `build_id` is the string `local:strata-rdna3-q4lite` and the install folder is
  named `0.1.49.1-windows-x86_64-hip-local`; both are packaging labels for this
  vendor-packaged component, not evidence of a hand-built engine. The old
  December writeup's "locally built HIP engine" was therefore a misreading of
  that folder name, and this archive does not repeat it.
- Display moved to the CPU's integrated GPU (Raphael `gfx1036`) so the XTX
  carries no scanout and no compositor allocations. Verified with `dxdiag`
  before the batch: XTX `Current Mode: Unknown`, iGPU `2560x1440`.
- One 2560×1440 display attached. No second monitor in this batch — the earlier
  archive's "second monitor kills the expert cache" finding is **not** retested
  here and is not claimed.
- Windows power plan: High performance. OneDrive paused. Radeon Software UI
  closed. No Steam/Discord/browser/OBS processes present at run start.
- Per-run GPU activity is sampled immediately before the engine starts; non-idle
  findings are written to the run log.

## 8. Known limitations

1. Single GPU, single machine, single OS build. Nothing here generalises to
   RDNA4, to Linux, or to a different driver without re-running.
2. n=5 runs per arm. Enough to show spread, not enough for tight confidence
   intervals; treat min–max as the honest error bar.
3. Capped requests dominate the performance phase, so these are steady-state
   throughput numbers, not user-perceived latency.
4. Sanity checks are pass/fail, not scored. A failing instruction-following case
   is reported as `quality.passed / quality.total` and not used as a speed filter.
5. Autumn/winter ambient temperature is unrecorded. Consumer cards throttle on
   hotspot temperature; a hot room is a slower card.
6. Two arms only. There is no baseline for "the same model with a naive setup",
   so these numbers do not prove Strata beats anything.
7. One IQ4_XS run failed with a non-finite output on long prompts and is
   documented in `bench-results/_failures/` instead of being averaged in. It
   reduces that arm's `prompt-4k` / `prompt-16k` sample to four runs.
8. Thinking length varies between runs. In four of five Q4_K_XL runs every
   performance request was still reasoning when the 512-token cap arrived; in
   one run an answer started at 2.86 s. Same config, same workload. Any
   first-answer or total-time figure therefore has a bimodal distribution and is
   reported as a median with the cap count beside it.

## 9. Reproducing

```
strata bench run \
  --profile <path to run config>.json \
  --suite standard-v1 \
  --track custom \
  --track-notes "<engine, quant, settings>" \
  --quantization <quant> \
  --model-revision <hf revision> \
  --custom-pack "<pack description>" \
  --background "<display, power plan, running processes>" \
  --load-timeout 420 \
  --optional-concurrency
```

`tools/run-bench.ps1` is what this archive used: it sets the environment the
profiles expect, detects the XTX's HIP ordinal, kills any leftover serve stack,
samples GPU activity, and repeats the run. It is committed for transparency, not
because it changes the measurement.

Then verify:

```
python tools/validate_results.py --write-summary
```

which exits non-zero if any published median disagrees with the records behind
it. CI runs the same check on every push.
