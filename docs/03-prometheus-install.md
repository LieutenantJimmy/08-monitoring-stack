# 03 — Prometheus + node-exporter

> **Outcome** Prometheus running with 30-day retention, scraping itself + node-exporter on the local CT
> **Time** ~15 min
> **Prerequisites** [02 — LXC provisioning](02-lxc-provision.md)

## Install via apt (system packages, not Docker)

```bash
apt install -y prometheus prometheus-node-exporter
```

This gets Prometheus running on `:9090` and node-exporter on `:9100`. Both auto-enabled at boot.

## Configure scrape jobs

Edit `/etc/prometheus/prometheus.yml`:

```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: prometheus
    static_configs:
      - targets: ['localhost:9090']

  - job_name: node
    static_configs:
      - targets:
          - 'localhost:9100'
          # Add other hosts as you roll out node-exporter — see doc 09

  - job_name: snmp_devices
    scrape_interval: 60s
    static_configs:
      - targets: []   # Filled in by doc 06
    metrics_path: /snmp
    params:
      module: [if_mib]
    relabel_configs:
      - source_labels: [__address__]
        target_label: __param_target
      - source_labels: [__param_target]
        target_label: instance
      - target_label: __address__
        replacement: 127.0.0.1:9116
```

## Retention

Default is 15 days. Bump to 30:

```bash
sed -i 's|^ARGS=.*|ARGS="--storage.tsdb.retention.time=30d"|' /etc/default/prometheus
systemctl restart prometheus
```

## Validation

- [ ] `curl -s http://localhost:9090/-/healthy` returns OK
- [ ] `curl -s http://localhost:9100/metrics | head -5` returns metric lines
- [ ] In Prometheus UI (`http://192.0.2.201:9090`) → Status → Targets shows `prometheus` and `node` as `up`

## Where to next

← [02](02-lxc-provision.md) → [04 — Loki + Alloy](04-loki-alloy-install.md) ↑ [Index](README.md)
