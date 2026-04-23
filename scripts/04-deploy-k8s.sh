#!/usr/bin/env bash
# =============================================================================
# TrackFlow — Deploy no Kubernetes + Comandos de Demonstração
# Checkpoint: kubectl get all -n trackflow deve mostrar tudo Running
# =============================================================================
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
log()  { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
K8S_DIR="$BASE_DIR/kubernetes/base"

# --- Build da imagem Docker local ---
log "Fazendo build da imagem Docker..."
docker build -t trackflow-api:latest "$BASE_DIR/app/"

# Importar imagem para o k3s (k3s não usa o Docker daemon diretamente)
log "Importando imagem para o k3s..."
docker save trackflow-api:latest | sudo k3s ctr images import -

# --- Aplicar manifests ---
log "Aplicando manifests Kubernetes..."
kubectl apply -f "$K8S_DIR/namespace.yml"
kubectl apply -f "$K8S_DIR/secret.yml"
kubectl apply -f "$K8S_DIR/storage.yml"
kubectl apply -f "$K8S_DIR/deployment.yml"
kubectl apply -f "$K8S_DIR/service-ingress-hpa.yml"

# --- Aguardar pods ficarem prontos ---
log "Aguardando pods ficarem prontos..."
kubectl wait --for=condition=Ready pods \
  --selector=app=trackflow-api \
  --namespace=trackflow \
  --timeout=120s

log "Deploy concluído!"
echo ""
echo "============================================"
echo "  CHECKPOINT — kubectl get all -n trackflow"
echo "============================================"
kubectl get all -n trackflow
echo ""
echo "============================================"
echo "  COMANDOS PARA DEMONSTRAÇÃO NO LINKEDIN"
echo "============================================"
echo ""
echo "# Ver todos os recursos:"
echo "  kubectl get all -n trackflow"
echo ""
echo "# Ver HPA em tempo real (abra em outro terminal e gere carga):"
echo "  kubectl get hpa -n trackflow -w"
echo ""
echo "# Gerar carga para acionar o HPA:"
echo "  kubectl run load-test --image=busybox --rm -it --restart=Never -- \\"
echo "    sh -c 'while true; do wget -q -O- http://trackflow-api.trackflow/health/live; done'"
echo ""
echo "# Ver logs em tempo real:"
echo "  kubectl logs -f -l app=trackflow-api -n trackflow"
echo ""
echo "# Escalar manualmente (para demo):"
echo "  kubectl scale deployment trackflow-api --replicas=5 -n trackflow"
echo ""
echo "# Rollback para versão anterior:"
echo "  kubectl rollout undo deployment/trackflow-api -n trackflow"
echo ""
echo "# Histórico de deploys:"
echo "  kubectl rollout history deployment/trackflow-api -n trackflow"
echo ""
echo "Acesse a API: http://trackflow.local:30080"
echo "Swagger UI:   http://trackflow.local:30080/docs"
