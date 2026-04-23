#!/usr/bin/env bash
# =============================================================================
# TrackFlow — Setup WSL2 + Dependências Base
# Instala: Docker, kubectl, k3s, Helm, Terraform, Ansible, AWS CLI
# Pré-requisito: Ubuntu 22.04 no WSL2, usuário normal (não root)
# =============================================================================
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
log()  { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
die()  { echo -e "${RED}[✗]${NC} $1"; exit 1; }

[[ $(id -u) -ne 0 ]] || die "Não rode como root. Use seu usuário normal."
grep -qi microsoft /proc/version 2>/dev/null || warn "Não detectado WSL2 — continuando mesmo assim."

log "Atualizando sistema..."
sudo apt-get update -qq && sudo apt-get upgrade -y -qq

log "Instalando dependências base..."
sudo apt-get install -y -qq \
  git curl wget unzip jq vim htop \
  python3 python3-pip python3-venv \
  apt-transport-https ca-certificates gnupg lsb-release \
  net-tools dnsutils build-essential

# --- Docker ---
if ! command -v docker &>/dev/null; then
  log "Instalando Docker..."
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] \
    https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-compose-plugin
  sudo usermod -aG docker "$USER"
  warn "Docker instalado. FECHE e REABRA o terminal para aplicar o grupo docker."
else
  log "Docker: $(docker --version)"
fi

# --- AWS CLI v2 ---
if ! command -v aws &>/dev/null; then
  log "Instalando AWS CLI v2..."
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  unzip -q /tmp/awscliv2.zip -d /tmp/
  sudo /tmp/aws/install
  rm -rf /tmp/aws /tmp/awscliv2.zip
else
  log "AWS CLI: $(aws --version)"
fi

# --- kubectl ---
if ! command -v kubectl &>/dev/null; then
  log "Instalando kubectl v1.29..."
  curl -fsSL "https://dl.k8s.io/release/v1.29.0/bin/linux/amd64/kubectl" -o /tmp/kubectl
  sudo install -o root -g root -m 0755 /tmp/kubectl /usr/local/bin/kubectl
  rm /tmp/kubectl
else
  log "kubectl: $(kubectl version --client --short 2>/dev/null || kubectl version --client)"
fi

# --- k3s ---
if ! command -v k3s &>/dev/null; then
  log "Instalando k3s (Kubernetes leve para WSL)..."
  curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION="v1.29.0+k3s1" sh -s - \
    --write-kubeconfig-mode 644 \
    --disable=traefik \
    --node-name trackflow-master
  mkdir -p ~/.kube
  sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
  sudo chown "$USER:$USER" ~/.kube/config
  log "Aguardando k3s ficar pronto (até 60s)..."
  timeout 60 bash -c 'until kubectl get nodes 2>/dev/null | grep -q Ready; do sleep 3; done'
  log "k3s pronto: $(kubectl get nodes --no-headers)"
else
  log "k3s já instalado"
fi

# --- Helm ---
if ! command -v helm &>/dev/null; then
  log "Instalando Helm v3..."
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
else
  log "Helm: $(helm version --short)"
fi

# --- Terraform ---
if ! command -v terraform &>/dev/null; then
  log "Instalando Terraform v1.7..."
  wget -q https://releases.hashicorp.com/terraform/1.7.0/terraform_1.7.0_linux_amd64.zip -O /tmp/tf.zip
  unzip -q /tmp/tf.zip -d /tmp/
  sudo mv /tmp/terraform /usr/local/bin/
  rm /tmp/tf.zip
else
  log "Terraform: $(terraform version -json | jq -r '.terraform_version')"
fi

# --- Ansible ---
if ! command -v ansible &>/dev/null; then
  log "Instalando Ansible..."
  sudo apt-get install -y -qq ansible
else
  log "Ansible: $(ansible --version | head -1)"
fi

# --- Configuração do .wslconfig (instrução para o Windows) ---
warn "Configure o .wslconfig no Windows para garantir 12GB para o WSL:"
cat <<'EOF'

  Crie/edite: C:\Users\<SEU_USUARIO>\.wslconfig
  Conteúdo:
  [wsl2]
  memory=12GB
  processors=4
  swap=4GB

  Depois reinicie o WSL: wsl --shutdown (no PowerShell do Windows)

EOF

log "Setup base concluído!"
echo "Próximo passo: execute ./02-setup-ministack.sh"
