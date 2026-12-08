#!/usr/bin/env bash
# INC-04: last night the server was rebooted for patching while claims-process was starting.
cd "$(dirname "$0")/.."; D=$(date +%Y%m%d); B=/var/lib/claims-batch
bash incidents/reset.sh >/dev/null
dead=$(bash -c 'echo $$')                       # a pid that no longer exists
echo "pid=$dead started=$(date -d yesterday '+%F') 02:00:07" | sudo -u batch tee $B/state/claims-process.lock >/dev/null
bash scripts/make_file.sh /tmp/claims_$D.csv normal
sudo install -o batch -g batch -m 644 /tmp/claims_$D.csv $B/inbound/ && rm -f /tmp/claims_$D.csv
sudo systemctl start claims-receive
sleep 3
echo ">>> $(date +%T) Ticket (P2, batch monitoring): 'ALERT claims-process failed: another instance is running.'"
echo ">>> 'But nobody is running it. Same thing would happen tomorrow night.'  Follow RUNBOOK.md INC-04."
