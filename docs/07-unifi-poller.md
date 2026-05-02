# 07 — UniFi Poller

> **Outcome** UCG, USW, and AP metrics flowing into Prometheus via UniFi Poller (`unpoller`)
> **Time** ~10 min
> **Prerequisites** [06 — SNMP + Redfish](06-snmp-redfish.md) · UniFi controller reachable from this CT

## Install (Docker-free path — single binary)

```bash
RELEASE="v2.39.0"  # CHECK https://github.com/unpoller/unpoller/releases for latest
curl -L -o /tmp/unpoller.tar.gz \
  "https://github.com/unpoller/unpoller/releases/download/${RELEASE}/unpoller-${RELEASE}-linux-amd64.tar.gz"
tar -xzf /tmp/unpoller.tar.gz -C /tmp
install -m 0755 /tmp/unpoller /usr/local/bin/

mkdir -p /etc/unpoller
```

## Create a read-only UniFi user

In UniFi Network UI: Settings → Admins → Add Admin → Restricted Admin → **Limited Admin** with View Only → save.

## Config

```bash
cat > /etc/unpoller/up.conf << 'EOF2'
[unifi]
[[unifi.controller]]
url             = "https://192.0.2.1"
user            = "unpoller-readonly"
pass            = "REPLACE_WITH_PASSWORD"
sites           = ["default"]
save_dpi        = false
save_sites      = true
save_alarms     = false
verify_ssl      = false   # UCG default cert is self-signed

[prometheus]
http_listen     = "0.0.0.0:9130"
report_errors   = false
EOF2
chmod 600 /etc/unpoller/up.conf

cat > /etc/systemd/system/unpoller.service << 'EOF2'
[Unit]
Description=UniFi Poller
After=network.target

[Service]
Type=simple
User=nobody
ExecStart=/usr/local/bin/unpoller --config /etc/unpoller/up.conf
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF2

systemctl daemon-reload
systemctl enable --now unpoller
```

## Add to Prometheus

```yaml
  - job_name: unpoller
    scrape_interval: 60s
    static_configs:
      - targets: ['localhost:9130']
```

```bash
systemctl reload prometheus
```

## Validation

- [ ] `curl -s http://localhost:9130/metrics | head -10` returns metrics
- [ ] Prometheus targets page shows `unpoller` as `up`
- [ ] In Grafana → Explore → Prometheus: `unifi_devices` returns counts per type

## Where to next

← [06](06-snmp-redfish.md) → [08 — Wazuh](08-wazuh-install.md) ↑ [Index](README.md)
