# Legacy series — 12 December 2026 (archived)

This is the first benchmark series published to this repository: 20 runs on the
same RX 7900 XTX, taken with an ad-hoc local harness before the standard suite
was adopted. It is kept because deleting data you no longer like is not
publishing; it is quarantined because its numbers are **not** comparable with
anything in `bench-results/`.

## What is in here

| Folder | Condition |
|---|---|
| `01-batch-A-iq4xs-thinking-off` | UD-IQ4_XS, thinking off |
| `02-batch-B-q4kxl-thinking-on` | UD-Q4_K_XL, thinking on |
| `03-batch-C-q4kxl-monitor-test` | UD-Q4_K_XL, second display attached |
| `04-batch-D-iq4xs-monitor-off` | UD-IQ4_XS, second display detached |
| `05-engine-logs` | engine logs for the above |
| `06-console-output` | client-side console captures |
| `REPORT.md` | the writeup as published on 12 December |

## Why it is archived rather than current

1. **Different instrument.** These runs came from a local script, not
   `strata bench run --suite standard-v1`. Prompt content, output caps, sampling
   settings, and the metric definitions all differ from the current protocol, so
   a number from here cannot be placed next to a number from `bench-results/`.
   Modern runs state their protocol, corpus hash, and per-file model hashes; these
   do not.
2. **No repetition contract.** The December series did not fix n per case, so the
   archived medians have no comparable error bars.
3. **Two claims in `REPORT.md` are retracted:**
   - *"locally built HIP engine 0.1.49.1"* — the engine is the `strata-q4-lite`
     component, version 0.1.49.1, whose own `BUILD.json` declares
     `"source": "prebuilt"`. The `-local` suffix on the install folder is a
     packaging label, not evidence of a local build.
   - *"a second monitor kills the expert cache"* — observed once, on one driver
     version, and not retested since. It is a hypothesis, not a finding.
4. **The headline rates were above the community band.** Roughly 248 tok/s decode
   and ~6.3k tok/s prefill on this card, against 116–163 tok/s decode and
   2.4k–3.4k prefill in the upstream issue reports. That gap is exactly why the
   current series exists: to re-measure under a protocol a third party can re-run.

## Reproducing these numbers

You cannot, from the data in this folder alone. That is the point of the archive:
it is a record of what was claimed, not a reproduction package. Use
`bench-results/` and `METHODOLOGY.md` for anything you intend to cite.

## Publication note

Local user paths in these logs were replaced with `C:\Users\<user>` before
publication. That is the only edit ever made to an archived file; no measurement,
prompt, output, or timing was altered.
