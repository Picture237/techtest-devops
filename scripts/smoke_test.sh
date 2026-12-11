#!/usr/bin/env bash
# Integration smoke test against a running instance.
# Usage: ./scripts/smoke_test.sh [BASE_URL]
#   BASE_URL         default http://localhost:8080
#   EXPECTED_COMMIT  optional: also check that /actuator/info reports this commit
set -euo pipefail

BASE_URL="${1:-http://localhost:8080}"
BASE_URL="${BASE_URL%/actuator/health}"   # still accepts the full health URL like before
MAX_RETRIES="${MAX_RETRIES:-30}"
SLEEP_SECONDS="${SLEEP_SECONDS:-2}"

echo "Smoke test: waiting for $BASE_URL/actuator/health"

healthy=false
for i in $(seq 1 "$MAX_RETRIES"); do
  if curl -fsS "$BASE_URL/actuator/health" 2>/dev/null | grep -q '"status":"UP"'; then
    healthy=true
    echo "OK: service is UP"
    break
  fi
  echo "Not ready yet ($i/$MAX_RETRIES). Sleeping ${SLEEP_SECONDS}s..."
  sleep "$SLEEP_SECONDS"
done

if [ "$healthy" != true ]; then
  echo "FAIL: service never became healthy"
  exit 1
fi

# Functional check: the business endpoint answers, not just the health probe.
if ! curl -fsS "$BASE_URL/hello" | grep -q '"message":"hello"'; then
  echo "FAIL: /hello did not return the expected payload"
  exit 1
fi
echo "OK: /hello answers"

# Traceability check: the running instance is the commit we think we are testing.
if [ -n "${EXPECTED_COMMIT:-}" ]; then
  info="$(curl -fsS "$BASE_URL/actuator/info")"
  if ! grep -q "\"commit\":\"${EXPECTED_COMMIT}\"" <<<"$info"; then
    echo "FAIL: /actuator/info does not report commit ${EXPECTED_COMMIT}: $info"
    exit 1
  fi
  echo "OK: running commit is ${EXPECTED_COMMIT}"
fi

echo "Smoke test passed"
