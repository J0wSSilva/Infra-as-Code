# Fase 2 — Montando o Ambiente (a parte chata que salva sua vida depois)

**Por Você** | 📅 Abril 2026 | 🔧 WSL2 · Docker · k3s · MiniStack

---

## Por que eu não pulei essa fase

Na primeira vez que montei esse projeto, pulei direto pro Terraform. Resultado: 2 horas debugando erro de "connection refused" que era simplesmente o MiniStack não tendo subido. Desde então, eu respeito o setup.

Aqui a gente instala tudo que vai ser usado nas próximas fases: Docker, AWS CLI, kubectl, k3s, Helm, Terraform e Ansible. Parece muito, mas o script faz tudo sozinho.

---

## Antes de rodar qualquer coisa — confirme no PowerShell do Windows

```powershell
wsl --version
# Precisa mostrar: WSL version 2.x.x

wsl -l -v
# Precisa mostrar Ubuntu-22.04 com STATE: Running
```

Se não tiver Ubuntu 22.04:
```powershell
wsl --install -d Ubuntu-22.04
```

---

## Passo 1 — Dê memória pro WSL (crítico)

Sem isso o WSL vai engolir toda a RAM do Windows e travar na metade do caminho. Crie ou edite o arquivo `C:\Users\<SEU_USUARIO>\.wslconfig` no Windows:

```ini
[wsl2]
memory=12GB
processors=4
swap=4GB
```

Depois reinicie o WSL no PowerShell:
```powershell
wsl --shutdown
wsl
```

**Por que 12GB?** k3s ~2GB, MiniStack ~200MB, PostgreSQL ~500MB, Redis ~100MB, Prometheus+Grafana ~1GB. Sobra margem pra respirar.

---

## Passo 2 — Habilite o systemd (obrigatório pro k3s)

Essa foi a pegadinha que mais me pegou. O k3s precisa de cgroups v2, que só funcionam com systemd habilitado. Sem isso você vai ver esse erro:

```
level=fatal msg="starting kubernetes: failed to find memory cgroup"
```

Dentro do WSL, rode:
```bash
sudo tee /etc/wsl.conf <<EOF
[boot]
systemd=true
EOF
```

Reinicie o WSL de novo no PowerShell:
```powershell
wsl --shutdown
wsl
```

Confirme que funcionou:
```bash
systemctl is-system-running
# running ou degraded — os dois tão OK
```

---

## Passo 3 — Rode o script de setup

```bash
cd ~/Infra-as-code
chmod +x scripts/*.sh
./scripts/01-setup-wsl.sh
```

O script instala em ordem:
1. **Docker CE** — engine de containers
2. **AWS CLI v2** — pra falar com o MiniStack como se fosse a AWS
3. **kubectl** — cliente Kubernetes
4. **k3s** — Kubernetes leve, 75MB, API 100% compatível com k8s de produção
5. **Helm** — gerenciador de pacotes do Kubernetes
6. **Terraform** — IaC
7. **Ansible** — automação de configuração

> ⚠️ Se o Docker foi instalado agora pela primeira vez, **feche e reabra o terminal** antes de continuar. Sem isso você vai tomar "permission denied" em todo comando docker.

---

## Passo 4 — Suba o MiniStack

MiniStack é um emulador AWS gratuito e open-source. Roda num container Docker na porta 4566 e emula 40+ serviços: S3, RDS (com PostgreSQL real!), ElastiCache (com Redis real!), SQS, IAM, VPC...

```bash
./scripts/02-setup-ministack.sh
```

O script faz:
1. Sobe o container `ministackorg/ministack` na porta 4566
2. Monta o socket Docker — necessário pro MiniStack criar containers reais de RDS e ElastiCache
3. Configura o AWS CLI com credenciais fake (`test`/`test`) apontando pra `localhost:4566`
4. Cria o bucket S3 pro state do Terraform e a fila SQS

Confirme que subiu:
```bash
curl http://localhost:4566/_ministack/health
# {"status": "ok", ...}
```

Teste rápido com o AWS CLI:
```bash
aws --endpoint-url=http://localhost:4566 s3 mb s3://meu-teste
aws --endpoint-url=http://localhost:4566 s3 ls
# aparece: meu-teste
aws --endpoint-url=http://localhost:4566 s3 rb s3://meu-teste
```

---

## Passo 5 — Configure as variáveis de ambiente

Pra não precisar passar `--endpoint-url` em todo comando:

```bash
# O script já fez isso, mas confirme:
grep AWS_ENDPOINT_URL ~/.bashrc

# Se não estiver, adicione:
echo 'export AWS_ENDPOINT_URL=http://localhost:4566' >> ~/.bashrc
echo 'export AWS_DEFAULT_REGION=us-east-1' >> ~/.bashrc
echo 'export AWS_ACCESS_KEY_ID=test' >> ~/.bashrc
echo 'export AWS_SECRET_ACCESS_KEY=test' >> ~/.bashrc
source ~/.bashrc

# Agora funciona sem --endpoint-url:
aws s3 ls
```

---

## ✅ Checkpoint — não avance sem isso

```bash
./scripts/03-validate-ministack.sh
```

Tudo tem que mostrar `[PASS]`. Se algum falhar, o `scripts/TROUBLESHOOTING.md` tem os 5 erros mais comuns com solução.

```
[PASS] Docker instalado e rodando
[PASS] AWS CLI instalado
[PASS] kubectl instalado
[PASS] k3s rodando
[PASS] Helm instalado
[PASS] Terraform instalado
[PASS] Ansible instalado
[PASS] Container MiniStack rodando
[PASS] Health endpoint respondendo
[PASS] S3 acessível
[PASS] SQS acessível
[PASS] Bucket terraform-state existe
[PASS] Queue trackflow-events existe

✓ Ambiente pronto para a Fase 3 (Terraform)
```

---

## O que aprendi na marra aqui

- **systemd antes do k3s** — sempre. Sem exceção.
- **Fechar o terminal após instalar Docker** — parece bobo mas é real.
- **Validar o MiniStack antes de ir pro Terraform** — 2 horas de debug evitadas.

---

**Próxima fase**: [Fase 3 — Terraform](./FASE-3-TERRAFORM.md)
