#!/usr/bin/env bash
# Stop containers opening new outbound connections. Safe to run repeatedly.
# Replies to inbound connections (the published ports) are not affected.
#
# Not covered: DNS lookups made through Docker's embedded resolver, which the
# Docker daemon performs on the host's behalf.
set -euo pipefail

# Insert a rule at the top of a chain unless an identical one already exists.
ensure_rule() {
  local chain="$1"
  shift
  iptables -w -C "$chain" "$@" 2>/dev/null || iptables -w -I "$chain" 1 "$@"
}

# Docker keeps an existing DOCKER-USER chain, so it can be created before
# Docker starts.
iptables -w -N DOCKER-USER 2>/dev/null || true

for bridge in br-lab docker0; do
  # Container to anything beyond its own bridge (internet, VPC, metadata).
  ensure_rule DOCKER-USER -i "$bridge" ! -o "$bridge" -m conntrack --ctstate NEW -j DROP
  # Container to the host itself, which DOCKER-USER does not see.
  ensure_rule INPUT -i "$bridge" -m conntrack --ctstate NEW -j DROP
done
