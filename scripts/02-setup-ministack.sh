#!/usr/bin/env bash
# =============================================================================
# TrackFlow — Setup MiniStack (Emulador AWS local)
# MiniStack roda na porta 4566 e emula 40+ serviços AWS gratuitamente
# Equivalências: S3, EC2, RDS (PostgreSQL real!), ElastiCache (Redis real!),
#                SQS, SNS, Lambda, IAM, VPC, ECS, EKS, CloudWatch, etc.
# =============================================================================
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
log()  { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

MINISTACK_PORT=4566
MINISTACK_DATA="$HOME/.ministack-data"

# --- Verificar Docker ---
if ! docker info &>/dev/null; then
  echo "Docker não está rodando. Inicie o Docker e tente novamente."
  echo "  sudo service docker start"
  exit 1
fi

# --- Criar diretório de dados persistentes ---
mkdir -p "$MINISTACK_DATA"/{s3,state}

# --- Parar instância anterior se existir ---
if docker ps -q --filter "name=trackflow-ministack" | grep -q .; then
  log "Parando instância anterior do MiniStack..."
  docker stop trackflow-ministack && docker rm trackflow-ministack
fi

# --- Subir MiniStack ---
log "Iniciando MiniStack na porta ${MINISTACK_PORT}..."
docker run -d \
  --name trackflow-ministack \
  --restart unless-stopped \
  -p "${MINISTACK_PORT}:4566" \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "${MINISTACK_DATA}/s3:/tmp/ministack-data/s3" \
  -v "${MINISTACK_DATA}/state:/tmp/ministack-state" \
  -e MINISTACK_REGION=us-east-1 \
  -e MINISTACK_ACCOUNT_ID=000000000000 \
  -e S3_PERSIST=1 \
  -e PERSIST_STATE=1 \
  -e LOG_LEVEL=INFO \
  ministackorg/ministack:latest

# --- Aguardar MiniStack ficar pronto ---
log "Aguardando MiniStack ficar pronto..."
for i in $(seq 1 30); do
  if curl -sf "http://localhost:${MINISTACK_PORT}/_ministack/health" &>/dev/null; then
    log "MiniStack pronto!"
    break
  fi
  sleep 2
  [[ $i -eq 30 ]] && { echo "Timeout aguardando MiniStack"; exit 1; }
done

# --- Configurar AWS CLI para apontar para o MiniStack ---
log "Configurando AWS CLI para usar MiniStack..."
mkdir -p ~/.aws

cat > ~/.aws/credentials <<'EOF'
[default]
aws_access_key_id = test
aws_secret_access_key = test

[ministack]
aws_access_key_id = test
aws_secret_access_key = test
EOF

cat > ~/.aws/config <<EOF
[default]
region = us-east-1
output = json

[profile ministack]
region = us-east-1
output = json
endpoint_url = http://localhost:${MINISTACK_PORT}
EOF

# Variável de ambiente para não precisar passar --endpoint-url em todo comando
export AWS_ENDPOINT_URL="http://localhost:${MINISTACK_PORT}"
echo "export AWS_ENDPOINT_URL=http://localhost:${MINISTACK_PORT}" >> ~/.bashrc
echo "export AWS_DEFAULT_REGION=us-east-1" >> ~/.bashrc
echo "export AWS_ACCESS_KEY_ID=test" >> ~/.bashrc
echo "export AWS_SECRET_ACCESS_KEY=test" >> ~/.bashrc

# --- Criar recursos iniciais no MiniStack ---
log "Criando recursos base no MiniStack..."

# S3 bucket para Terraform state (equivale ao S3 backend na AWS)
aws --endpoint-url="http://localhost:${MINISTACK_PORT}" \
  s3 mb s3://trackflow-terraform-state 2>/dev/null || true

# S3 bucket para artefatos da aplicação
aws --endpoint-url="http://localhost:${MINISTACK_PORT}" \
  s3 mb s3://trackflow-artifacts 2>/dev/null || true

# SQS queue para eventos de rastreamento
aws --endpoint-url="http://localhost:${MINISTACK_PORT}" \
  sqs create-queue --queue-name trackflow-events 2>/dev/null || true

log "Recursos base criados!"

echo ""
echo "============================================"
echo "  MiniStack rodando em http://localhost:${MINISTACK_PORT}"
echo "  Health: curl http://localhost:${MINISTACK_PORT}/_ministack/health"
echo "  Reset:  curl -X POST http://localhost:${MINISTACK_PORT}/_ministack/reset"
echo "============================================"
echo ""
echo "Próximo passo: execute ./03-validate-ministack.sh"
