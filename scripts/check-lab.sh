#!/usr/bin/env bash
# One-shot health check. Run on the attacker VM: /opt/lab/check-lab.sh
set -uo pipefail

target="${TARGET:-10.20.1.20}"
failures=0

report() {
  if [ "$2" -eq 0 ]; then
    echo "ok    $1"
  else
    echo "FAIL  $1"
    failures=$((failures + 1))
  fi
}

grep -qx READY /var/log/lab-status 2>/dev/null
report "attacker setup finished" $?

for tool in nmap ffuf sqlmap jwt_tool tshark tcpdump curl jq python3; do
  command -v "$tool" >/dev/null 2>&1
  report "$tool installed" $?
done

curl -fsS --max-time 10 -o /dev/null "http://${target}:3000/"
report "Juice Shop on ${target}:3000" $?

curl -fsS --max-time 10 -o /dev/null "http://${target}:5000/users/v1"
report "VAmPI on ${target}:5000 (database initialised)" $?

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed. A new target needs about 10 minutes to finish setup."
  exit 1
fi
