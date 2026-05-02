# 09 — Agent fleet rollout

> **Outcome** node-exporter + Wazuh agent + Alloy on every host that should be monitored, all reporting in
> **Time** ~5-10 min per host · ongoing
> **Prerequisites** [08 — Wazuh](08-wazuh-install.md) complete

## Per-host rollout (Linux LXC / VM)

### node-exporter

```bash
# On the target host
apt install -y prometheus-node-exporter   # Debian/Ubuntu
# OR
apk add prometheus-node-exporter          # Alpine
```

Then on the monitoring CT, add the new target to `/etc/prometheus/prometheus.yml`:

```yaml
  - job_name: node
    static_configs:
      - targets:
          - 'localhost:9100'
          - '192.0.2.10:9100'   # pbs-01
          - '192.0.2.110:9100'  # gitea-01
          - ...
```

```bash
systemctl reload prometheus
```

### Wazuh agent

```bash
# On the target host
WAZUH_VERSION="4.10"
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --dearmor -o /usr/share/keyrings/wazuh.gpg
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/${WAZUH_VERSION}/apt/ stable main" > /etc/apt/sources.list.d/wazuh.list
apt update && apt install -y wazuh-agent

# Configure manager IP
sed -i 's|<address>MANAGER_IP</address>|<address>192.0.2.201</address>|' /var/ossec/etc/ossec.conf

# Enroll
/var/ossec/bin/agent-auth -m 192.0.2.201
systemctl daemon-reload
systemctl enable --now wazuh-agent
```

The included `../scripts/enroll-wazuh-agent.sh` automates this per host.

### Alloy (for log shipping to Loki)

```bash
# On the target host — install Alloy from Grafana repo (same as on grafana-01)
mkdir -p /etc/apt/keyrings
curl -fsSL https://apt.grafana.com/gpg.key | gpg --dearmor -o /etc/apt/keyrings/grafana.gpg
echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" > /etc/apt/sources.list.d/grafana.list
apt update && apt install -y alloy

# Configure to ship local journald to Loki
cat > /etc/alloy/config.alloy << 'CONF'
loki.source.journal "local" {
  forward_to = [loki.write.remote.receiver]
  labels = {host = "<this-host>", job = "journald"}
}

loki.write "remote" {
  endpoint {
    url = "http://192.0.2.201:3100/loki/api/v1/push"
  }
}
CONF

systemctl restart alloy
```

## Per-host rollout (Windows)

For Wazuh agent on Windows: see [project 06 doc 10 validation](../../06-windows-ad-intune-hybrid/docs/10-validation.md). Also use the Wazuh Agent installer GUI (downloaded from packages.wazuh.com) and manually enter manager IP + auth key.

## Tracking the rollout

Maintain a simple table (in this project's `runbooks/` once you create one, or in your homelab notes):

| Host | node-exporter | Wazuh agent | Alloy |
|---|---|---|---|
| homelab-host | ✓ | ✓ | ✓ |
| pbs-01 | ✓ | ✓ | ✓ |
| coredns-01 | ✓ | ✓ | ✗ (Alpine — TODO) |
| ... | ... | ... | ... |

## Validation per host

- [ ] node-exporter: `curl -s http://<host-ip>:9100/metrics | head` returns metrics
- [ ] Wazuh agent: appears in `agent_control -l` on the manager
- [ ] Alloy (Linux): `systemctl is-active alloy` = active, logs visible in Loki

## Where to next

← [08](08-wazuh-install.md) → [10 — Validation](10-validation.md) ↑ [Index](README.md)
