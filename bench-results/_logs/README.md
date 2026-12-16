# Harness logs

Raw console captures from the batch run, kept so that the published numbers can be
traced back through the harness that produced them.

- `<arm>-<timestamp>.log` — the harness's own log for a window of runs: HIP ordinal
  detection, the pre-run GPU activity sample, exit code and wall time per run.
- `<arm>-run<N>-console.txt` — everything `strata bench run` printed for that run,
  including the per-request progress lines and the final summary table.

Local user paths have been replaced with `C:\Users\<user>` before publication.
No token, key, email address, or hostname used for authentication appears in these
files.

**Nothing in here is a measurement.** The authoritative record for a run is that
run's own `results.json`; the console text is only for tracing how it was invoked.
Where the two disagree, `results.json` wins and `tools/validate_results.py`
fails the build.

Two runs in this batch are deliberately absent from `bench-results/` and present
in `bench-results/_failures/`; their console captures remain here for continuity.
