# watch-stack.ps1 — abre 3 terminais para monitorar o stack em tempo real
# Uso: .\scripts\watch-stack.ps1
# Rode ANTES de disparar o firehose para ver tudo acontecendo ao vivo.

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════╗"
Write-Host "║  👁️   n8n Stack Monitor                              ║"
Write-Host "╚══════════════════════════════════════════════════════╝"
Write-Host ""
Write-Host "  Abrindo 3 janelas de monitoramento:"
Write-Host "    [1] n8n Worker  — jobs sendo processados da fila"
Write-Host "    [2] Redis       — fila Bull em tempo real"
Write-Host "    [3] PostgreSQL  — contador de execuções"
Write-Host ""

# Detecta se estamos rodando dentro do repo
$root = Split-Path -Parent $PSScriptRoot

# ─── Janela 1: Worker logs ────────────────────────────────────────────────────
$workerCmd = @"
Write-Host '=== n8n Worker — processando jobs da fila ===' -ForegroundColor Cyan
Write-Host 'Cada linha aqui = 1 execucao sendo processada pelo worker' -ForegroundColor Gray
Write-Host ''
Set-Location '$root'
docker compose logs -f n8n-worker
"@
Start-Process powershell -ArgumentList "-NoExit", "-Command", $workerCmd

# ─── Janela 2: Redis fila ─────────────────────────────────────────────────────
$redisCmd = @"
Write-Host '=== Redis — profundidade da fila Bull (bull:0:wait) ===' -ForegroundColor Yellow
Write-Host 'Numero sobe quando o firehose dispara, cai quando o worker consome' -ForegroundColor Gray
Write-Host 'Atualiza a cada 1s. Ctrl+C para parar.' -ForegroundColor Gray
Write-Host ''
Set-Location '$root'
while (`$true) {
    `$depth = docker exec workshop-redis redis-cli LLEN 'bull:0:wait' 2>`$null
    `$active = docker exec workshop-redis redis-cli ZCARD 'bull:0:active' 2>`$null
    `$done = docker exec workshop-redis redis-cli ZCARD 'bull:0:completed' 2>`$null
    `$ts = Get-Date -Format 'HH:mm:ss'
    Write-Host "`$ts  |  Aguardando: `$depth  |  Ativos: `$active  |  Finalizados: `$done" -ForegroundColor Yellow
    Start-Sleep -Seconds 1
}
"@
Start-Process powershell -ArgumentList "-NoExit", "-Command", $redisCmd

# ─── Janela 3: PostgreSQL execuções ──────────────────────────────────────────
$pgCmd = @"
Write-Host '=== PostgreSQL — contagem de execucoes por status ===' -ForegroundColor Green
Write-Host 'Atualiza a cada 2s. Ctrl+C para parar.' -ForegroundColor Gray
Write-Host ''
Set-Location '$root'
while (`$true) {
    `$ts = Get-Date -Format 'HH:mm:ss'
    Write-Host "`n--- `$ts ---" -ForegroundColor Green
    docker exec workshop-postgres psql -U workshop -d n8n -c ``
        'SELECT status, COUNT(*) as total FROM execution_entity GROUP BY status ORDER BY total DESC;' ``
        2>`$null
    Start-Sleep -Seconds 2
}
"@
Start-Process powershell -ArgumentList "-NoExit", "-Command", $pgCmd

Write-Host "  ✔ 3 janelas abertas." -ForegroundColor Green
Write-Host ""
Write-Host "  Próximo passo: importe e ative o workflow 'Aula 03' no n8n:"
Write-Host "    http://localhost:5678"
Write-Host ""
Write-Host "  Depois dispare o firehose:"
Write-Host "    node scripts/firehose.js http://localhost:5678/webhook/firehose 10000"
Write-Host ""
