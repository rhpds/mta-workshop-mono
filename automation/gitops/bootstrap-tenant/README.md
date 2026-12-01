# bootstrap-tenant

App-of-apps for the MTA workshop tenant (MTA + MigIQ + coolstore-e2e) plus shared LLM config.

## LLM values (RHDP MaaS)

| Path | How |
|---|---|
| **Lab (AgnosticV)** | Non-empty `ocp4_workload_gitops_bootstrap_helm_values` with `llm.baseUrl` / `llm.model` / `llm.apiKey` from `MaaSSandbox` (`maas_sandbox.credentials[0]`). See [`../agnosticv/helm-values.snippet.yaml`](../agnosticv/helm-values.snippet.yaml). |
| **Dev (local inject)** | `.env.secrets` + [`scripts/inject-env-secrets.sh`](scripts/inject-env-secrets.sh) → Secret `opencode-llm` + `llm.existingSecret`. |

`llm.model` is the opt-in switch. Empty model → no `opencode-llm` Secret, no `tenant-llm-config` ConfigMap, no Konveyor Gateway.

When enabled, the chart renders in `mta-<user>`:

- Secret `opencode-llm` — keys `api-key` (Gateway), `api_key`, `OPENAI_API_KEY` (Dev Spaces)
- ConfigMap `tenant-llm-config` — `OPENAI_BASE_URL`, `OPENAI_MODEL`, `gatewayEndpoint`, …

## Local sync

```bash
./utilities/gitops-local-sync tenant \
  --helm-set llm.model=qwen3-235b-a22b \
  --helm-set llm.apiKey=sk-...
./utilities/gitops-local-sync migiq --prune
```

Or inject without putting the key in Argo values:

```bash
cp .env.secrets.example .env.secrets   # fill OPENAI_API_KEY
TENANT_USER=user1 ./automation/gitops/bootstrap-tenant/scripts/inject-env-secrets.sh
./utilities/gitops-local-sync migiq --prune
```
