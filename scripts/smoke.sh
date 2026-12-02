#!/usr/bin/env bash
# Smoke test after a deploy: every URL in the sitemap must answer 200, an unknown path 404.
# Usage: scripts/smoke.sh https://www.example.com
set -uo pipefail

base="${1:?usage: smoke.sh <base url>}"
base="${base%/}"
failed=0

# Retries absorb a short network hiccup on the runner, not a broken page.
status() {
  curl --silent --output /dev/null --write-out '%{http_code}' \
    --max-time 20 --retry 3 --retry-delay 5 --retry-all-errors "$1"
}

check() { # url, expected code
  local code
  code=$(status "$1")
  if [[ "$code" == "$2" ]]; then
    echo "ok   $code $1"
  else
    echo "FAIL $code $1 (expected $2)"
    failed=1
  fi
}

if ! sitemap=$(curl --silent --fail --max-time 20 --retry 3 --retry-delay 5 --retry-all-errors "$base/sitemap.xml"); then
  echo "FAIL $base/sitemap.xml could not be fetched"
  exit 1
fi

urls=$(grep -o '<loc>[^<]*</loc>' <<< "$sitemap" | sed -e 's/<loc>//' -e 's/<\/loc>//')
if [[ -z "$urls" ]]; then
  echo "FAIL $base/sitemap.xml lists no URLs"
  exit 1
fi

while read -r url; do
  check "$url" 200
done <<< "$urls"

check "$base/smoke-test-missing-$RANDOM$RANDOM" 404

exit "$failed"
