# 06 — SNMP + Redfish exporters

> **Outcome** snmp_exporter scraping SNMP devices (UniFi, iLO), redfish_exporter scraping HPE iLO Redfish API, both visible in Prometheus
> **Time** ~20 min
> **Prerequisites** [05 — Grafana](05-grafana-install.md)

## snmp_exporter (PINNED at 0.25.0)

> **CAUTION** Upstream snmp_exporter 0.26+ changed the `snmp.yml` schema in a backwards-incompatible way. Pin to 0.25.0 until you've migrated config.

```bash
apt install -y prometheus-snmp-exporter
apt-mark hold prometheus-snmp-exporter   # Prevent accidental upgrade
```

Edit `/etc/prometheus/snmp.yml` — see [`../configs/prometheus/snmp.yml`](../configs/prometheus/snmp.yml) for a working trimmed config compatible with 0.25.0. **Don't** use the upstream `generator` to regenerate it — that produces the new-schema output that 0.25.0 can't parse.

```bash
systemctl restart prometheus-snmp-exporter
```

Then add SNMP targets to the `snmp_devices` job in `/etc/prometheus/prometheus.yml`:

```yaml
  - job_name: snmp_devices
    static_configs:
      - targets:
          - 192.0.2.30      # homelab-host
          - 192.0.2.29      # iLO
          - 192.0.2.1       # UCG
          # ... etc
```

## redfish_exporter (HPE iLO hardware metrics)

```bash
RELEASE="v1.2.0"  # CHECK https://github.com/jenningsloy318/redfish_exporter/releases for latest
ARCH="amd64"
curl -L -o /tmp/redfish.tar.gz \
  "https://github.com/jenningsloy318/redfish_exporter/releases/download/${RELEASE}/redfish_exporter-${RELEASE}.linux-${ARCH}.tar.gz"
tar -xzf /tmp/redfish.tar.gz -C /tmp
install -m 0755 /tmp/redfish_exporter-*/redfish_exporter /usr/local/bin/

mkdir -p /etc/redfish_exporter
cat > /etc/redfish_exporter/config.yml << 'EOF2'
hosts:
  192.0.2.29:
    username: Administrator
    password: REPLACE_WITH_ILO_ADMIN_PASSWORD
  default:
    username: Administrator
    password: REPLACE_WITH_ILO_ADMIN_PASSWORD
EOF2
chmod 600 /etc/redfish_exporter/config.yml

cat > /etc/systemd/system/redfish-exporter.service << 'EOF2'
[Unit]
Description=Redfish Exporter
After=network.target

[Service]
Type=simple
User=nobody
ExecStart=/usr/local/bin/redfish_exporter --config.file=/etc/redfish_exporter/config.yml --web.listen-address=0.0.0.0:9610
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF2

systemctl daemon-reload
systemctl enable --now redfish-exporter
```

Add Redfish scrape job to Prometheus — see [homelab-host doc 06](../../02-homelab-host/docs/06-ilo-bmc.md#4-redfish-exporter-hpe-hardware-metrics).

## Validation

- [ ] snmp_exporter responds: `curl -s 'http://127.0.0.1:9116/snmp?target=192.0.2.30&module=if_mib' | head -5`
- [ ] redfish_exporter responds: `curl -s 'http://127.0.0.1:9610/redfish?target=192.0.2.29' | grep redfish_system_health`
- [ ] Prometheus targets page shows `snmp_devices` + `redfish_ilo` jobs `up`

## Where to next

← [05](05-grafana-install.md) → [07 — UniFi Poller](07-unifi-poller.md) ↑ [Index](README.md)
