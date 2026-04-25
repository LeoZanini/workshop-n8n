#!/usr/bin/env bash
# watch-stack.sh — monitora o stack ao vivo
# Uso: bash scripts/watch-stack.sh

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

trap 'kill $(jobs -p) 2>/dev/null; exit 0' INT TERM

# tags coloridas
W=$'\033[1;31m[ WORKER  ]\033[0m'
R=$'\033[1;33m[ REDIS   ]\033[0m'
G=$'\033[1;32m[ POSTGRES]\033[0m'

echo ""
echo "  👁️  n8n Stack Monitor — Ctrl+C para sair"
echo ""

# worker — só erros e warnings (counts já estão no redis/postgres)
while true; do
  stdbuf -oL docker compose logs -f --no-color --tail 5 n8n-worker n8n 2>/dev/null \
    | grep -iE --line-buffered 'error|warn|fatal|unhandled|crash|exception' \
    | while IFS= read -r line; do
        printf "%s %s\n" "$W" "$line"
      done
  sleep 1
done &

# redis — poll a cada 2s
while true; do
  depth=$(docker exec workshop-redis redis-cli LLEN 'bull:jobs:wait'   2>/dev/null || echo '?')
  active=$(docker exec workshop-redis redis-cli LLEN 'bull:jobs:active' 2>/dev/null || echo '?')
  total=$(docker exec workshop-redis  redis-cli GET  'bull:jobs:id'     2>/dev/null || echo '?')
  printf "%s Aguardando: \033[1;33m%-5s\033[0m  Ativos: \033[1;33m%-5s\033[0m  Total criados: \033[1;33m%s\033[0m\n" \
    "$R" "$depth" "$active" "$total"
  sleep 2
done &

# postgres — poll a cada 2s
while true; do
  pg=$(docker exec workshop-postgres psql -U workshop -d n8n -t -A -F'|' \
    -c 'SELECT status, COUNT(*) FROM execution_entity GROUP BY status ORDER BY status;' 2>/dev/null \
    | awk -F'|' 'NF==2 {printf "%s: \033[1;32m%s\033[0m  ", $1, $2}')
  [[ -z "$pg" ]] && pg="(sem dados)"
  printf "%s %s\n" "$G" "$pg"
  sleep 2
done &

wait
