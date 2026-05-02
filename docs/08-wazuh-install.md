# 08 — Wazuh manager + indexer + dashboard

> **Outcome** Wazuh manager listening for agents on TCP/1514 + 1515, indexer receiving events, dashboard reachable
> **Time** ~30 min
> **Prerequisites** [07 — UniFi Poller](07-unifi-poller.md), 4+ GB RAM allocated to the CT

## Install via Wazuh repository

```bash
WAZUH_VERSION="4.10"   # CHECK https://documentation.wazuh.com/current/installation-guide/ for latest
curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --dearmor -o /usr/share/keyrings/wazuh.gpg
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/${WAZUH_VERSION}/apt/ stable main" > /etc/apt/sources.list.d/wazuh.list
apt update
apt install -y wazuh-manager wazuh-indexer wazuh-dashboard
```

## Configure indexer + start everything

The default config works for single-node homelab. Run the bundled init:

```bash
# Initialise the indexer (one-time)
/usr/share/wazuh-indexer/bin/indexer-security-init.sh

# Start services in order
systemctl daemon-reload
systemctl enable --now wazuh-indexer
sleep 30
systemctl enable --now wazuh-manager
systemctl enable --now wazuh-dashboard
```

## Initial credentials

Default admin password is in `/etc/wazuh-indexer/internal_users.yml` after init. Change immediately:

```bash
# Generate a strong password and rotate
NEW_PASS="$(openssl rand -base64 32)"
echo "Save this offline: $NEW_PASS"
# Rotation procedure documented in Wazuh's docs — don't forget to update wazuh-dashboard's password reference too
```

## Wazuh listeners

After install:

| Port | Protocol | Purpose |
|---|---|---|
| 1514 | TCP | Agent telemetry |
| 1515 | TCP | Agent enrollment (wazuh-authd) |
| 55000 | TCP | Manager REST API |
| 9200 | TCP (localhost) | Indexer |
| 443 | TCP (or 5601) | Dashboard UI |

```bash
ss -tlnp | grep -E ':(1514|1515|55000|9200)'
```

## Validation

- [ ] All three services running: `systemctl is-active wazuh-{manager,indexer,dashboard}`
- [ ] Listeners on 1514, 1515, 55000 present
- [ ] Dashboard reachable at `https://192.0.2.201` (or `:5601`)
- [ ] Manager has at least one agent (itself) listed: `/var/ossec/bin/manage_agents -l`

## Where to next

← [07](07-unifi-poller.md) → [09 — Agent fleet rollout](09-agent-rollout.md) ↑ [Index](README.md)
