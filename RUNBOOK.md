# RUNBOOK — claims nightly batch

The chain (every night at 02:00, `claims-receive.timer`):

```
claims-receive  --OnSuccess-->  claims-process  --OnSuccess-->  claims-report
      \__________________ OnFailure --> claims-alert@<job> (alerts.log) ________/
```
1. **receive**: moves `inbound/claims_YYYYMMDD.csv` (from the provider) to `processing/`.
2. **process**: validates each claim and appends it to `ledger.csv`; then moves the file to `archive/`.
3. **report**: count and total of today's claims → `output/report_YYYYMMDD.csv` (finance reads it at 07:00).

Everyday commands:
```bash
bash scripts/status.sh                                  # timer, last result of each job, files, ledger, alerts
systemctl list-timers claims-receive.timer              # when it runs next / ran last
journalctl -u claims-receive -u claims-process -u claims-report --since today --no-pager
systemctl status claims-process --no-pager              # last run, exit code
bash scripts/check.sh                                   # is today's batch correct?
```
**Golden rule of reruns: restart at the step that failed, and know what the failed run already did.**

---

## INC-01 · Input file not found

**Evidence.**
```bash
journalctl -u claims-receive --since today --no-pager   # ERROR input file not found: .../inbound/claims_20261207.csv
ls -l /var/lib/claims-batch/inbound/                    # empty
systemctl status claims-receive --no-pager              # status=2/FAILURE
```
Exit code 2 = "input missing" (the script defines it). Process and report didn't run because the chain only
continues on success (`OnSuccess=`). Nothing was half-done: the ledger has 0 rows for today.

**Decide.** It's not our failure to fix: the provider didn't deliver. Check with them (or their SFTP), note the time,
and keep finance informed of the 07:00 deadline. Watch for the file:
```bash
watch -n 10 ls -l /var/lib/claims-batch/inbound/      # Ctrl+C when it appears (~2 min in the lab)
```
**Rerun from the failed step only.** The rest of the chain follows by itself:
```bash
sudo systemctl start claims-receive
journalctl -u claims-process -u claims-report -f      # watch it finish, Ctrl+C
bash scripts/check.sh
```
Don't run process and report by hand: you would skip the receive checks and break the order.

---

## INC-02 · Job failed in the middle (rerun without duplicating)

**Don't rerun yet.** First: what did the failed run already write?
```bash
journalctl -u claims-process --since today --no-pager
#  ERROR invalid amount 'N/A' at line 602 (claim C7000601). 600 claims written in this run before the error
D=$(date +%Y%m%d)
sudo grep -c "^$D," /var/lib/claims-batch/ledger.csv          # 600
sudo sed -n '600,603p' /var/lib/claims-batch/processing/claims_$D.csv
```
The job is **not idempotent**: it appends to the ledger from the top every time. A plain
`systemctl start claims-process` writes the first 600 again (1,200 rows, 600 duplicated claims = 600 double payments)
and fails again on the same line. Try it once if you want to see it, then clean with the recovery below.

**Fix.**
1. Back up the file, quarantine the bad record (it goes back to the provider), remove it from the file:
   ```bash
   B=/var/lib/claims-batch; F=$B/processing/claims_$D.csv
   sudo -u batch cp $F $B/claims_$D.csv.orig
   sudo -u batch sh -c "sed -n '602p' $F >> $B/rejects_$D.csv && sed -i '602d' $F"
   ```
2. Resume where it stopped. The old line 603 is now line 602:
   ```bash
   sudo -u batch /opt/claims-batch/bin/claims-process.sh --start-line 602     # done: 399 claims written
   ```
3. A manual run outside the scheduler doesn't trigger `OnSuccess=`: start the next step yourself:
   ```bash
   sudo systemctl start claims-report
   bash scripts/check.sh 999          # 999 = 1000 minus the rejected claim
   ```
Reply: 999 claims processed, 1 rejected (claim C7000601, amount `N/A`), sent back to the provider.

