#!/usr/bin/env bash
# First-boot setup for the attacker VM. Run once by cloud-init as root.
set -euo pipefail

ALT_IP="${1:?usage: attacker-init.sh <secondary-ip> <target-ip>}"
TARGET_IP="${2:?usage: attacker-init.sh <secondary-ip> <target-ip>}"

FFUF_VERSION="2.3.0"
FFUF_SHA256="b2a3c725fcb9da175159682f54d6e9149f2905b00d84d155e7efc5d599975ceb"
JWT_TOOL_TAG="v2.3.0"
JWT_TOOL_COMMIT="3bc7407cf2222d6a821dcc19c776e5a1b1cb9a9b" # commit the tag must point at

STATUS=/var/log/lab-status
exec > >(tee -a /var/log/lab-init.log) 2>&1
echo "INSTALLING" >"$STATUS"
trap 'echo "FAILED: see /var/log/lab-init.log" >"$STATUS"' ERR

export DEBIAN_FRONTEND=noninteractive

# Let members of the wireshark group capture without root.
echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections

apt-get -o DPkg::Lock::Timeout=300 update
apt-get -o DPkg::Lock::Timeout=300 install -y nmap sqlmap tshark tcpdump curl jq python3 python3-venv git ca-certificates
usermod -aG wireshark ubuntu

# ffuf: pinned release, checksum verified.
workdir="$(mktemp -d)"
tarball="ffuf_${FFUF_VERSION}_linux_amd64.tar.gz"
curl -fsSL -o "$workdir/$tarball" \
  "https://github.com/ffuf/ffuf/releases/download/v${FFUF_VERSION}/${tarball}"
echo "${FFUF_SHA256}  ${workdir}/${tarball}" | sha256sum -c -
tar -xzf "$workdir/$tarball" -C "$workdir" ffuf
install -m 0755 "$workdir/ffuf" /usr/local/bin/ffuf
rm -rf "$workdir"

# jwt_tool: pinned tag, checked against the commit it must point at, pinned
# dependencies, own virtualenv.
git init -q /opt/jwt_tool
git -C /opt/jwt_tool fetch -q --depth 1 https://github.com/ticarpi/jwt_tool.git "refs/tags/${JWT_TOOL_TAG}"
actual_commit="$(git -C /opt/jwt_tool rev-parse "FETCH_HEAD^{commit}")"
if [ "$actual_commit" != "$JWT_TOOL_COMMIT" ]; then
  echo "jwt_tool ${JWT_TOOL_TAG} resolved to ${actual_commit}, expected ${JWT_TOOL_COMMIT}" >&2
  exit 1
fi
git -C /opt/jwt_tool checkout -q FETCH_HEAD
python3 -m venv /opt/jwt_tool/venv
/opt/jwt_tool/venv/bin/pip install --no-cache-dir \
  termcolor==3.3.0 cprint==1.2.2 pycryptodomex==3.24.2 requests==2.34.2 ratelimit==2.2.1

cat >/usr/local/bin/jwt_tool <<'EOF'
#!/bin/sh
exec /opt/jwt_tool/venv/bin/python /opt/jwt_tool/jwt_tool.py "$@"
EOF
chmod 0755 /usr/local/bin/jwt_tool

# The first run only writes a config file and exits non-zero. Then turn off the
# default 127.0.0.1:8080 proxy, which does not exist on this VM.
sudo -u ubuntu -H /usr/local/bin/jwt_tool >/dev/null 2>&1 || true
sed -i 's/^proxy = .*/proxy = False/' /home/ubuntu/.jwt_tool/jwtconf.ini

# Second private address, kept across reboots.
cat >/usr/local/sbin/lab-secondary-ip <<EOF
#!/bin/sh
set -eu
dev="\$(ip -4 route show default | awk '{print \$5; exit}')"
ip addr replace ${ALT_IP}/24 dev "\$dev"
EOF
chmod 0755 /usr/local/sbin/lab-secondary-ip

cat >/etc/systemd/system/lab-secondary-ip.service <<'EOF'
[Unit]
Description=Lab secondary private address
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/lab-secondary-ip

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now lab-secondary-ip.service

install -d -o ubuntu -g ubuntu /home/ubuntu/lab
install -m 0644 -o ubuntu -g ubuntu /opt/lab/wordlist.txt /home/ubuntu/lab/wordlist.txt
echo "export TARGET=${TARGET_IP}" >/etc/profile.d/lab.sh

echo "READY" >"$STATUS"
