# Changelog

Date-based versioning (`YYYY.MM.DD-N`).

## [Unreleased]

### To do

- Add Wazuh agent enrollment automation (cloud-init snippet)
- Add Loki retention policy tuning notes (currently default)
- Add Grafana dashboard JSON exports for the iLO + Proxmox boards

## [2026.05.02-1] — initial public draft

### Added

- Project README (overview, decisions, Docker→system-packages migration)
- `docs/` — full step-by-step from fresh CT to fleet rollout
- `configs/` — Prometheus + Alloy + sample Grafana datasource provisioning
- `scripts/` — bootstrap CT, enroll Wazuh agent, verify monitoring state
- `examples/` — sample SNMP + node-exporter scrape config

### Source material

Built from the private homelab working notes (IPERKA dump). Kept off the public release.
