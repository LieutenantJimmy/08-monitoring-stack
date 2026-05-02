# Configs

| File | Target | Used by |
|---|---|---|
| `prometheus/prometheus.yml.example` | `/etc/prometheus/prometheus.yml` | doc 03 |
| `prometheus/snmp.yml` | `/etc/prometheus/snmp.yml` (compatible with 0.25.0) | doc 06 |
| `alloy/config.alloy.example` | `/etc/alloy/config.alloy` | doc 04 |
| `grafana/datasources.yml` | `/etc/grafana/provisioning/datasources/local.yml` | doc 05 |
| `grafana/grafana-oidc.ini.example` | append to `/etc/grafana/grafana.ini` | doc 05 (optional Authentik OIDC) |

## What's NOT here

- Real SNMP community strings (templates use placeholders)
- Real Wazuh dashboard credentials
- Real Authentik OIDC client_id / client_secret
