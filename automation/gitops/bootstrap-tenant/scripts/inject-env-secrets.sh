#!/usr/bin/env bash
# Local / sandbox inject of RHDP MaaS credentials (never commit .env.secrets).
#
# Creates Secret opencode-llm in the MTA and Dev Spaces tenant namespaces and pins
# the bootstrap-tenant Argo Application to llm.existingSecret (clears apiKey) so
# the next sync cannot wipe the Secret. Matches AgnosticV helm_values shape for llm.*.
#
# Usage:
#   TENANT_USER=user1 ./automation/gitops/bootstrap-tenant/scripts/inject-env-secrets.sh
# Optional: ENV_SECRETS=... ARGO_APP=bootstrap-tenant SKIP_ARGO=1 SKIP_SYNC=1
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
ENV_FILE="${ENV_SECRETS:-${ROOT}/.env.secrets}"
TENANT_USER="${TENANT_USER:-user1}"
TENANT_NS="${TENANT_NS:-${TENANT_USER}-mta}"
DEVSPACES_NS="${DEVSPACES_NS:-${TENANT_USER}-devspaces}"
ARGO_APP="${ARGO_APP:-bootstrap-tenant}"
ARGO_NS="${ARGO_NS:-openshift-gitops}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "ERROR: missing ${ENV_FILE} (copy from .env.secrets.example)" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "${ENV_FILE}"
set +a

if [[ -z "${OPENAI_API_KEY:-}" ]]; then
  echo "ERROR: set OPENAI_API_KEY in ${ENV_FILE}" >&2
  exit 1
fi

OPENAI_BASE_URL="${OPENAI_BASE_URL:-https://maas-rhdp.apps.maas.redhatworkshops.io/v1}"
OPENAI_MODEL="${OPENAI_MODEL:-qwen3-235b-a22b}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing $1" >&2; exit 1; }; }
need oc

inject_secret() {
  local ns="$1"
  echo "Injecting opencode-llm into ${ns} (model=${OPENAI_MODEL})..."
  oc create namespace "${ns}" --dry-run=client -o yaml | oc apply -f - >/dev/null
  oc create secret generic opencode-llm -n "${ns}" \
    --from-literal=api-key="${OPENAI_API_KEY}" \
    --from-literal=api_key="${OPENAI_API_KEY}" \
    --from-literal=OPENAI_API_KEY="${OPENAI_API_KEY}" \
    --dry-run=client -o yaml | oc apply -f -
}

inject_secret "${TENANT_NS}"
inject_secret "${DEVSPACES_NS}"

if [[ "${SKIP_ARGO:-0}" == "1" ]]; then
  echo "SKIP_ARGO=1 — Secret applied; Argo Application not updated."
  exit 0
fi

if ! oc get application "${ARGO_APP}" -n "${ARGO_NS}" &>/dev/null; then
  echo "WARN: Application ${ARGO_APP} not found in ${ARGO_NS}; Secret only." >&2
  exit 0
fi

echo "Updating Argo Application ${ARGO_APP} helm values (llm.existingSecret)..."
TMP=$(mktemp)
oc get application "${ARGO_APP}" -n "${ARGO_NS}" -o json >"${TMP}.in"
TENANT_USER="${TENANT_USER}" \
OPENAI_BASE_URL="${OPENAI_BASE_URL}" \
OPENAI_MODEL="${OPENAI_MODEL}" \
python3 - "${TMP}.in" "${TMP}.out" <<'PY'
import json, os, re, sys

inp, outp = sys.argv[1], sys.argv[2]
user = os.environ["TENANT_USER"]
base = os.environ["OPENAI_BASE_URL"]
model = os.environ["OPENAI_MODEL"]

with open(inp) as f:
    app = json.load(f)

src = app.setdefault("spec", {}).setdefault("source", {})
# Drop kustomize-envvar plugin so Helm values apply.
src.pop("plugin", None)
src.pop("kustomize", None)
helm = src.setdefault("helm", {})
vals = helm.get("values") or ""

# Strip prior llm / tenant.user blocks we manage; keep other keys.
vals = re.sub(r"(?ms)^llm:\n(?:[ \t]+.*\n)*", "", vals)
vals = re.sub(r"(?ms)^tenant:\n(?:[ \t]+.*\n)*", "", vals)
vals = vals.rstrip() + "\n"

vals += (
    f"tenant:\n"
    f"  user: {user}\n"
    f"llm:\n"
    f'  baseUrl: "{base}"\n'
    f'  model: "{model}"\n'
    f'  apiKey: ""\n'
    f"  existingSecret: opencode-llm\n"
)
helm["values"] = vals
app["spec"]["source"]["helm"] = helm

with open(outp, "w") as f:
    json.dump(app, f)
print("  helm values: tenant.user, llm.baseUrl, llm.model, llm.existingSecret=opencode-llm")
PY

oc apply -f "${TMP}.out"
rm -f "${TMP}.in" "${TMP}.out"

if [[ "${SKIP_SYNC:-0}" != "1" ]]; then
  echo "Syncing ${ARGO_APP}..."
  if command -v argocd >/dev/null 2>&1; then
    export ARGOCD_REPO_SERVER_NAME="${ARGOCD_REPO_SERVER_NAME:-openshift-gitops-repo-server}"
    # Prefer local chart when developing; fall back to cluster sync.
    if [[ -f "${ROOT}/automation/gitops/bootstrap-tenant/Chart.yaml" ]]; then
      # disable automated if present
      if oc get application "${ARGO_APP}" -n "${ARGO_NS}" -o jsonpath='{.spec.syncPolicy.automated}' 2>/dev/null | grep -q .; then
        oc patch application "${ARGO_APP}" -n "${ARGO_NS}" --type json \
          -p '[{"op":"remove","path":"/spec/syncPolicy/automated"}]' >/dev/null || true
      fi
      argocd --core app sync "${ARGO_APP}" -N "${ARGO_NS}" \
        --local "${ROOT}/automation/gitops/bootstrap-tenant" \
        --local-repo-root "${ROOT}" \
        --timeout 900 || oc annotate application "${ARGO_APP}" -n "${ARGO_NS}" \
          argocd.argoproj.io/refresh=hard --overwrite
    else
      oc annotate application "${ARGO_APP}" -n "${ARGO_NS}" \
        argocd.argoproj.io/refresh=hard --overwrite
    fi
  else
    oc annotate application "${ARGO_APP}" -n "${ARGO_NS}" \
      argocd.argoproj.io/refresh=hard --overwrite
  fi
fi

echo "Done. Secret opencode-llm in ${TENANT_NS} and ${DEVSPACES_NS}; Application uses llm.existingSecret."
