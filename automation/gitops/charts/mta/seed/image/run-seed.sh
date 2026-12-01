#!/bin/bash
set -euo pipefail
export PYTHONWARNINGS="ignore:Unverified HTTPS request"
export HOME=/tmp/seed-home
mkdir -p "$HOME"
TACKLE2_VERSION="${TACKLE2_VERSION:-release-0.8}"
WORK=/tmp/tackle-seed
rm -rf "$WORK"
mkdir -p "$WORK"

echo "Installing python deps..."
# ubi python image uses a venv that rejects --user installs
pip3 install --no-cache-dir --target=/tmp/pydeps -r /seed-scripts/pythonpackages.yml
export PYTHONPATH=/tmp/pydeps
export PATH="/tmp/pydeps/bin:${PATH}"

echo "Cloning konveyor/tackle2-hub@${TACKLE2_VERSION}..."
git clone --depth 1 --branch "${TACKLE2_VERSION}" https://github.com/konveyor/tackle2-hub.git "$WORK/tackle2-hub"

TOOL="$WORK/tackle2-hub/hack/tool"
cp /seed-scripts/tackle-config.yml "$TOOL/tackle-config.yml"
chmod +x "$TOOL/tackle"

# release-0.8 getHubToken ignores --no-auth and still POSTs /hub/auth/login.
# With feature_auth_required=false that endpoint 404s; patch to honor --no-auth.
python3 - <<'PY'
from pathlib import Path
p = Path("/tmp/tackle-seed/tackle2-hub/hack/tool/tackle")
text = p.read_text()
needle = "def getHubToken(host, username, password, token):\n"
patch = (
    "def getHubToken(host, username, password, token):\n"
    "    if args.noAuth:\n"
    "        print(\"Skipping Hub auth (--no-auth), using empty token.\")\n"
    "        return \"\"\n"
)
if needle not in text:
    raise SystemExit("getHubToken() not found; cannot patch tackle CLI")
if "Skipping Hub auth (--no-auth)" not in text:
    text = text.replace(needle, patch, 1)
    p.write_text(text)
print("patched getHubToken for --no-auth")
PY

# Overlay vendored inventory JSON from ConfigMap
rm -rf "$TOOL/tackle-data"
mkdir -p "$TOOL/tackle-data"
cp /seed-data/* "$TOOL/tackle-data/"

cd "$TOOL"
TACKLE2_SVC=${TACKLE2_SVC:-mta-ui}
sed -i "s/REPLACE_SVC/${TACKLE2_SVC}/g" ./tackle-config.yml
sed -i "s/REPLACE_USER/${TACKLE2_USER:-}/g" ./tackle-config.yml
sed -i "s/REPLACE_PASSWORD/${TACKLE2_PASSWORD:-}/g" ./tackle-config.yml

echo "Waiting for ${TACKLE2_SVC}:8080..."
until curl -fsI "http://${TACKLE2_SVC}:8080" >/dev/null 2>&1; do
  sleep 5
  echo "  ... waiting"
done

echo "Cleaning Tackle..."
until ./tackle --no-auth -w clean-all; do
  echo "  clean failed, retrying..."
  sleep 5
done

echo "Importing seed data..."
until ./tackle --no-auth -w -i import; do
  echo "  import failed, retrying..."
  sleep 5
done

echo "Tackle seed complete."
