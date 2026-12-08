# batch-jobs-l2-lab

Hands-on lab for **L2 support of nightly batch jobs** — the work of watching a job chain
(Control-M / Autosys style) and deciding what to do when a job fails at 3 a.m.

A chain of three bash jobs runs on **systemd timers** as a service user: receive the provider's
claims file → validate and write the ledger → produce finance's report. `OnSuccess=` chains the
jobs, `OnFailure=` raises an alert.

| Incident | Symptom | Skills |
|---|---|---|
| INC-01 | `claims-receive` failed, nothing downstream ran | `journalctl`, exit codes, late input files, rerun from the failed step |
| INC-02 | `claims-process` failed at line 602 after writing 600 claims | Non-idempotent jobs, duplicates on blind reruns, quarantine + resume (`--start-line`) |
| INC-03 | All jobs OK, but the report says 0 claims | Silent success, validating counts, failing on empty input (`MIN_RECORDS`) |
| INC-04 | "Another instance is running", nothing is running | Stale PID lock files, `ps -p` / `pgrep`, `flock` |

## Start (Ubuntu with systemd)

```bash
bash scripts/setup.sh            # user 'batch', scripts in /opt/claims-batch, data in /var/lib/claims-batch, timer at 02:00
bash incidents/01_missing_file.sh
bash scripts/status.sh           # last result of each job, files, ledger, alerts
bash scripts/check.sh            # is today's batch correct?
bash incidents/reset.sh          # start today's batch from zero
```
Solutions: `RUNBOOK.md`. Tested on a Multipass Ubuntu 24.04 VM on an Apple Silicon Mac.

## Layout

```
bin/          the jobs: claims-receive.sh, claims-process.sh, claims-report.sh, alert.sh, common.sh
systemd/      3 oneshot services + timer + alert template (OnSuccess / OnFailure chain)
config/       batch.conf (MIN_RECORDS)
scripts/      setup, status, check, make_file (generates provider files)
incidents/    01..04 + reset
```
