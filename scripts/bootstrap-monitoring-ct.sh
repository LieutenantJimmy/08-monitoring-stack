#!/usr/bin/env bash
#
# bootstrap-monitoring-ct.sh — install the core monitoring stack on a fresh
# Ubuntu 24.04 LXC. Idempotent. Run as root.
#
# What it installs:
#   - Prometheus + node-exporter + snmp-exporter (pinned 0.25.0)
#   - Loki + Alloy (from Grafana apt repo)
#   - Grafana (same repo)
#
# What it does NOT install:
#   - Wazuh (separate; see doc 08)
#   - UniFi Poller (separate; see doc 07)
#   - redfish_exporter (separate; see doc 06)

set -euo pipefail

info() { printf '\033[1;36m[INFO]\033[0m  %s\n' "$*"; }
ok()   { printf '\033[1;32m[OK]\033[0m    %s\n' "$*"; }

[ "$(id -u)" -eq 0 ] || { echo "Must run as root"; exit 1; }

info "apt update + base tools"
apt-get update -qq
apt-get install -qq -y curl gnupg lsb-release apt-transport-https ca-certificates jq

info "Grafana apt repo"
mkdir -p /etc/apt/keyrings
if [ ! -f /etc/apt/keyrings/grafana.gpg ]; then
  curl -fsSL https://apt.grafana.com/gpg.key | gpg --dearmor -o /etc/apt/keyrings/grafana.gpg
fi
echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" > /etc/apt/sources.list.d/grafana.list

info "apt update with Grafana repo"
apt-get update -qq

info "Installing core stack"
apt-get install -qq -y \
  prometheus prometheus-node-exporter prometheus-snmp-exporter \
  loki alloy grafana

info "Pinning snmp-exporter at 0.25.0 (schema break in 0.26+)"
apt-mark hold prometheus-snmp-exporter

info "Enabling services"
for s in prometheus prometheus-node-exporter prometheus-snmp-exporter loki alloy grafana-server; do
  systemctl enable --now "$s"
done

ok "Bootstrap complete."
echo ""
echo "Next steps:"
echo "  1. Edit /etc/prometheus/prometheus.yml — add scrape jobs (see doc 03)"
echo "  2. Edit /etc/alloy/config.alloy — add log sources (see doc 04)"
echo "  3. Visit http://<this-host>:3000 — change Grafana admin password"
echo "  4. Provision datasources via /etc/grafana/provisioning/ (see doc 05)"
