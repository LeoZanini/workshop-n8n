# watch-stack.ps1 — abre 3 terminais para monitorar o stack em tempo real
# Uso: .\scripts\watch-stack.ps1

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════╗"
Write-Host "║  👁️   n8n Stack Monitor                              ║"
Write-Host "╚══════════════════════════════════════════════════════╝"
Write-Host ""
Write-Host "  Abrindo 3 janelas de monitoramento:"
Write-Host "    [1] n8n Worker  — jobs sendo processados da fila"
Write-Host "    [2] Redis       — fila Bull em tempo real"
Write-Host "    [3] PostgreSQL  — contador de execucoes"
Write-Host ""

$root = Split-Path -Parent $PSScriptRoot
$tmp = [System.IO.Path]::GetTempPath()

# Janela 1: Worker logs
$f1 = Join-Path $tmp "n8n-watch-worker.ps1"
Set-Content $f1 -Encoding UTF8 -Value @"
Write-Host '=== n8n Worker - jobs da fila ===' -ForegroundColor Cyan
Write-Host 'Cada linha aqui = 1 execucao sendo processada' -ForegroundColor Gray
Write-Host ''
Set-Location '$root'
docker compose logs -f n8n-worker
"@
Start-Process powershell -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-File", $f1

# Janela 2: Redis fila
$f2 = Join-Path $tmp "n8n-watch-redis.ps1"
Set-Content $f2 -Encoding UTF8 -Value @"
Write-Host '=== Redis - fila Bull ===' -ForegroundColor Yellow
Write-Host 'Wait sobe quando o firehose dispara, cai quando o worker consome' -ForegroundColor Gray
Write-Host 'Ctrl+C para parar.' -ForegroundColor Gray
Write-Host ''
Set-Location '$root'
while (`$true) {
    `$d = docker exec workshop-redis redis-cli LLEN "bull:jobs:wait" 2>`$null
    `$a = docker exec workshop-redis redis-cli LLEN "bull:jobs:active" 2>`$null
    `$c = docker exec workshop-redis redis-cli GET "bull:jobs:id" 2>`$null
    `$ts = Get-Date -Format "HH:mm:ss"
    Write-Host "`$ts  |  Wait: `$d  |  Active: `$a  |  Total IDs: `$c" -ForegroundColor Yellow
    Start-Sleep -Seconds 1
}
"@
Start-Process powershell -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-File", $f2

# Janela 3: PostgreSQL execucoes
$f3 = Join-Path $tmp "n8n-watch-pg.ps1"
Set-Content $f3 -Encoding UTF8 -Value @"
Write-Host '=== PostgreSQL - execucoes por status ===' -ForegroundColor Green
Write-Host 'Ctrl+C para parar.' -ForegroundColor Gray
Write-Host ''
Set-Location '$root'
while (`$true) {
    `$ts = Get-Date -Format "HH:mm:ss"
    Write-Host ""
    Write-Host "--- `$ts ---" -ForegroundColor Green
    docker exec workshop-postgres psql -U workshop -d n8n -c "SELECT status, COUNT(*) as total FROM execution_entity GROUP BY status ORDER BY total DESC;" 2>`$null
    Start-Sleep -Seconds 2
}
"@
Start-Process powershell -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-File", $f3

Write-Host "  ✔ 3 janelas abertas." -ForegroundColor Green
Write-Host ""
Write-Host "  Proximo passo: ative o workflow Aula 03 em http://localhost:5678"
Write-Host "  Depois: node scripts/firehose.js http://localhost:5678/webhook/firehose 10000"
Write-Host ""
