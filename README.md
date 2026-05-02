# Observability stack — Grafana + Prometheus + Loki + Alloy + Wazuh

> [!NOTE]
> **Status** Live · all on `grafana-01` (CT 4201) on homelab-host; agent fleet rollout ongoing
> **Layer** Observability
> **Public-ready** No · needs generalization pass before publishing
> **Target repo** `github.com/LieutenantJimmy/08-monitoring-stack`
> **Card text** *"One LXC running the full observability and security telemetry stack: Grafana, Prometheus, Loki, Alloy log shipping, UniFi Poller, Wazuh manager, Redfish hardware metrics. Dockerized at first; migrated to system packages on homelab-host for simplicity."*

## Contents

- [At a glance](#at-a-glance)
- [The brief](#the-brief)
- [Architecture](#architecture)
- [Decisions journal](#decisions-journal)
- [Phases — how the stack evolved](#phases--how-the-stack-evolved)
- [What I learned](#what-i-learned)
- [What I'd do differently](#what-id-do-differently)
- [Limitations + disclaimers](#limitations--disclaimers)
- [References](#references)

---

## At a glance

A single LXC container (`grafana-01`, CT 4201) running the entire observability and security-telemetry stack for the homelab: **Prometheus** for metrics with 30-day retention, **Loki** for logs, **Grafana** as the UI on top, **Alloy** (Grafana's modern unified agent) for log ingestion, **UniFi Poller** scraping the UCG and switches, **redfish_exporter** pulling HPE iLO hardware health, **snmp_exporter** for SNMP-only devices like the iLO MIBs, and **Wazuh manager** receiving security telemetry from agents on every Linux + Windows endpoint in the fleet.

Single container, multiple roles. Started as a Docker Compose stack on the cluster; rebuilt as system packages during the [homelab-host migration](https://github.com/LieutenantJimmy/02-homelab-host) because system packages on Debian have a smaller failure surface than docker-compose-on-LXC-with-nesting. The Docker image churn on the cluster (Grafana 12.4.2 → 12.5 → ...) was a constant low-grade tax; system packages slow the cadence to whatever Debian ships, which is exactly the right pace for a homelab.

Hardware metrics + service metrics + logs + security events all land on the same Grafana, queryable across the same time window. A fan failure on homelab-host and a Prometheus scrape error on `vpn-01` show up on the same dashboard.

---

## The brief

What this stack has to deliver:

- **Service health visibility.** Is everything running? When did it last fail? How often? Who's the noisiest service in the last week?
- **Hardware health visibility.** the homelab host's CPU temps, fan RPMs, PSU output, drive SMART, memory health. From iLO via Redfish, alongside service metrics.
- **Network device visibility.** UCG, USW Aggregation, AP — metrics + syslog from each, in the same Grafana.
- **Centralised logs.** Every Linux host ships its journald + service logs to Loki via Alloy. Every Windows host ships its event log via Wazuh agent. Every UDP syslog source (UCG, iLO) lands on the same Loki.
- **Security telemetry.** Wazuh manager receiving file-integrity, login attempts, configuration drift, and suspicious activity from agents on every endpoint.
- **No SaaS dependencies.** Self-hosted end-to-end. No Datadog, no New Relic, no Grafana Cloud. The whole stack survives an internet outage.
- **Single dashboard surface.** I should not have to flip between three tools to debug "why was that service slow at 2 AM yesterday?" — metrics, logs, security events all queryable from Grafana.

---

## Architecture

### Data flow

```mermaid
flowchart LR
    subgraph Sources["📡 Telemetry sources"]
        direction TB
        H1[Linux hosts<br/>node-exporter]
        H2[Linux hosts<br/>journald + Alloy]
        H3[Windows hosts<br/>Wazuh agent]
        H4[UCG + UniFi APs<br/>UniFi API]
        H5[UCG syslog<br/>UDP 514]
        H6[iLO 5 BMC<br/>SNMP / Redfish / syslog]
        H7[the homelab host Proxmox<br/>pve-exporter + node-exporter]
    end

    subgraph CT4201["grafana-01 · CT 4201 · 192.0.2.201"]
        direction TB

        SHIP[Alloy<br/>log + syslog ingestion]
        SNMP[snmp_exporter :9116]
        REDFISH[redfish_exporter :9610]
        UNPOLL[UniFi Poller :9130]
        WAZ_M[Wazuh manager<br/>:1514 + :1515 + :55000]

        subgraph TSDBs["Storage + indexers"]
            PROM[(Prometheus<br/>:9090<br/>30 d retention)]
            LOKI[(Loki :3100)]
            WAZ_IDX[(Wazuh indexer)]
        end

        GRAF[Grafana :3000<br/>UI + alerting]
    end

    H1 --> PROM
    H7 --> PROM
    H4 --> UNPOLL --> PROM
    H6 -->|SNMP| SNMP --> PROM
    H6 -->|Redfish| REDFISH --> PROM
    H6 -->|UDP 1514| SHIP --> LOKI
    H5 --> SHIP
    H2 --> SHIP --> LOKI
    H3 --> WAZ_M --> WAZ_IDX

    PROM --> GRAF
    LOKI --> GRAF
    WAZ_IDX -.federated query.-> GRAF
```

### Container

| Field | Value |
|---|---|
| CT ID | 4201 |
| Hostname | `grafana-01` |
| IP | `192.0.2.201/24` |
| OS | Ubuntu 24.04 (post-migration; was Debian on the cluster) |
| Resources | 2 vCPU · 2 GB RAM · 16 GB disk |
| Privileged | No — unprivileged LXC |
| Features | none on homelab-host (was `nesting=1` on the cluster era for Docker) |

---

## Decisions journal

### Why one container hosting everything, not a service-per-CT split

Each of these services *could* live in its own container — Grafana CT, Prometheus CT, Loki CT, Wazuh CT, etc. That's the "microservice purist" answer.

What actually matters at homelab scale: **operational coupling is fine when the services are operationally coupled.** Grafana is useless without Prometheus and Loki. Wazuh manager and indexer are designed as a single deployment unit. Alloy ingests for the same Loki that Grafana queries. Splitting them into separate CTs adds inter-container network hops, complicates upgrades, and gives me 7 things to monitor instead of 1.

> [!IMPORTANT]
> **Picked one container.** The whole stack is a single failure domain anyway — if `grafana-01` dies, I lose all observability whether it's one CT or seven. One container = one upgrade window, one set of logs, one snapshot. The split-into-CTs argument wins at scale; at homelab scale it loses to the "fewer things to maintain" argument.

### Why migrate from Docker Compose → system packages

The cluster-era stack was Docker Compose on an LXC with `nesting=1` enabled. Worked, but accumulated friction:

- **`nesting=1` LXCs have a known security weakness** vs unprivileged-no-nesting LXCs
- **Image churn is constant** — Grafana ships major versions roughly quarterly, with every release tempting an upgrade
- **`docker-compose.yml` becomes a configuration shadow-state** that's separate from the OS package manager — two upgrade paths to keep in sync
- **System packages on Debian are stable, signed, and patched on the OS cadence** — slower but more predictable

The homelab-host rebuild was the natural moment to cut over. Now Grafana, Prometheus, Loki, Alloy, snmp_exporter, redfish_exporter all run as `apt`-managed services. UniFi Poller stays on the GitHub binary because there's no Debian package, but it's a single binary + systemd unit — minimal Docker-in-LXC complexity to inherit.

> [!NOTE]
> **The Docker era wasn't wrong.** It was the right choice when the stack was being prototyped — fast iteration, easy version pinning, easy teardown. The system-packages choice fits the operational mode I'm in *now* (slow, stable, predictable patching). Both are correct in their context.

### Why Loki + Alloy instead of ELK/EFK

Three options for log aggregation:

| Stack | Pros | Cons |
|---|---|---|
| **Loki + Alloy + Grafana** | Same UI as metrics, low-resource, label-based indexing, native Grafana integration | Slower for full-text search across large volumes |
| ELK (Elasticsearch + Logstash + Kibana) | Best-in-class full-text search, mature ecosystem | Heavyweight (Elasticsearch wants ≥4 GB RAM minimum), separate UI |
| Graylog | Self-contained appliance, decent UI | Heavyweight, separate UI, ecosystem smaller than ELK |

> [!IMPORTANT]
> **Picked Loki.** The use case is "tail logs from N hosts and grep them in Grafana", not "build a SIEM with petabyte search". Loki's label-based model fits homelab volumes (a few GB/day across all hosts), runs in 256 MB, and shares the Grafana UI so I never leave one tool. Wazuh handles the security-event side; ELK would have been "best in class" overkill.

### Why Alloy specifically (not Promtail directly)

Alloy is Grafana's unified agent — it can ingest logs (the Promtail role), scrape metrics (the Prometheus agent role), forward OpenTelemetry traces, and act as a syslog receiver, all from one binary with one config file. Promtail still works fine, but it's the "logs only" subset of what Alloy does, and Grafana has signalled Alloy as the strategic direction (Promtail is in maintenance mode).

For the syslog story specifically: Alloy's `loki.source.syslog` block listens on UDP and streams directly to Loki, no rsyslog-as-intermediate-buffer. Cleaner pipeline. The cluster era had rsyslog → file → Promtail → Loki (three hops, an on-disk buffer); the homelab-host stack has Alloy listening directly (one hop, in-memory).

### Why pin snmp_exporter to 0.25.0 (the schema break)

Upstream `snmp_exporter` 0.26+ changed the `snmp.yml` config schema in a backwards-incompatible way. The packaged version on Debian Trixie is 0.25.0, which uses the older schema. My `snmp.yml` is hand-trimmed to work with 0.25.0 (the upstream `generator.yml` produces a schema that 0.26+ expects).

> [!CAUTION]
> **Pinned to 0.25.0** until either I rewrite `snmp.yml` for the new schema or Debian ships 0.26+. If I `apt upgrade` past the package and the schema breaks, SNMP scraping silently dies. The pin is documented in `apt-mark hold prometheus-snmp-exporter` and in the operational runbook so a future-me doesn't accidentally break it.

### Why Wazuh, not just relying on logs in Loki

Logs and security events overlap but they're not the same. Loki tells you "what happened on the system". Wazuh tells you "what happened on the system *and whether it should worry you*" — file integrity monitoring, audit-rule violations, brute-force detection, configuration drift, vulnerability scanning, MITRE ATT&CK mapping.

Doing all of that with Loki + custom alerting rules would be reinventing Wazuh badly. Running Wazuh manager + agents alongside the Grafana stack gives me a real SIEM-lite at the cost of an extra package and ~500 MB RAM. The Wazuh dashboard is a separate UI (their OpenSearch-based interface), but the federated query capability lets Grafana surface the most important Wazuh metrics on the same dashboards as service health.

### Why hourly HA enforcement script (carried over from cluster era)

In the cluster era, a Python cron in CT 4201 used the PVE API to enforce HA + `onboot=1` on every guest hourly. The script outlived the cluster — it now runs on homelab-host-as-standalone too, where the HA part is moot but the `onboot=1` part still matters. Keeps me from accidentally creating a guest without `onboot=1` and watching it stay down after a homelab-host reboot.

Source kept in CT 4201 because that's where the original lived; could move to homelab-host directly but there's no reason to.

---

## Phases — how the stack evolved

```mermaid
gantt
    title Monitoring stack evolution
    dateFormat YYYY-MM-DD
    axisFormat %b %d

    section Phase 1 (cluster)
    Docker Compose stack on CT 4201 (node-1)    :2026-04-10, 4d
    rsyslog → Promtail → Loki pipeline        :2026-04-10, 4d
    UniFi Poller + node-exporter on cluster   :2026-04-10, 4d

    section Phase 2 (migration)
    CT 4201 restored to homelab-host                 :crit, 2026-04-15, 1d
    Reinstalled as system packages (no Docker) :crit, 2026-04-16, 2d

    section Phase 3 (post-migration polish)
    Alloy replaces rsyslog + Promtail         :2026-04-17, 1d
    iLO SNMP + Redfish + syslog wired         :2026-04-17, 1d
    Wazuh manager + indexer + dashboard       :2026-04-25, 1d

    section Phase 4 (fleet rollout, ongoing)
    Wazuh agents to Linux LXCs                 :active, 2026-04-25, 14d
    Wazuh agents to Windows endpoints          :active, 2026-05-02, 7d
    node-exporter to all Linux hosts           :active, 2026-04-25, 14d
    Promtail/Alloy on UniFi devices            :active, 2026-04-30, 14d
```

### Phase 1 — Docker stack on the cluster (2026-04-10 → 2026-04-14)

Stood up as a Docker Compose stack inside CT 4201 (`grafana-1a`, on node-1) during the cluster era. Grafana 12.4.2, Prometheus 3.11.1, Loki 3.7.1, Promtail, UniFi Poller, plus a separate Promtail-syslog Docker container that read from a file written by an LXC-level rsyslog daemon. Worked end-to-end, but the multi-hop syslog pipeline (UDP → rsyslog → file → Promtail → Loki) was operational tax for no architectural benefit.

### Phase 2 — Migration to homelab-host + de-Docker (2026-04-15 → 2026-04-17)

CT 4201 was restored to homelab-host from PBS as part of the [emergency migration](https://github.com/LieutenantJimmy/01-proxmox-cluster-retired#phase-3--decommission-2026-04-15). The container came up working in its Docker form, but the migration was the right moment to retire Docker-in-LXC.

Rebuilt as Ubuntu 24.04 LXC with system packages: `prometheus`, `prometheus-node-exporter`, `prometheus-snmp-exporter`, `grafana`, `loki`, `alloy`. UniFi Poller stayed on its GitHub binary + systemd unit. Configs migrated from the Docker Compose volume mounts to standard `/etc/<service>/` paths. `nesting=1` removed from the container — cleaner LXC posture.

### Phase 3 — Post-migration polish (2026-04-17 → 2026-04-25)

**Alloy replaces the rsyslog → Promtail chain.** A single Alloy daemon now listens on UDP/514 (UCG syslog), UDP/1514 (iLO syslog), and ingests journald from local services. Forwards everything to Loki with proper job labels (`syslog-ucg`, `syslog-ilo`, `journald`). Three hops collapsed to one.

**iLO observability triple-stream wired.** The full iLO 5 setup documented in [project 02](https://github.com/LieutenantJimmy/02-homelab-host#why-ilo-out-of-band-wired-into-grafana) — SNMP via snmp_exporter, Redfish via redfish_exporter (120s scrape, 90s timeout because iLO's REST API is slow), syslog via Alloy on UDP 1514. All three feeding the same Grafana board labelled "iLO Hardware — homelab-host (Redfish)".

**Wazuh manager + indexer + dashboard installed.** All three packages on `grafana-01`. Manager listens on TCP/1514 (agent comms) + TCP/1515 (enrollment) + TCP/55000 (REST API). Indexer on TCP/9200 (localhost-only). Dashboard exposed on its own port for the Wazuh-native UI. First agent enrolled was homelab-host itself (agent ID 002).

### Phase 4 — Fleet rollout (2026-04-25 onward, ongoing)

Wazuh agent enrollment is incremental — each endpoint gets enrolled via `manage_agents` on the manager (or via `wazuh-authd` for automatic enrollment with a shared password), the agent is configured with the manager IP + the per-agent key pair, and the service started. Roll-out tracked as a discrete project task.

Current agent inventory (as of 2026-05-02):

| Agent ID | Hostname | OS | Status |
|---|---|---|---|
| 002 | homelab-host | Proxmox VE 9 | active |
| 003 | PC-01 | Win 11 Pro | enrolled, awaiting first connect |
| 004 | NB-01 | Win 11 Pro | enrolled, awaiting first connect |
| 005 | NB-02 | Win 11 Pro | enrolled, awaiting first connect |
| (more) | Linux LXCs | Alpine / Ubuntu | rolling out |

Same pattern for `prometheus-node-exporter` rollout — each LXC gets the package installed, Prometheus scrape config updated to add the new target. The rollout is mechanical but slow because each one is a separate maintenance window.

---

## What I learned

**System packages outlast Docker images.** The Docker stack worked great until it didn't — every Grafana minor release tempted an upgrade, every upgrade had a non-zero chance of breaking dashboards or panel queries. System packages slow the cadence to Debian's pace, which is exactly the right pace for "this should just work".

**Pipelines compress.** rsyslog → file → Promtail → Loki was three hops, an on-disk buffer, and three things that could fail independently. Alloy listening on UDP directly is one hop. Same data flow, fewer moving parts. When you find yourself with three hops doing the work of one, look hard at whether you actually need the intermediate stages.

**One UI is worth a lot.** The fact that Grafana surfaces metrics, logs, and (federated) security events from one place means I can debug "service slow at 2 AM" by linking from a Prometheus latency spike to the relevant Loki log lines without leaving the page. Splitting that into Grafana + Kibana + Wazuh dashboard would have multiplied the cognitive load.

**Pin packages that depend on schema you control.** `snmp_exporter` 0.26+'s schema change would have silently broken SNMP scraping if I'd `apt upgrade`d. The pin on 0.25.0 is documented and visible in `apt-mark hold` output. Same lesson applies to any tool where YOUR config is tightly coupled to the tool's parser.

**A SIEM-lite is worth its weight.** Wazuh adds ~500 MB RAM and pays for it many times over in "is this login attempt suspicious", "did anyone touch `/etc/sudoers` since last week", "is this binary in a known vulnerability database". Logs in Loki tell you what happened; Wazuh tells you what to *worry* about.

---

## What I'd do differently

**Skip the Docker phase entirely on day one.** I went Docker-first because that's what every "homelab Grafana stack" tutorial assumes. With hindsight, system packages would have been the right call from the start — the stack is stable enough that fast iteration wasn't actually needed.

**Front-load the agent rollout.** The Wazuh + node-exporter rollout is mechanical and dragged out across weeks because each endpoint is a separate maintenance window. A scripted Ansible-style rollout (or just a well-tested cloud-init snippet for new LXCs) would have compressed weeks into hours.

**Use the unified Alloy from day one.** Promtail-syslog as a separate Docker container made sense in the cluster era, but Alloy was already the strategic Grafana agent at that point. Going straight to Alloy would have skipped the Promtail-syslog step entirely.

---

## Limitations + disclaimers

> [!WARNING]
> Several choices are explicit homelab trade-offs.

| Choice | Trade-off |
|---|---|
| Single CT for the whole stack | If `grafana-01` dies, total observability outage. Backups + fast restore mitigate, redundancy doesn't exist |
| Loki for logs (not ELK) | Limited full-text search at scale; fine for homelab volumes, would not scale to enterprise |
| Wazuh manager + indexer + dashboard on the same CT | Tight coupling; production would split them |
| `snmp_exporter` pinned at 0.25.0 | Stuck behind upstream until I migrate the `snmp.yml` schema |
| 30-day Prometheus retention | Long-term trends require manual export or a separate Mimir/Thanos backend |
| No alert routing yet | Grafana alerting exists but rules are not yet defined; today's alerting is "I look at the dashboards" |

---

## References

### Project cross-links

- [02 — the homelab host hypervisor](https://github.com/LieutenantJimmy/02-homelab-host) — host being monitored; iLO triple-stream wires into this stack
- [01 — Proxmox cluster retired](https://github.com/LieutenantJimmy/01-proxmox-cluster-retired) — original Docker stack lived on the cluster CT 4201
- [09 — PBS backup](https://github.com/LieutenantJimmy/09-pbs-backup) — PBS metrics scraped via SNMP + node-exporter
- [12 — VLAN tenant isolation](https://github.com/LieutenantJimmy/12-vlan-tenant-isolation) — VLAN 6 tenant LXCs run their own observability instance; this one only sees VLAN 4
- [03 — Internal DNS](https://github.com/LieutenantJimmy/03-internal-dns-reverse-proxy) — `grafana.inet.example.com` proxied via NPM

### Source documents

Private working notes from the homelab build (the IPERKA dump) are kept off the public release.


### Upstream

- [Grafana Labs — Alloy documentation](https://grafana.com/docs/alloy/latest/)
- [Prometheus snmp_exporter](https://github.com/prometheus/snmp_exporter) — note the 0.26 schema break
- [Wazuh documentation](https://documentation.wazuh.com/current/index.html)
- [redfish_exporter](https://github.com/jenningsloy318/redfish_exporter) — for HPE iLO 5 hardware metrics
- [UniFi Poller (unpoller)](https://github.com/unpoller/unpoller)
