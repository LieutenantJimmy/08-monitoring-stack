# 04 — Loki + Alloy

> **Outcome** Loki running for log storage, Alloy ingesting local journald + UDP syslog (UCG, iLO)
> **Time** ~20 min
> **Prerequisites** [03 — Prometheus](03-prometheus-install.md)

## Install Loki

Loki isn't packaged in Ubuntu 24.04 default repos. Use Grafana's official:

```bash
mkdir -p /etc/apt/keyrings
curl -fsSL https://apt.grafana.com/gpg.key | gpg --dearmor -o /etc/apt/keyrings/grafana.gpg
echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" > /etc/apt/sources.list.d/grafana.list
apt update
apt install -y loki
```

Default config at `/etc/loki/config.yml` listens on `:3100`. Sufficient for homelab.

## Install Alloy

Same repo:

```bash
apt install -y alloy
```

## Configure Alloy for journald + syslog

Edit `/etc/alloy/config.alloy`:

```hcl
// === Local journald ===
loki.source.journal "local" {
  forward_to = [loki.write.local.receiver]
  labels = {host = "grafana-01", job = "journald"}
}

// === UCG syslog (RFC3164 over UDP/514) ===
loki.source.syslog "ucg" {
  listener {
    address       = "0.0.0.0:514"
    protocol      = "udp"
    syslog_format = "rfc3164"
    labels        = {job = "syslog-ucg", instance = "192.0.2.1"}
  }
  forward_to = [loki.write.local.receiver]
}

// === iLO syslog (RFC3164 over UDP/1514) ===
loki.source.syslog "ilo" {
  listener {
    address       = "0.0.0.0:1514"
    protocol      = "udp"
    syslog_format = "rfc3164"
    labels        = {job = "syslog-ilo", instance = "192.0.2.29"}
  }
  forward_to = [loki.write.local.receiver]
}

// === Loki write target ===
loki.write "local" {
  endpoint {
    url = "http://localhost:3100/loki/api/v1/push"
  }
}
```

```bash
systemctl reload alloy
```

## Validation

- [ ] `curl -s http://localhost:3100/ready` returns `ready`
- [ ] `ss -ulnp | grep -E ':(514|1514)'` shows alloy listening
- [ ] After ~1 min, `curl -G "http://localhost:3100/loki/api/v1/labels" | jq` shows label names

## Where to next

← [03](03-prometheus-install.md) → [05 — Grafana](05-grafana-install.md) ↑ [Index](README.md)