**If someone already reran it (duplicates):** remove today's rows and process the whole (fixed) file again:
```bash
sudo -u batch sed -i "/^$D,/d" /var/lib/claims-batch/ledger.csv
sudo -u batch /opt/claims-batch/bin/claims-process.sh && sudo systemctl start claims-report
```
**Permanent (dev team):** make the job idempotent — skip claim ids already in the ledger for that date (or a unique
key in a database), and/or write a checkpoint after each record so a rerun resumes automatically. Bad records should
go to a reject file, not stop the whole batch.

---

## INC-03 · Every job OK, report says 0 claims (silent success)

**Evidence.** Nothing failed, so nothing alerted:
```bash
bash scripts/status.sh                                          # all ok, report: 20261207,0,0.00
journalctl -u claims-receive -u claims-process --since today --no-pager
#  received claims_20261207.csv: 1 lines, 26 bytes             <- only the header
#  done: 0 claims written to the ledger
wc -l /var/lib/claims-batch/archive/claims_$(date +%Y%m%d).csv  # 1
```
The provider sent an empty file. Exit code 0 means "the script didn't crash", not "the business result is right".

**Fix.** Ask the provider to resend (`bash incidents/03_provider_resend.sh`), then rerun the chain from the start:
```bash
ls -l /var/lib/claims-batch/inbound/
sudo systemctl start claims-receive
sleep 10; bash scripts/check.sh
```
The ledger had 0 rows for today, so there's nothing to clean; the report is regenerated.

**Prevention (config, today):** make an empty run fail, so it alerts:
```bash
grep MIN_RECORDS /etc/claims-batch/batch.conf                 # MIN_RECORDS=0  -> no check
sudo sed -i 's/^MIN_RECORDS=.*/MIN_RECORDS=1/' /etc/claims-batch/batch.conf
```
Better still (dev): compare against the provider's control total (expected record count in a trailer or a
`.ctl` file), and alert on a count far from the usual daily volume.

---

## INC-04 · "Another instance is running" — but nothing is running (stale lock)

**Evidence.**
```bash
journalctl -u claims-process --since today --no-pager
#  ERROR another instance is running (lock .../state/claims-process.lock: pid=13851 started=2026-12-06 02:00:07)
cat /var/lib/claims-batch/state/claims-process.lock
ps -p 13851                         # nothing: that process doesn't exist
pgrep -af claims-process.sh         # nothing: no copy of the job is running
```
The lock is a plain file with a pid. The script deletes it on exit (`trap ... EXIT`), but a reboot or `kill -9`
never runs the trap. The file survives and blocks every night after.

**Fix (only after proving nothing is running):**
```bash
sudo rm /var/lib/claims-batch/state/claims-process.lock
sudo systemctl start claims-process        # the file is still in processing/; report follows via OnSuccess
sleep 10; bash scripts/check.sh
```
Before removing a lock in production, also check that the failed run left no partial data
(here: 0 ledger rows for today), or you are back in INC-02.

**Permanent (dev team):** use `flock` — a kernel lock that is released automatically when the process dies:
```bash
exec 9>/var/lib/claims-batch/state/claims-process.lock
flock -n 9 || { echo "already running"; exit 1; }
```
(systemd itself never starts a second copy of the same service while one is running, so the timer can't overlap;
the lock matters for manual runs.)

---

## Cheat sheet

| Situation | First look | Rule |
|---|---|---|
| Job failed | `journalctl -u <job>`, exit code | Restart at the failed step; the chain continues by itself |
| Failed midway | Ledger rows already written, failing line | Never blind-rerun a non-idempotent job: resume or clean first |
| All green, wrong result | Record counts, file sizes | Exit 0 ≠ correct. Validate counts and alert on zero |
| "Already running" | Lock content, `ps -p`, `pgrep` | Remove a lock only after proving the pid is dead; use `flock` |

Reset today's batch: `bash incidents/reset.sh`.
