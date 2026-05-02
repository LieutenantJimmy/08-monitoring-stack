# Scripts

| Script | Purpose | When to run |
|---|---|---|
| `bootstrap-monitoring-ct.sh` | Install Prometheus + Loki + Alloy + Grafana on a fresh Ubuntu CT | Once after [doc 02](../docs/02-lxc-provision.md) |
| `enroll-wazuh-agent.sh` | Install + enroll Wazuh agent on a Linux host pointing at the manager | Once per host during fleet rollout (doc 09) |
| `verify-monitoring-state.sh` | Read-only health check on the monitoring CT | Weekly + after every change |

## Usage

```bash
# Bootstrap monitoring CT
sudo ./bootstrap-monitoring-ct.sh

# Enroll a Wazuh agent on a Linux host (run on THAT host, not on the manager)
MANAGER_IP=192.0.2.201 sudo ./enroll-wazuh-agent.sh

# Verify
sudo ./verify-monitoring-state.sh
```

All idempotent. All bash. All `bash -n` + `shellcheck` clean.
