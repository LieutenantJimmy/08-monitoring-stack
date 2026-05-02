#!/usr/bin/env bash
#
# enroll-wazuh-agent.sh — install + enroll the Wazuh agent on a Linux host,
# pointing at the manager. Idempotent.
#
# Configurable:
#   MANAGER_IP   — Wazuh manager IP (REQUIRED)
#   WAZUH_VERSION — Wazuh version channel (default: 4.10)

set -euo pipefail

MANAGER_IP="${MANAGER_IP:-}"
WAZUH_VERSION="${WAZUH_VERSION:-4.10}"

[ -n "$MANAGER_IP" ] || { echo "Set MANAGER_IP=<ip> first"; exit 1; }
[ "$(id -u)" -eq 0 ] || { echo "Must run as root"; exit 1; }

info() { printf '\033[1;36m[INFO]\033[0m  %s\n' "$*"; }
ok()   { printf '\033[1;32m[OK]\033[0m    %s\n' "$*"; }

if systemctl is-active --quiet wazuh-agent; then
  ok "Wazuh agent already running. No action."
  exit 0
fi

info "Adding Wazuh apt repo (version: $WAZUH_VERSION)"
mkdir -p /usr/share/keyrings
curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH \
  | gpg --dearmor -o /usr/share/keyrings/wazuh.gpg
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/${WAZUH_VERSION}/apt/ stable main" \
  > /etc/apt/sources.list.d/wazuh.list

info "Installing wazuh-agent"
apt-get update -qq
apt-get install -qq -y wazuh-agent

info "Pointing agent at manager $MANAGER_IP"
sed -i "s|<address>MANAGER_IP</address>|<address>${MANAGER_IP}</address>|" /var/ossec/etc/ossec.conf

info "Enrolling with manager"
/var/ossec/bin/agent-auth -m "$MANAGER_IP"

info "Starting service"
systemctl daemon-reload
systemctl enable --now wazuh-agent

ok "Wazuh agent enrolled + running. Verify on manager: /var/ossec/bin/manage_agents -l"
