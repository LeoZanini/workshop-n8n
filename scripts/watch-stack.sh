#!/usr/bin/env bash
# watch-stack.sh — monitora o stack ao vivo no Linux / macOS
# Uso: bash scripts/watch-stack.sh
#
# Se tmux estiver disponível abre tudo num layout de 3 painéis.
# Caso contrário imprime os comandos para copiar em terminais separados.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║  👁️   n8n Stack Monitor                              ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""

# ─── Com tmux ────────────────────────────────────────────────────────────────
if command -v tmux &>/dev/null; then
  SESSION="n8n-watch"

  # mata sessão anterior se existir
  tmux kill-session -t "$SESSION" 2>/dev/null || true

  # cria sessão com painel 1: worker logs
  tmux new-session -d -s "$SESSION" -x 220 -y 50 \
    -e ROOT="$ROOT" \
    "cd '$ROOT' && echo '=== n8n Worker ===' && docker compose logs -f n8n-worker"

  # painel 2: Redis queue depth
  tmux split-window -h -t "$SESSION" \
    "cd '$ROOT'
     echo '=== Redis — fila Bull ==='
     echo 'Aguardando | Ativos | Finalizados  (atualiza 1s)'
     echo ''
     while true; do
       depth=\$(docker exec workshop-redis redis-cli LLEN 'bull:0:wait' 2>/dev/null)
       active=\$(docker exec workshop-redis redis-cli ZCARD 'bull:0:active' 2>/dev/null)
       done=\$(docker exec workshop-redis redis-cli ZCARD 'bull:0:completed' 2>/dev/null)
       printf '\r\033[33m%s  |  Aguardando: %-6s  Ativos: %-6s  Finalizados: %-8s\033[0m' \"\$(date +%H:%M:%S)\" \"\$depth\" \"\$active\" \"\$done\"
       sleep 1
     done"

  # painel 3: Postgres execuções
  tmux split-window -v -t "$SESSION" \
    "cd '$ROOT'
     echo '=== PostgreSQL — execuções por status ==='
     while true; do
       echo -e \"\n--- \$(date +%H:%M:%S) ---\"
       docker exec workshop-postgres psql -U workshop -d n8n \
         -c 'SELECT status, COUNT(*) as total FROM execution_entity GROUP BY status ORDER BY total DESC;' 2>/dev/null
       sleep 2
     done"

  # layout: worker à esquerda (largo), redis + postgres empilhados à direita
  tmux select-pane -t "$SESSION":0.0
  tmux resize-pane -t "$SESSION":0.0 -x 110

  echo "  tmux detectado — abrindo sessão '$SESSION'..."
  echo ""
  echo "  Próximo passo:"
  echo "    1. Importe e ative 'Aula 03' em http://localhost:5678"
  echo "    2. Em outro terminal: node scripts/firehose.js http://localhost:5678/webhook/firehose 10000"
  echo ""

  tmux attach-session -t "$SESSION"
  exit 0
fi

# ─── Sem tmux — imprime comandos ─────────────────────────────────────────────
echo "  tmux não encontrado. Abra 3 terminais e rode um comando em cada:"
echo ""
echo "  ┌─ Terminal 1 — Worker logs ──────────────────────────────────────────┐"
echo "  │  cd '$ROOT'"
echo "  │  docker compose logs -f n8n-worker"
echo "  └─────────────────────────────────────────────────────────────────────┘"
echo ""
echo "  ┌─ Terminal 2 — Redis fila ───────────────────────────────────────────┐"
echo "  │  while true; do"
echo "  │    printf \"\r\$(date +%H:%M:%S)  Aguardando: \$(docker exec workshop-redis redis-cli LLEN 'bull:0:wait')  Ativos: \$(docker exec workshop-redis redis-cli ZCARD 'bull:0:active')  Feitos: \$(docker exec workshop-redis redis-cli ZCARD 'bull:0:completed')\""
echo "  │    sleep 1"
echo "  │  done"
echo "  └─────────────────────────────────────────────────────────────────────┘"
echo ""
echo "  ┌─ Terminal 3 — PostgreSQL execuções ────────────────────────────────┐"
echo "  │  while true; do"
echo "  │    echo \"--- \$(date +%H:%M:%S) ---\""
echo "  │    docker exec workshop-postgres psql -U workshop -d n8n \\"
echo "  │      -c 'SELECT status, COUNT(*) FROM execution_entity GROUP BY 1;'"
echo "  │    sleep 2"
echo "  │  done"
echo "  └─────────────────────────────────────────────────────────────────────┘"
echo ""
echo "  Depois, no 4o terminal:"
echo "    node scripts/firehose.js http://localhost:5678/webhook/firehose 10000"
echo ""
echo "  Dica: instale tmux para abrir tudo automaticamente:"
echo "    Ubuntu/Debian:  sudo apt install tmux"
echo "    macOS:          brew install tmux"
echo ""
