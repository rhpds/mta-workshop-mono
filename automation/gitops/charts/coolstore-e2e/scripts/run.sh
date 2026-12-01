#!/bin/bash
set -euo pipefail
HUB="http://${HUB_SERVICE}.${NAMESPACE}.svc:8080/hub"
TOKEN="$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)"
CACERT="/var/run/secrets/kubernetes.io/serviceaccount/ca.crt"
API="https://kubernetes.default.svc"

echo "Waiting for Hub ${HUB}..."
until curl -fsS "${HUB}/applications" >/dev/null 2>&1; do
  sleep 5
  echo "  ... waiting"
done

APP_ID="$(curl -fsS "${HUB}/applications" | python3 -c "
import json,sys,os
apps=json.load(sys.stdin)
name=os.environ['APP_NAME']
print(next((str(a['id']) for a in apps if a.get('name')==name), ''))
")"

if [ -z "${APP_ID}" ]; then
  echo "Creating Hub application ${APP_NAME}..."
  APP_ID="$(curl -fsS -X POST "${HUB}/applications" \
    -H 'content-type: application/json' \
    -d "{\"name\":\"${APP_NAME}\",\"repository\":{\"kind\":\"git\",\"url\":\"${REPO_URL}\",\"branch\":\"${REPO_BRANCH}\"}}" \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
fi
echo "APP_ID=${APP_ID}"
export APP_ID

echo "Deleting previous AgentWorkflowRun ${WORKFLOW_RUN} if present..."
curl -fsS -X DELETE \
  --cacert "${CACERT}" -H "Authorization: Bearer ${TOKEN}" \
  "${API}/apis/konveyor.io/v1alpha1/namespaces/${NAMESPACE}/agentworkflowruns/${WORKFLOW_RUN}" \
  >/dev/null 2>&1 || true

echo "Creating AgentWorkflowRun ${WORKFLOW_RUN}..."
python3 - <<PY | curl -fsS -X POST \
  --cacert "${CACERT}" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "Content-Type: application/json" \
  "${API}/apis/konveyor.io/v1alpha1/namespaces/${NAMESPACE}/agentworkflowruns" \
  -d @-
import json, os
print(json.dumps({
  "apiVersion": "konveyor.io/v1alpha1",
  "kind": "AgentWorkflowRun",
  "metadata": {"name": os.environ["WORKFLOW_RUN"], "namespace": os.environ["NAMESPACE"]},
  "spec": {
    "workflowRef": os.environ["WORKFLOW_NAME"],
    "gateway": os.environ["GATEWAY_NAME"],
    "env": [
      {"name": "HUB_BASE_URL", "value": f"http://{os.environ['HUB_SERVICE']}.{os.environ['NAMESPACE']}.svc:8080"},
      {"name": "APP_ID", "value": os.environ["APP_ID"]},
      {"name": "TARGET_BRANCH", "value": os.environ["TARGET_BRANCH"]},
    ],
  },
}))
PY
echo "AgentWorkflowRun ${WORKFLOW_RUN} created."
