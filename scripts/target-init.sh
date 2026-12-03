#!/usr/bin/env bash
# First-boot setup for the target VM. Run once by cloud-init as root.
set -euo pipefail

STATUS=/var/log/lab-status
exec > >(tee -a /var/log/lab-init.log) 2>&1
echo "INSTALLING" >"$STATUS"
trap 'echo "FAILED: see /var/log/lab-init.log" >"$STATUS"' ERR

export DEBIAN_FRONTEND=noninteractive

# Firewall first, so it is in place before Docker or any container exists.
apt-get -o DPkg::Lock::Timeout=300 update
apt-get -o DPkg::Lock::Timeout=300 install -y iptables curl jq ca-certificates

mkdir -p /etc/systemd/system/docker.service.d
cat >/etc/systemd/system/docker.service.d/lab-firewall.conf <<'EOF'
[Unit]
# Fail closed: Docker does not start if the lab firewall rules fail.
Requires=lab-firewall.service
After=lab-firewall.service
EOF
systemctl daemon-reload
systemctl enable --now lab-firewall.service

apt-get -o DPkg::Lock::Timeout=300 install -y docker.io docker-compose-v2
systemctl enable --now docker.service

# Image downloads are done by the Docker daemon on the host, so the container
# egress block does not affect them.
docker compose -f /opt/lab/docker-compose.yml pull

systemctl enable --now lab-stack.service

echo "READY" >"$STATUS"
