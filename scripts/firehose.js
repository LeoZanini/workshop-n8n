#!/usr/bin/env node
/**
 * firehose.js — dispara N requisições HTTP num webhook do n8n
 *
 * Uso:
 *   node scripts/firehose.js <WEBHOOK_URL> [TOTAL] [CONCURRENCY]
 *
 * Exemplos:
 *   node scripts/firehose.js http://localhost:5678/webhook/firehose
 *   node scripts/firehose.js http://localhost:5678/webhook/firehose 10000
 *   node scripts/firehose.js http://localhost:5678/webhook/firehose 10000 100
 *
 * Sem dependências externas — Node.js puro.
 */

const http  = require('http');
const https = require('https');
const { URL } = require('url');

// ─── Parâmetros ───────────────────────────────────────────────────────────────
const WEBHOOK_URL  = process.argv[2];
const TOTAL        = parseInt(process.argv[3] ?? '10000', 10);
const CONCURRENCY  = parseInt(process.argv[4] ?? '50',    10);

if (!WEBHOOK_URL) {
  console.error('\nUso: node scripts/firehose.js <WEBHOOK_URL> [TOTAL] [CONCURRENCY]');
  console.error('Ex:  node scripts/firehose.js http://localhost:5678/webhook/firehose 10000 50\n');
  process.exit(1);
}

let url;
try { url = new URL(WEBHOOK_URL); }
catch { console.error('URL inválida:', WEBHOOK_URL); process.exit(1); }

const transport = url.protocol === 'https:' ? https : http;

// ─── Contadores ───────────────────────────────────────────────────────────────
let sent      = 0;
let completed = 0;
let errors    = 0;
const latencies = [];
const startTime = Date.now();

// ─── Função de requisição ─────────────────────────────────────────────────────
function request(i) {
  return new Promise((resolve) => {
    const body = JSON.stringify({ seq: i, ts: Date.now() });
    const t0   = Date.now();

    const options = {
      hostname: url.hostname,
      port:     url.port || (url.protocol === 'https:' ? 443 : 80),
      path:     url.pathname + url.search,
      method:   'POST',
      headers:  {
        'Content-Type':   'application/json',
        'Content-Length': Buffer.byteLength(body),
      },
      timeout: 30000,
    };

    const req = transport.request(options, (res) => {
      res.on('data', () => {});
      res.on('end', () => {
        latencies.push(Date.now() - t0);
        if (res.statusCode >= 400) errors++;
        resolve();
      });
    });

    req.on('error', () => { errors++; resolve(); });
    req.on('timeout', () => { errors++; req.destroy(); resolve(); });
    req.write(body);
    req.end();
  });
}

// ─── Barra de progresso ───────────────────────────────────────────────────────
function progress() {
  const pct     = ((completed / TOTAL) * 100).toFixed(1);
  const elapsed = ((Date.now() - startTime) / 1000).toFixed(1);
  const rps     = completed > 0 ? (completed / ((Date.now() - startTime) / 1000)).toFixed(0) : 0;
  const bar     = '█'.repeat(Math.floor(pct / 5)).padEnd(20, '░');
  process.stdout.write(
    `\r  [${bar}] ${pct}%  ${completed}/${TOTAL}  ${rps} req/s  ${elapsed}s  erros: ${errors}  `
  );
}

// ─── Percentil ────────────────────────────────────────────────────────────────
function percentile(sorted, p) {
  const idx = Math.ceil((p / 100) * sorted.length) - 1;
  return sorted[Math.max(0, idx)];
}

// ─── Loop principal ───────────────────────────────────────────────────────────
async function run() {
  console.log('\n╔══════════════════════════════════════════════════════╗');
  console.log('║  🔥  n8n Firehose                                    ║');
  console.log('╚══════════════════════════════════════════════════════╝');
  console.log(`  URL:         ${WEBHOOK_URL}`);
  console.log(`  Total:       ${TOTAL.toLocaleString()} requests`);
  console.log(`  Concurrency: ${CONCURRENCY} requests simultâneos`);
  console.log('');
  console.log('  Dica: abra outro terminal e rode:');
  console.log('    docker compose logs -f n8n-worker');
  console.log('');
  console.log('  Iniciando em 2 segundos... (Ctrl+C para cancelar)');
  await new Promise(r => setTimeout(r, 2000));
  console.log('');

  const progressInterval = setInterval(progress, 250);

  // pool de concorrência
  const pool = new Array(CONCURRENCY).fill(null);
  let next = 1;

  await Promise.all(pool.map(async () => {
    while (true) {
      const i = next++;
      if (i > TOTAL) break;
      sent++;
      await request(i);
      completed++;
    }
  }));

  clearInterval(progressInterval);
  progress();
  console.log('\n');

  // ─── Relatório final ──────────────────────────────────────────────────────
  const elapsed = (Date.now() - startTime) / 1000;
  const rps     = (completed / elapsed).toFixed(1);
  const sorted  = [...latencies].sort((a, b) => a - b);
  const p50     = percentile(sorted, 50);
  const p95     = percentile(sorted, 95);
  const p99     = percentile(sorted, 99);
  const avg     = sorted.length ? (sorted.reduce((a, b) => a + b, 0) / sorted.length).toFixed(0) : 0;

  console.log('╔══════════════════════════════════════════════════════╗');
  console.log('║  📊  Relatório                                       ║');
  console.log('╚══════════════════════════════════════════════════════╝');
  console.log(`  Total enviado:   ${completed.toLocaleString()} requests`);
  console.log(`  Erros:           ${errors} (${((errors / completed) * 100).toFixed(2)}%)`);
  console.log(`  Tempo total:     ${elapsed.toFixed(2)}s`);
  console.log(`  Throughput:      ${rps} req/s`);
  console.log('');
  console.log('  Latência (tempo até resposta):');
  console.log(`    Média:  ${avg}ms`);
  console.log(`    p50:    ${p50}ms`);
  console.log(`    p95:    ${p95}ms`);
  console.log(`    p99:    ${p99}ms`);
  console.log('');
  console.log('  Agora verifique:');
  console.log('    docker compose logs --tail=5 n8n-worker');
  console.log('    docker exec -it workshop-postgres psql -U workshop -d n8n \\');
  console.log('      -c "SELECT status, COUNT(*) FROM execution_entity GROUP BY 1;"');
  console.log('');
}

run().catch(err => { console.error(err); process.exit(1); });
