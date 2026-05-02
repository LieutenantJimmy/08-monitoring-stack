# 05 — Grafana

> **Outcome** Grafana on `:3000`, Prometheus + Loki datasources provisioned, admin login works
> **Time** ~15 min
> **Prerequisites** [04 — Loki + Alloy](04-loki-alloy-install.md)

## Install

Same Grafana apt repo from doc 04:

```bash
apt install -y grafana
systemctl enable --now grafana-server
```

Visit `http://192.0.2.201:3000`. Default credentials `admin / admin` — change on first login.

## Datasources via provisioning (recommended)

Don't add datasources via the UI — provision them as files so they're reproducible.

Create `/etc/grafana/provisioning/datasources/local.yml`:

```yaml
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://localhost:9090
    isDefault: true

  - name: Loki
    type: loki
    access: proxy
    url: http://localhost:3100
```

```bash
systemctl restart grafana-server
```

Both datasources appear under Connections → Datasources.

## Authentik OIDC (optional)

If Authentik is up ([project 07](../../07-authentik-supabase-split/)), wire OIDC for SSO. See `../configs/grafana/grafana-oidc.ini.example` for the config block to add to `/etc/grafana/grafana.ini`.

## Validation

- [ ] Grafana UI reachable at `http://192.0.2.201:3000`
- [ ] Prometheus datasource shows "Data source is working"
- [ ] Loki datasource shows "Data source is working"
- [ ] Explore tab can query both: `up` (Prometheus), `{job="journald"}` (Loki)

## Where to next

← [04](04-loki-alloy-install.md) → [06 — SNMP + Redfish](06-snmp-redfish.md) ↑ [Index](README.md)
