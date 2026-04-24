# Workshop n8n

Ambiente local do n8n para o workshop. Basta ter o Docker instalado e seguir os passos abaixo.

```bash
git clone https://github.com/LeoZanini/workshop-n8n.git
cd workshop-n8n
cp .env.example .env
docker compose up -d
# Acesse http://localhost:5678
```

---

## Pré-requisitos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) instalado e em execução (disponível para Windows, macOS e Linux)

---

## Como subir o ambiente

### 1. Clone o repositório

```bash
git clone https://github.com/LeoZanini/workshop-n8n.git
cd workshop-n8n
```

### 2. Crie o arquivo de variáveis de ambiente

```bash
cp .env.example .env
```

> O `.env.example` já tem todos os valores preenchidos para o workshop. Após copiar, não é necessário alterar nada.

### 3. Suba o container

```bash
docker compose up -d
```

O Docker vai baixar a imagem do n8n na primeira execução (pode demorar alguns minutos dependendo da conexão).

### 4. Acesse o n8n

Abra o navegador e acesse:

```
http://localhost:5678
```

Na primeira vez, o n8n vai pedir para criar uma conta de administrador local. Preencha com qualquer e-mail e senha — esses dados ficam apenas na sua máquina.

---

## Comandos úteis

| Ação | Comando |
|---|---|
| Subir o container | `docker compose up -d` |
| Parar o container | `docker compose down` |
| Ver logs em tempo real | `docker compose logs -f` |
| Reiniciar o container | `docker compose restart` |
| Atualizar o n8n | `docker compose pull && docker compose up -d` |

---

## Persistência de dados

Os seus workflows, credenciais e configurações são armazenados em um volume Docker chamado `n8n_data`. Eles **não são apagados** quando você roda `docker compose down`. Para apagar tudo e começar do zero:

```bash
docker compose down -v
```

> ⚠️ O flag `-v` apaga o volume. Use com cuidado.

---

## Versão do n8n

Este workshop usa a versão **2.17.7** (stable). Isso garante que todos tenham o mesmo ambiente durante as aulas.

---

## Workflows do workshop

A pasta [`workflows/`](./workflows/) contém os fluxos prontos de cada aula em formato `.json`.

### Como importar um workflow no n8n

1. Abra o n8n em `http://localhost:5678`
2. Menu superior direito → **Import from file**
3. Selecione o `.json` da aula desejada
4. O workflow já vai aparecer com sticky notes explicando o conteúdo

### Estrutura

```
workflows/
  aula-01-hello-world.json     ← primeiro workflow, só pra testar
  aula-02-http-request.json    ← chamando uma API externa
```
