#!/usr/bin/env bash
#
# verify-monitoring-state.sh — confirm the core monitoring stack is healthy.
# Read-only.

set -uo pipefail

PASS=0
FAIL=0
pass() { printf '\033[1;32m[PASS]\033[0m %s\n' "$*"; PASS=$((PASS+1)); }
fail() { printf '\033[1;31m[FAIL]\033[0m %s\n' "$*"; FAIL=$((FAIL+1)); }

check() {
  local desc="$1" cmd="$2"
  if eval "$cmd" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

check "Prometheus running"          "systemctl is-active --quiet prometheus"
check "Prometheus healthy endpoint" "curl -fsS -m 3 http://localhost:9090/-/healthy"
check "node-exporter running"       "systemctl is-active --quiet prometheus-node-exporter"
check "snmp-exporter running"       "systemctl is-active --quiet prometheus-snmp-exporter"
check "Loki running"                "systemctl is-active --quiet loki"
check "Loki ready endpoint"         "curl -fsS -m 3 http://localhost:3100/ready | grep -q ready"
check "Alloy running"               "systemctl is-active --quiet alloy"
check "Grafana running"             "systemctl is-active --quiet grafana-server"
check "Grafana login page"          "curl -fsS -m 3 http://localhost:3000/login | grep -qi grafana"

# Optional: Wazuh manager
if systemctl list-unit-files | grep -q wazuh-manager; then
  check "Wazuh manager running"     "systemctl is-active --quiet wazuh-manager"
  check "Wazuh manager ports"       "ss -tlnp | grep -q ':1514'"
fi

echo "------------------------"
echo "PASS: $PASS  FAIL: $FAIL"
if [ "$FAIL" -eq 0 ]; then exit 0; else exit 1; fi
