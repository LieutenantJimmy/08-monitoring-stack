# 01 — Prerequisites

> **Outcome** Hardware sizing decided, network reachability confirmed, dependencies identified
> **Time** ~10 min reading
> **Prerequisites** None

## Sizing

For a homelab fleet of ~20 hosts with 30-day Prometheus retention + ~1 GB/day log volume:

| Resource | Minimum | Recommended |
|---|---|---|
| vCPU | 2 | 2-4 |
| RAM | 2 GB | 4 GB (when Wazuh is added) |
| Disk | 32 GB | 64 GB+ (Prometheus TSDB grows quickly) |

## What this stack scrapes

| Source | Method | Project link |
|---|---|---|
| the homelab host + LXCs | node-exporter + journald via Alloy | [02 — homelab-host](../../02-homelab-host/) |
| iLO BMC | SNMP + Redfish + syslog | [02 — homelab-host doc 06](../../02-homelab-host/docs/06-ilo-bmc.md) |
| UniFi gear | UniFi Poller + UCG syslog via Alloy | [03 — DNS + reverse proxy](../../03-internal-dns-reverse-proxy/) |
| Windows endpoints | Wazuh agent | [06 — Windows AD](../../06-windows-ad-intune-hybrid/) |

## Network reachability

The monitoring CT needs:
- **Outbound to every monitored target** on its scrape port (9100 for node-exporter, 161 for SNMP, 443 for Redfish, etc.)
- **Inbound from every Wazuh agent** on TCP/1514 + TCP/1515 + TCP/55000
- **Inbound from every syslog source** on UDP/514 + UDP/1514

If your VLAN firewall blocks any of these, services silently report "Down".

## Validation

- [ ] Sizing decided
- [ ] CT IP allocated (e.g., `192.0.2.201`)
- [ ] Firewall rules drafted

## Where to next

← (first doc) → [02 — LXC provisioning](02-lxc-provision.md) ↑ [Index](README.md)
