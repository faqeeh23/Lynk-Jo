#!/usr/bin/env bash
# تشغيله على الـ VPS من جذر التطبيق (حيث docker-compose.yml)
# مثال: cd /root/waynoh-app && bash scripts/vps-rebuild-api.sh
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
if [[ ! -f docker-compose.yml ]]; then
  echo "docker-compose.yml not found in $ROOT" >&2
  exit 1
fi
docker-compose build --no-cache api
docker-compose up -d api
curl -s -o /dev/null -w "health HTTP %{http_code}\n" http://127.0.0.1:8000/health || true
docker-compose ps api
