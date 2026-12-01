#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
TOOL="${CONTAINER_TOOL:-podman}"
REGISTRY="${IMAGE_REGISTRY:-quay.io}"
ORG="${IMAGE_ORG:-example}"
TAG="${IMAGE_TAG:-0.1.0}"
RGCTL_VERSION="${RGCTL_VERSION:-0.4.24}"
BASE_IMAGE="${MIGIQ_AGENT_BASE_IMAGE:-quay.io/konveyor/agent-java:latest}"
# Empty = native podman-machine arch (good for local smoke on Apple Silicon).
# Set MIGIQ_AGENT_PLATFORM=linux/amd64 for OCP/CI builds on an amd64 builder.
PLATFORM="${MIGIQ_AGENT_PLATFORM:-}"
PUSH=0
SKILLS_ONLY=0

for arg in "$@"; do
  case "$arg" in
    --push) PUSH=1 ;;
    --skills-only) SKILLS_ONLY=1 ;;
    --amd64) PLATFORM=linux/amd64 ;;
    *) echo "Unknown arg: $arg (supported: --push --skills-only --amd64)" >&2; exit 2 ;;
  esac
done

SKILLS_IMG="${REGISTRY}/${ORG}/migiq-skills:${TAG}"
AGENT_IMG="${REGISTRY}/${ORG}/migiq-agent:${TAG}"

echo "==> Building $SKILLS_IMG"
"$TOOL" build -t "$SKILLS_IMG" -f "$ROOT/migiq-skills/Containerfile" "$ROOT/migiq-skills"

if [[ "$SKILLS_ONLY" -eq 0 ]]; then
  echo "==> Building $AGENT_IMG (compiles rgctl v${RGCTL_VERSION}; platform=${PLATFORM:-native})"
  build_args=(
    build
    --build-arg "BASE_IMAGE=${BASE_IMAGE}"
    --build-arg "RGCTL_VERSION=${RGCTL_VERSION}"
    -t "$AGENT_IMG"
    -f "$ROOT/migiq-agent/Containerfile"
    "$ROOT/migiq-agent"
  )
  if [[ -n "$PLATFORM" ]]; then
    build_args=(build --platform "$PLATFORM" "${build_args[@]:1}")
  fi
  "$TOOL" "${build_args[@]}"

  echo "==> Verifying rgctl in agent image"
  run_args=(run --rm --entrypoint rgctl)
  if [[ -n "$PLATFORM" ]]; then
    run_args+=(--platform "$PLATFORM")
  fi
  "$TOOL" "${run_args[@]}" "$AGENT_IMG" --version
fi

if [[ "$PUSH" -eq 1 ]]; then
  echo "==> Pushing images"
  "$TOOL" push "$SKILLS_IMG"
  if [[ "$SKILLS_ONLY" -eq 0 ]]; then
    "$TOOL" push "$AGENT_IMG"
  fi
fi

echo "Built:"
echo "  $SKILLS_IMG"
[[ "$SKILLS_ONLY" -eq 0 ]] && echo "  $AGENT_IMG"
