#!/usr/bin/env bash
# Met à jour storj-dashboard sur le serveur : git pull, droits, conteneur recréé, test HTTP.
# Usage (depuis n'importe où) : /opt/stacks/storj-dashboard/tools/update.sh
set -euo pipefail

cd "$(dirname "$0")/.."
PORT="$(grep -E '^DASHBOARD_PORT=' .env 2>/dev/null | cut -d= -f2 || true)"
PORT="${PORT:-8099}"

echo "==> git pull"
before="$(git rev-parse --short HEAD)"
git pull --ff-only
after="$(git rev-parse --short HEAD)"
[ "$before" = "$after" ] && echo "    déjà à jour ($after)" || git log --oneline "$before..$after"

echo "==> Droits (sinon nginx renvoie une 500)"
find . -path ./.git -prune -o -type d -exec chmod 755 {} +
find . -path ./.git -prune -o -type f -exec chmod 644 {} +
chmod 755 tools/update.sh

echo "==> Conteneur"
docker compose up -d --force-recreate

echo "==> Test"
sleep 2
code="$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT/" || true)"
if [ "$code" = "200" ]; then
  echo "OK : http://$(hostname -I | awk '{print $1}'):$PORT ($after)"
else
  echo "Échec : HTTP $code" >&2
  docker logs storj-dashboard --tail 20 >&2
  exit 1
fi
