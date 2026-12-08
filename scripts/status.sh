#!/usr/bin/env bash
# The batch at a glance: next run, last result of each job, files, ledger and report for today.
D=${BATCH_DATE:-$(date +%Y%m%d)}; B=/var/lib/claims-batch
echo "== timer";  systemctl list-timers claims-receive.timer --no-pager | head -2
echo "== jobs (last run)"
for j in claims-receive claims-process claims-report; do
  r=$(systemctl show -p Result --value $j); [ "$r" = success ] && r=ok || r="FAILED (exit $(systemctl show -p ExecMainStatus --value $j))"
  printf "  %-15s %-18s last run: %s\n" "$j" "$r" "$(systemctl show -p ExecMainExitTimestamp --value $j | cut -c5-23)"
done
echo "== files"; for d in inbound processing archive output state; do printf "  %-11s %s\n" "$d/" "$(sudo ls $B/$d 2>/dev/null | tr '\n' ' ')"; done
n=$(sudo grep -c "^$D," $B/ledger.csv 2>/dev/null); echo "== ledger rows for $D: ${n:-0}"
[ -f $B/output/report_$D.csv ] && echo "== report: $(tail -1 $B/output/report_$D.csv)"
[ -f $B/alerts.log ] && { echo "== alerts"; tail -3 $B/alerts.log | sed 's/^/  /'; }
true
