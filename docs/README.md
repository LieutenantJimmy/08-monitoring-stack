# Documentation index

Step-by-step rebuild guide for the observability + security telemetry stack.

| # | Doc | What it covers |
|---|---|---|
| 01 | [Prerequisites](01-prerequisites.md) | Sizing, network reachability, what other projects depend on |
| 02 | [LXC provisioning](02-lxc-provision.md) | Ubuntu 24.04 LXC on Proxmox, networking, baseline |
| 03 | [Prometheus + node-exporter](03-prometheus-install.md) | Install, scrape config, retention |
| 04 | [Loki + Alloy](04-loki-alloy-install.md) | Loki for logs, Alloy as the unified agent (replaces rsyslog+promtail) |
| 05 | [Grafana](05-grafana-install.md) | Install, datasources, dashboards, users + Authentik OIDC (optional) |
| 06 | [SNMP + Redfish exporters](06-snmp-redfish.md) | snmp_exporter (pinned 0.25.0), redfish_exporter for HPE iLO |
| 07 | [UniFi Poller](07-unifi-poller.md) | UniFi controller + AP metrics into Prometheus |
| 08 | [Wazuh manager + indexer + dashboard](08-wazuh-install.md) | Security telemetry stack |
| 09 | [Agent fleet rollout](09-agent-rollout.md) | node-exporter + Wazuh agent + Alloy on every host |
| 10 | [Validation + ongoing health](10-validation.md) | Per-pass + monthly checks |

## Companion artefacts

- [`../configs/`](../configs/) — Prometheus scrape configs, Alloy config, datasource provisioning
- [`../scripts/`](../scripts/) — CT bootstrap + Wazuh enrollment + verify
- [`../examples/`](../examples/) — sample iLO scrape config, sample agent enrollment

## Reading paths

**Build same thing**: 01 → 10 in order.
**Just want metrics**: 01 → 03 → 06 → 07.
**Just want logs**: 01 → 04 → 09.
**Just want security**: 01 → 08 → 09.
