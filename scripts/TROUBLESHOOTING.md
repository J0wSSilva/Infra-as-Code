# Troubleshooting — TrackFlow DevOps

## Erro 1: Docker não inicia no WSL2

**Mensagem exata:**
```
Cannot connect to the Docker daemon at unix:///var/run/docker.sock
```

**Causa:** O serviço Docker não está rodando no WSL2.

**Solução:**
```bash
# Opção A: iniciar manualmente
sudo service docker start

# Opção B: habilitar systemd (recomendado — inicia automaticamente)
sudo tee /etc/wsl.conf <<EOF
[boot]
systemd=true
EOF
# Reinicie o WSL no PowerShell do Windows: wsl --shutdown
```

---

## Erro 2: MiniStack não responde na porta 4566

**Mensagem exata:**
```
curl: (7) Failed to connect to localhost port 4566: Connection refused
```

**Causa:** Container não subiu ou travou na inicialização.

**Solução:**
```bash
# Ver logs do container
docker logs trackflow-ministack

# Reiniciar
docker restart trackflow-ministack

# Se não existir, rode novamente o script
./02-setup-ministack.sh
```

---

## Erro 3: k3s falha com "memory cgroup" no WSL2

**Mensagem exata:**
```
level=fatal msg="starting kubernetes: preparing server: failed to find memory cgroup"
```

**Causa:** WSL2 precisa de systemd habilitado para cgroups v2.

**Solução:**
```bash
# 1. Habilitar systemd
sudo tee /etc/wsl.conf <<EOF
[boot]
systemd=true
EOF

# 2. No PowerShell do Windows:
# wsl --shutdown
# wsl

# 3. Reinstalar k3s
curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION="v1.29.0+k3s1" sh -s - \
  --write-kubeconfig-mode 644 \
  --disable traefik \
  --node-name trackflow-master
```

---

## Erro 4: Terraform falha com "no such host" ao acessar MiniStack

**Mensagem exata:**
```
Error: RequestError: send request failed
dial tcp: lookup localhost: no such host
```

**Causa:** Variável `AWS_ENDPOINT_URL` não está definida.

**Solução:**
```bash
export AWS_ENDPOINT_URL=http://localhost:4566
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1

# Ou adicione ao ~/.bashrc para persistir
echo 'export AWS_ENDPOINT_URL=http://localhost:4566' >> ~/.bashrc
source ~/.bashrc
```

---

## Erro 5: kubectl não encontra o cluster k3s

**Mensagem exata:**
```
The connection to the server localhost:6443 was refused
```

**Causa:** kubeconfig não está configurado ou k3s não está rodando.

**Solução:**
```bash
# Verificar se k3s está rodando
sudo systemctl status k3s

# Reconfigurar kubeconfig
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown "$USER:$USER" ~/.kube/config
export KUBECONFIG=~/.kube/config

# Testar
kubectl get nodes
```

---

## Verificação rápida de saúde geral

```bash
echo "=== Docker ===" && docker info | grep "Server Version"
echo "=== MiniStack ===" && curl -s http://localhost:4566/_ministack/health | python3 -m json.tool
echo "=== k3s ===" && kubectl get nodes
echo "=== Terraform ===" && terraform version
echo "=== Memória ===" && free -h
echo "=== Disco ===" && df -h /
```
