#!/usr/bin/env bash
# Called by systemd (OnFailure=) when a job fails. In production this would page the on-call.
msg="$(date '+%F %T') ALERT: $1 failed. Check: journalctl -u $1"
echo "$msg"
echo "$msg" >> /var/lib/claims-batch/alerts.log
