# Failures kept as evidence

These are runs that did **not** produce a usable measurement. They live here
because a benchmark archive that only contains successes is not a record of what
happened.

## `vram-load-e96df3b8` — UD-Q4_K_XL could not load with the display on the XTX

- **Run:** the first attempt, taken *before* the monitor cable was moved to the
  motherboard's HDMI/DP output.
- **What happened:** the engine loaded the model, reported
  `543 MiB of VRAM free with everything loaded`, warned that this was below the
  1024 MiB floor, and then died with `verify: layer 15 never rang (unspecified
  launch failure)` on the very first request.
- **Every request failed** (`quality: 0/12`), so there is no number in this run.
- **What it proves:** `strataai`'s declared config (`--vram-reserve-mib 1024`,
  `--kv-resident 32768`, 131072 context, expert cache auto) has essentially **no
  VRAM margin** while the desktop is being composited on the same card. Moving
  the display to the integrated GPU was sufficient to make the identical config
  load and run, after which the same warning still appeared at 403–509 MiB free.
- **Not a harness fault:** the runner reported the engine's own error and exited
  non-zero rather than publishing partial numbers.

The daily `strataai` shell function survives this class of failure because it has
a recovery ladder that retries with less page-locked host RAM. That ladder
addresses RAM, not VRAM, so it is not a general fix — the display move was.

## `nan-iq4xs-b4ae3449` — non-finite output on UD-IQ4_XS

- **Run id:** `20261216T…-b4ae3449`, the first run of the IQ4_XS arm.
- **Status:** `complete` by the runner's own bookkeeping, but **7 of 21**
  required requests finished; 14 failed.
- **Error, as reported by the engine:**

  ```
  the model's output became non-finite (NaN) twice in a row (#879);
  the engine has dropped its cached state - send the request again
  ```

- **What failed:** every `prompt-4k` and `prompt-16k` performance request, all
  four retrieval checks, and all four tool-call checks.
- **What passed:** the warmup, all three `short` performance requests, and the
  four instruction-following checks — i.e. everything on a short prompt.
- **Pattern:** the failure appears only once the prompt is long (≥4k tokens),
  which is where the KV/KV-resident machinery is exercised.
- **Recovery:** the engine dropped its cached state as designed; the four
  subsequent runs of the *same* config completed 21/21 with no errors.

### Why it is not in the pooled table

The runner does not retry a non-finite response — deliberately, because a retry
would hide exactly this kind of event. The 14 missing requests mean there is no
4k or 16k number for this run, so it cannot contribute to those summaries. The
`short` numbers it did produce are excluded too, so that every run in the pooled
table covers the same cases.

### What it means

This is a numerical-stability data point, not a flake to be averaged away:

- UD-IQ4_XS produced a NaN at `temperature 1.0` on a long prompt in 1 of 5 runs
  of this configuration; UD-Q4_K_XL produced none in 5 of 5. With n=5 per arm
  that is a hint, not a rate — do not quote it as "20% failure".
- The sanity checks do **not** separate the arms: `R4` failed in three of the four
  good IQ4_XS runs and in three of the five Q4_K_XL runs, and `I2` failed in
  almost every run of both. Those are suite quirks at temperature 1.0 (fenced
  JSON instead of bare JSON), not quantisation damage.
- It is **not** evidence of an engine bug in general: the engine detected the
  condition, refused to emit garbage, and recovered by discarding cached state.

If you are choosing a quantisation for a workload with long prompts and
temperature 1.0, this is the most useful file in the repository.
