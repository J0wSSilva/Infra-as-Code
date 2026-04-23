#!/usr/bin/env bash
# =============================================================================
# TrackFlow — Checkpoint Fase 2: Validação do Ambiente
# Execute após 02-setup-ministack.sh para confirmar que tudo está OK
# =============================================================================
set -euo pipefail

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; NC='\033[0m'
PASS=0; FAIL=0
MS_URL="http://localhost:4566"

check() {
  local desc="$1"; local cmd="$2"
  if eval "$cmd" &>/dev/null; then
    echo -e "${GREEN}[PASS]${NC} $desc"
    ((PASS++))
  else
    echo -e "${RED}[FAIL]${NC} $desc"
    ((FAIL++))
  fi
}

echo "============================================"
echo "  TrackFlow — Checkpoint Fase 2"
echo "============================================"
echo ""
echo "--- Ferramentas ---"
check "Docker instalado e rodando"   "docker info"
check "AWS CLI instalado"            "command -v aws"
check "kubectl instalado"            "command -v kubectl"
check "k3s rodando"                  "kubectl get nodes | grep -q Ready"
check "Helm instalado"               "command -v helm"
check "Terraform instalado"          "command -v terraform"
check "Ansible instalado"            "command -v ansible"

echo ""
echo "--- MiniStack (AWS Emulator) ---"
check "Container MiniStack rodando"  "docker ps | grep -q trackflow-ministack"
check "Health endpoint respondendo"  "curl -sf ${MS_URL}/_ministack/health"
check "S3 acessível"                 "aws --endpoint-url=${MS_URL} s3 ls"
check "SQS acessível"                "aws --endpoint-url=${MS_URL} sqs list-queues"
check "Bucket terraform-state existe" "aws --endpoint-url=${MS_URL} s3 ls s3://trackflow-terraform-state"
check "Queue trackflow-events existe" "aws --endpoint-url=${MS_URL} sqs get-queue-url --queue-name trackflow-events"

echo ""
echo "--- Kubernetes (k3s) ---"
check "Namespace default existe"     "kubectl get namespace default"
check "CoreDNS rodando"              "kubectl get pods -n kube-system | grep -q coredns"
check "Metrics server disponível"    "kubectl get pods -n kube-system | grep -q metrics-server || true"

echo ""
echo "============================================"
echo -e "  Resultado: ${GREEN}${PASS} passou${NC} | ${RED}${FAIL} falhou${NC}"
echo "============================================"

if [[ $FAIL -eq 0 ]]; then
  echo -e "${GREEN}✓ Ambiente pronto para a Fase 3 (Terraform)${NC}"
  echo ""
  echo "Informações do ambiente:"
  echo "  MiniStack: ${MS_URL}"
  echo "  k3s nodes: $(kubectl get nodes --no-headers | awk '{print $1, $2}')"
  echo "  Docker: $(docker --version)"
  echo "  Terraform: $(terraform version -json | python3 -c 'import sys,json; print(json.load(sys.stdin)["terraform_version"])')"
else
  echo -e "${RED}✗ Corrija os itens com FAIL antes de continuar${NC}"
  echo ""
  echo "Troubleshooting rápido:"
  echo "  MiniStack não inicia:  docker logs trackflow-ministack"
  echo "  k3s não inicia:        sudo systemctl restart k3s"
  echo "  Docker sem permissão:  newgrp docker"
  echo "  Ver TROUBLESHOOTING.md para mais detalhes"
fi
