# Sample: Wazuh Agent on Windows endpoint

## What you need before starting

- Wazuh manager IP (e.g., `192.0.2.201`)
- Per-agent enrollment key generated server-side via `manage_agents`

## On the manager (Linux side)

```bash
/var/ossec/bin/manage_agents
# A → Add agent
# Name: PC-01
# IP: any
# Confirm: y
# Q → Quit

# Then extract the key
/var/ossec/bin/manage_agents -e <agent-id>
# Copy the long base64 string
```

## On the Windows endpoint

1. Download Wazuh Agent installer for Windows from https://packages.wazuh.com/<version>/windows/
2. Run the MSI as Administrator.
3. In the agent manager UI:
   - Manager IP: `192.0.2.201`
   - Authentication key: paste the base64 key from the manager
   - Save
4. Manage → Start (the service won't auto-start after first install)
5. Status should flip to "Running — connected" within ~30s.

## Verify on the manager

```bash
/var/ossec/bin/agent_control -l
# Expected: PC-01 listed as "Active"
```

## Firewall

The Windows endpoint needs outbound TCP 1514 → manager IP. Check Windows Defender Firewall + any VLAN segregation if PC and manager are on different VLANs.
