# bootstrap-tenant

App-of-apps for the MTA workshop tenant (MTA + MigIQ + coolstore-e2e) plus shared LLM config.

## Namespaces

| App | Namespace |
|---|---|
| MTA / MigIQ / LLM | `{{user}}-mta` |
| Coolstore runtime (future) | `{{user}}-coolstore` |
| Petclinic (mta-ops source, future) | `{{user}}-petclinic` |

## Registry (in-cluster Quay)

Cluster bootstrap installs Quay (`charts/quay`). After `quay-init`, ConfigMap `mta-registry` holds `imagePrefix` (e.g. `quay-….apps…/mta`). Workshop-built images (migiq skills/agent, petclinic, …) push/pull via that prefix — not public `quay.io/...` for lab artifacts.

Set `registry.imagePrefix` / `registry.host` on this chart via AgnosticV `helm_values` once the Route is known, or read `mta-registry` from `openshift-gitops` / `mta-quay`.

## LLM values (RHDP MaaS)

| Path | How |
|---|---|
| **Lab (AgnosticV)** | Non-empty `ocp4_workload_gitops_bootstrap_helm_values` with `llm.baseUrl` / `llm.model` / `llm.apiKey` from `MaaSSandbox`. See [`../agnosticv/helm-values.snippet.yaml`](../agnosticv/helm-values.snippet.yaml). |
| **Dev (local inject)** | `.env.secrets` + [`scripts/inject-env-secrets.sh`](scripts/inject-env-secrets.sh) → Secret `opencode-llm` + `llm.existingSecret`. |

`llm.model` is the opt-in switch. Empty model → no Secret / ConfigMap / Gateway.

## Workshop sync

RHDP seats sync **only** through Argo CD from git (AgnosticV `gitops_bootstrap`). Do **not** document `utilities/gitops-local-sync` in showroom labs — that script is for maintainers during development.
