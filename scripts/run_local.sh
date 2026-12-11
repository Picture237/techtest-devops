#!/usr/bin/env bash
set -euo pipefail

export GIT_COMMIT="${GIT_COMMIT:-$(git rev-parse HEAD 2>/dev/null || echo local)}"

echo "Starting via docker compose (build happens in Docker), commit ${GIT_COMMIT}..."
docker compose up -d --build

echo "Running smoke test..."
EXPECTED_COMMIT="$GIT_COMMIT" ./scripts/smoke_test.sh

echo "Done. App is running on http://localhost:8080 (stop it with: docker compose down)"
