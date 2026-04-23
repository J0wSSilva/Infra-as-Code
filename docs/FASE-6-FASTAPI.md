# Fase 6 — FastAPI: A API que Documenta Ela Mesma

**Por Você** | 📅 Abril 2026 | 🔧 FastAPI · Pydantic · JWT · SQS · pytest

---

## Por que FastAPI e não Flask?

Já usei Flask. É simples, funciona. Mas toda vez que eu precisava documentar a API, era trabalho manual — escrever o Swagger na mão, manter sincronizado com o código, torcer pra não desatualizar.

FastAPI gera o Swagger automaticamente dos type hints. Você escreve o código, a documentação aparece. Além disso, é async nativo — suporta milhares de conexões simultâneas sem bloquear. E Pydantic valida os dados de entrada com mensagens de erro claras, sem você escrever uma linha de validação.

---

## Estrutura do projeto

```
app/
├── main.py                    # Entrypoint: importa e expõe o app
├── Dockerfile                 # Multi-stage build
├── docker-compose.yml         # Dev local com todos os serviços
├── requirements.txt
└── trackflow/
    ├── app.py                 # Factory: cria e configura o FastAPI
    ├── core/config.py         # Settings via variáveis de ambiente
    ├── models/models.py       # SQLAlchemy: Vehicle, LocationEvent
    ├── schemas/schemas.py     # Pydantic: validação entrada/saída
    └── api/v1/endpoints/
        ├── auth.py            # JWT + OAuth2
        ├── vehicles.py        # CRUD de veículos
        ├── events.py          # Eventos GPS + publicação SQS
        ├── routes.py          # Cálculo de ETA
        └── health.py          # Liveness + readiness probes
```

---

## Passo 1 — Suba tudo com Docker Compose

```bash
cd ~/Infra-as-code/app
docker compose up -d
```

Isso sobe 4 serviços de uma vez:
- `api` — FastAPI na porta 8000
- `postgres` — PostgreSQL 15
- `redis` — Redis 7
- `ministack` — Emulador AWS na porta 4566

Acompanhe os logs:
```bash
docker compose logs -f api
```

Aguarda aparecer:
```
INFO:     Application startup complete.
INFO:     Uvicorn running on http://0.0.0.0:8000
```

---

## Passo 2 — Abra o Swagger e explore

Abre no navegador: **http://localhost:8000/docs**

Todos os endpoints documentados automaticamente. Pra testar:
1. Clique em `POST /api/v1/auth/token` → "Try it out"
2. Preencha `username: admin`, `password: trackflow123`
3. Execute — copie o `access_token`
4. Clique em "Authorize" (cadeado no topo) → cole o token
5. Agora todos os endpoints autenticados funcionam direto no Swagger

---

## Passo 3 — Teste via curl (pra mostrar no terminal)

```bash
# 1. Token JWT
TOKEN=$(curl -s -X POST http://localhost:8000/api/v1/auth/token \
  -d "username=admin&password=trackflow123" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

echo "Token: ${TOKEN:0:50}..."

# 2. Cadastrar veículo
VID=$(curl -s -X POST http://localhost:8000/api/v1/vehicles/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"plate":"ABC-1234","driver_name":"João Silva"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])")

echo "Veículo: $VID"

# 3. Registrar posição GPS
curl -s -X POST http://localhost:8000/api/v1/events/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"vehicle_id\":\"$VID\",\"latitude\":-23.5505,\"longitude\":-46.6333,\"speed_kmh\":60}" \
  | python3 -m json.tool

# 4. Última posição
curl -s "http://localhost:8000/api/v1/events/latest/$VID" \
  -H "Authorization: Bearer $TOKEN" | python3 -m json.tool

# 5. Métricas Prometheus
curl -s http://localhost:8000/metrics | grep http_requests_total | head -3
```

---

## Passo 4 — Rode os testes

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

pytest tests/ --cov=trackflow --cov-report=term-missing -v
```

```
19 passed in 28s
Total coverage: 94%
Required test coverage of 80% reached.
```

---

## Passo 5 — O Dockerfile multi-stage (por que importa)

```dockerfile
# Stage 1: tem gcc, pip cache, ferramentas de build
FROM python:3.12-slim AS builder
RUN pip install -r requirements.txt  # instala no /opt/venv

# Stage 2: imagem final MÍNIMA — só o venv, sem gcc
FROM python:3.12-slim AS runtime
COPY --from=builder /opt/venv /opt/venv
```

Resultado: ~150MB em vez de ~800MB. Sem ferramentas de compilação na imagem final, a superfície de ataque é menor. Em produção isso importa.

```bash
docker images trackflow-api
# trackflow-api   latest    148MB
```

---

## Passo 6 — Confirme a integração com SQS

Cada evento GPS publicado via `POST /api/v1/events/` vai pra fila SQS no MiniStack:

```bash
QUEUE_URL=$(aws sqs get-queue-url --queue-name trackflow-events-dev \
  --query QueueUrl --output text)

aws sqs receive-message \
  --queue-url $QUEUE_URL \
  --max-number-of-messages 5 \
  | python3 -m json.tool
```

---

## Pegadinha que encontrei aqui

O Swagger UI é uma SPA — o HTML não contém o título da API diretamente, ele é carregado via JavaScript. Então `curl /docs | grep "TrackFlow API"` não funciona. O jeito certo de validar é via `openapi.json`:

```bash
curl -s http://localhost:8000/openapi.json \
  | python3 -c "import sys,json; d=json.load(sys.stdin); assert d['info']['title']=='TrackFlow API'; print('Swagger OK')"
```

---

## ✅ Checkpoint

```bash
curl http://localhost:8000/health/live
# {"status":"ok","version":"1.0.0"}

curl -s http://localhost:8000/openapi.json \
  | python3 -c "import sys,json; d=json.load(sys.stdin); assert d['info']['title']=='TrackFlow API'; print('Swagger OK')"

curl -s http://localhost:8000/metrics | grep -q "http_requests_total" && echo "Metrics OK"

pytest tests/ -q
# 19 passed
```

---

**Próxima fase**: [Fase 7 — Observabilidade](./FASE-7-OBSERVABILIDADE.md)
