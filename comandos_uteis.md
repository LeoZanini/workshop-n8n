LIMPAR BANCO E REDIS
    # Redis: zera o DB 0 (fila do n8n)
    docker exec workshop-redis redis-cli -n 0 FLUSHDB
    # Postgres: zera só a tabela de execuções
    docker exec workshop-postgres psql -U workshop -d n8n -c "TRUNCATE execution_entity RESTART IDENTITY CASCADE;"

Alterar número de workers N8N N=3
    docker compose up -d --scale n8n-worker=3

Alterar Concorência dos workers:
    command: worker --concurrency=20
    docker compose up -d --scale n8n-worker=3

Teste de backend:
    node scripts/firehose.js http://localhost:5678/webhook/firehose 10000 100

Configurando a CRED EVO no n8n:
    http://evolution-api:8080
    AUTHENTICATION_API_KEY=workshop-evolution-key