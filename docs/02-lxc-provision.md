# 02 — LXC provisioning

> **Outcome** Ubuntu 24.04 LXC running with networking + baseline tooling
> **Time** ~10 min
> **Prerequisites** [01 — Prerequisites](01-prerequisites.md)

## Provision via PVE CLI

```bash
pct create 4201 local:vztmpl/ubuntu-24.04-standard_<version>_amd64.tar.zst \
  --hostname grafana-01 \
  --rootfs ssd-pool:64 \
  --cores 2 --memory 4096 --swap 1024 \
  --net0 name=eth0,bridge=vmbr0,ip=192.0.2.201/24,gw=192.0.2.1 \
  --nameserver 192.0.2.251 \
  --unprivileged 1 \
  --features keyctl=0,nesting=0 \
  --onboot 1 --start 1
```

## Baseline

```bash
pct enter 4201
apt update && apt upgrade -y
apt install -y curl gnupg lsb-release apt-transport-https ca-certificates jq
timedatectl set-timezone Europe/Zurich
```

## Validation

- [ ] `pct status 4201` = running
- [ ] `pct exec 4201 -- ping -c 2 8.8.8.8` succeeds
- [ ] Internal DNS resolves: `pct exec 4201 -- dig +short grafana.inet.<your-domain>` returns the NPM IP

## Where to next

← [01](01-prerequisites.md) → [03 — Prometheus](03-prometheus-install.md) ↑ [Index](README.md)
