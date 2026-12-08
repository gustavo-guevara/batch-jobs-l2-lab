#!/usr/bin/env bash
# Install the claims batch chain (3 jobs + alert) as systemd units. Safe to run again.
#   bash scripts/setup.sh
set -euo pipefail
cd "$(dirname "$0")/.."
echo "==> Service user 'batch'"
id batch >/dev/null 2>&1 || sudo useradd --system --no-create-home --shell /usr/sbin/nologin batch
echo "==> Scripts, config and data folders"
sudo install -d /opt/claims-batch/bin /etc/claims-batch
sudo install -m 755 bin/*.sh /opt/claims-batch/bin/
sudo chmod 644 /opt/claims-batch/bin/common.sh
sudo install -m 644 config/batch.conf /etc/claims-batch/
sudo install -d -o batch -g batch /var/lib/claims-batch /var/lib/claims-batch/{inbound,processing,archive,output,state}
echo "==> systemd units"
sudo install -m 644 systemd/* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now claims-receive.timer
bash scripts/status.sh
