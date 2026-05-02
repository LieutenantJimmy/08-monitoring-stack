# 10 — Validation + ongoing health

> **Outcome** Per-pass health check + monthly deep-check schedule established
> **Time** ~5 min reading · ongoing
> **Prerequisites** Whole stack operational

## Quick check

```bash
sudo ./scripts/verify-monitoring-state.sh
```

Reports PASS/FAIL on:
- All four services running (Prometheus, Loki, Grafana, Alloy, Wazuh manager)
- All listeners present on expected ports
- Datasources reachable from Grafana
- Wazuh agent count matches expected fleet

## Manual checks

```bash
# Service states
systemctl is-active prometheus loki grafana-server alloy wazuh-manager

# Prometheus targets
curl -s http://localhost:9090/api/v1/targets | jq '.data.activeTargets | group_by(.scrapePool) | map({pool: .[0].scrapePool, total: length, up: map(select(.health=="up")) | length})'

# Loki labels (quick "is anything coming in")
curl -s http://localhost:3100/loki/api/v1/labels | jq

# Wazuh agent inventory
/var/ossec/bin/manage_agents -l
```

## Monthly tasks

- [ ] Patch + restart: `apt update && apt upgrade && systemctl restart prometheus loki grafana-server alloy`
- [ ] Disk usage on /var (Prometheus TSDB grows 5-15 MB/day per scraped host; verify within budget)
- [ ] Renew any Grafana API tokens that expired
- [ ] Verify Wazuh-agent fleet count = expected — drift means agent died on some host
- [ ] Test alerting (if you've configured Alertmanager) by triggering a fake-alert rule

## Where to next

← [09](09-agent-rollout.md) → (last doc) ↑ [Index](README.md)
