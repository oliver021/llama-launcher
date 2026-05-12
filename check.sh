#!/usr/bin/env bash
# Run ShellCheck via Docker — no local ShellCheck install required.
# Usage: ./check.sh [--strict]

set -euo pipefail

SCRIPT="llama-launcher.sh"
IMAGE="koalaman/shellcheck:stable"

if ! command -v docker &>/dev/null; then
  echo "Error: Docker is not installed or not on PATH."
  echo "Install Docker from https://docs.docker.com/get-docker/ and try again."
  exit 1
fi

if ! docker info &>/dev/null 2>&1; then
  echo "Error: Docker daemon is not running. Start Docker Desktop and try again."
  exit 1
fi

EXTRA_ARGS=()
if [[ "${1:-}" == "--strict" ]]; then
  EXTRA_ARGS=(--severity=style --enable=all)
  echo "Running ShellCheck in strict mode (style + all optional checks)..."
else
  echo "Running ShellCheck (default severity)..."
  echo "Tip: run './check.sh --strict' for style and optional checks too."
fi

echo

docker run --rm \
  -v "$(pwd):/mnt" \
  "${IMAGE}" \
  "${EXTRA_ARGS[@]}" \
  "/mnt/${SCRIPT}"

echo "✓ ShellCheck passed — no issues found."
