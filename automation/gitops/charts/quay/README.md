# Quay (cluster registry)

In-cluster Red Hat Quay for **workshop images** (migiq skills/agent, petclinic, mirrored UBI builds, …).

Installed from `bootstrap-cluster` → Application `quay` → this chart.

## What you get

| Resource | Purpose |
|---|---|
| Subscription `quay-operator` | OLM install (`stable-5.0`) |
| `QuayRegistry` in `mta-quay` | Managed Postgres/Redis/NooBaa/Route (Clair off by default) |
| Job `quay-init` | Admin user, org `mta`, Secret `quay-admin`, ConfigMap `mta-registry` |
| ConfigMap `mta-registry` | `endpoint`, `host`, `organization`, `imagePrefix` (also copied to `openshift-gitops`) |

## Image convention

```text
${imagePrefix}/<name>:<tag>
# e.g. quay-quay-mta-quay.apps.<domain>/mta/spring-petclinic:latest
```

Tenant charts should take `registry.imagePrefix` from AgnosticV / `mta-registry`, not hardcode `quay.io/...` for lab-built artifacts. Platform images (`registry.redhat.io`, `registry.access.redhat.com`) stay as upstream pulls.
