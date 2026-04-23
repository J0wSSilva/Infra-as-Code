# Fase 9 — Demo, LinkedIn e Currículo: Mostrando o que Você Construiu

**Por Você** | 📅 Abril 2026 | 🔧 Tudo que você montou até aqui

---

## Chegou a hora de mostrar

Você montou uma infraestrutura que equivale a ~$300/mês na AWS, de graça, no seu WSL. Agora precisa mostrar isso de um jeito que faça sentido pra quem vai ver — seja um recrutador, um tech lead ou um colega DevOps.

O vídeo é o formato mais impactante. Um post com texto é bom, mas ver o HPA escalando ao vivo em tempo real é outra coisa.

---

## Roteiro do vídeo (5-7 minutos)

Grave em sequência, sem cortes longos. Use OBS ou `asciinema` pra terminal.

### Cena 1 — Visão geral (30s)
```bash
tree ~/Infra-as-code -L 2
kubectl get all -n trackflow
kubectl get all -n monitoring
```
**Fale:** "Esse é o TrackFlow — uma plataforma de rastreamento logístico rodando em Kubernetes local, com toda a infraestrutura provisionada via Terraform e configurada via Ansible."

### Cena 2 — MiniStack (30s)
```bash
curl http://localhost:4566/_ministack/health | python3 -m json.tool
aws s3 ls
aws sqs list-queues
```
**Fale:** "Aqui tá o MiniStack emulando a AWS localmente — S3, RDS, ElastiCache, SQS, tudo na porta 4566, de graça."

### Cena 3 — Terraform (45s)
```bash
cd ~/Infra-as-code/terraform
terraform output
docker ps | grep -E 'postgres|redis'
```
**Fale:** "O Terraform provisionou VPC, subnets, RDS PostgreSQL e ElastiCache Redis. O MiniStack subiu containers reais pra esses serviços."

### Cena 4 — API ao vivo (60s)
Abre **http://localhost:8000/docs** no navegador. Demonstra: login → criar veículo → registrar GPS → consultar posição.

**Fale:** "FastAPI com autenticação JWT, validação Pydantic e documentação OpenAPI automática."

### Cena 5 — Auto-scaling ao vivo (90s) 🎬 — essa é a cena principal
```bash
# Terminal 1
kubectl get hpa -n trackflow -w

# Terminal 2
for i in $(seq 1 500); do
  curl -s http://trackflow.local:30080/health/live > /dev/null &
done
wait
```
**Fale:** "Agora vou gerar carga e mostrar o HPA escalando automaticamente de 2 pra N pods."

### Cena 6 — Grafana (60s)
Abre **http://localhost:30300**. Mostra o dashboard com os gráficos ao vivo.

**Fale:** "Prometheus coletando métricas, Grafana visualizando em tempo real — latência P95, taxa de erros, CPU por pod."

### Cena 7 — CI/CD (30s)
Mostra o GitHub Actions com pipeline verde e o histórico de deploys:
```bash
kubectl rollout history deployment/trackflow-api -n trackflow
```

---

## Script de carga realista pra gravar

```bash
#!/usr/bin/env bash
BASE="http://trackflow.local:30080"
TOKEN=$(curl -s -X POST $BASE/api/v1/auth/token \
  -d "username=admin&password=trackflow123" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

# Cria veículos
for i in $(seq 1 5); do
  curl -s -X POST $BASE/api/v1/vehicles/ \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"plate\":\"VID-000$i\",\"driver_name\":\"Driver $i\"}" > /dev/null
done

# Gera carga contínua
echo "Gerando carga... Ctrl+C pra parar"
while true; do
  for i in $(seq 1 20); do
    curl -s $BASE/api/v1/vehicles/ -H "Authorization: Bearer $TOKEN" > /dev/null &
  done
  wait
  sleep 0.5
done
```

---

## Post do LinkedIn (PT-BR)

```
🚀 Acabei de finalizar meu projeto DevOps mais completo até hoje!

TrackFlow — uma plataforma de rastreamento logístico em tempo real com stack DevOps enterprise completa, rodando 100% local.

🔧 O que foi construído:
• API FastAPI com autenticação JWT, rate limiting e métricas Prometheus
• Infraestrutura como código com Terraform (VPC, RDS, ElastiCache, S3, SQS)
• Kubernetes (k3s) com HPA, NGINX Ingress e zero-downtime deploys
• Configuração automatizada com Ansible (4 roles)
• Observabilidade completa: Prometheus + Grafana + Loki + Alertmanager
• Pipeline CI/CD com GitHub Actions + rollback automático
• MiniStack como emulador AWS local — equivalente a ~$300/mês na AWS real

💡 O mais interessante: o mesmo código Terraform funciona na AWS real. Basta remover os endpoints locais.

📊 Números: 63 arquivos · 19 testes · 94% de cobertura · HPA de 2 a 10 pods

🔗 github.com/J0wSSilva/Infra-as-code

#DevOps #Kubernetes #Terraform #FastAPI #Python #AWS #CICD
```

---

## Post do LinkedIn (EN)

```
🚀 Just finished my most complete DevOps project to date!

TrackFlow — a real-time logistics tracking platform with a full enterprise DevOps stack, running 100% locally.

🔧 What was built:
• FastAPI with JWT auth, rate limiting, and Prometheus metrics
• IaC with Terraform (VPC, RDS, ElastiCache, S3, SQS)
• Kubernetes (k3s) with HPA, NGINX Ingress, zero-downtime deploys
• Ansible automation (4 roles)
• Full observability: Prometheus + Grafana + Loki + Alertmanager
• GitHub Actions CI/CD with auto rollback
• MiniStack as local AWS emulator (~$300/month equivalent)

💡 Same Terraform code works on real AWS — just remove the local endpoints.

🔗 github.com/J0wSSilva/Infra-as-code

#DevOps #Kubernetes #Terraform #FastAPI #Python #AWS #CICD
```

---

## Bullets pro currículo (escritos pra passar em ATS)

```
• Projetou e implementou plataforma de rastreamento logístico com FastAPI (Python 3.12),
  processando eventos GPS via AWS SQS com publicação assíncrona

• Provisionou infraestrutura como código com Terraform (AWS provider) em ambiente local
  com MiniStack, incluindo VPC, RDS PostgreSQL, ElastiCache Redis, S3 e SQS

• Orquestrou aplicação em Kubernetes (k3s) com HPA (2-10 pods), NGINX Ingress Controller,
  PersistentVolumes e rolling updates com zero downtime

• Automatizou configuração de nós com Ansible (4 roles: base, docker, k8s-node, monitoring),
  garantindo idempotência e estado desejado

• Implementou observabilidade completa com Prometheus, Grafana (dashboard customizado),
  Alertmanager (4 alertas) e Loki para logs centralizados

• Construiu pipeline CI/CD com GitHub Actions (lint → test → build → deploy) com rollback
  automático em caso de falha, cobertura de testes de 94%
```

---

## Como responder as perguntas técnicas na entrevista

**"Por que Terraform e não CloudFormation?"**
> "CloudFormation é vendor lock-in — só funciona na AWS. Terraform funciona em qualquer provider. O mesmo módulo de rede que usei localmente com MiniStack funciona na AWS, GCP ou Azure com mudança mínima."

**"Como o HPA funciona?"**
> "O Metrics Server coleta CPU/memória dos pods a cada 15s. O HPA compara com o target — 70% de CPU. Se a média dos pods passar disso por 30 segundos, ele aumenta as réplicas. Tem um `stabilizationWindowSeconds` de 300s pro scale-down pra evitar flapping."

**"O que é idempotência no Ansible?"**
> "Rodar o playbook 10 vezes tem o mesmo resultado que rodar 1 vez. O Ansible verifica o estado atual antes de agir — se o Docker já tá instalado, ele não reinstala. Fundamental pra automação confiável em produção."

**"Por que MiniStack e não LocalStack?"**
> "LocalStack moveu os serviços principais pra um plano pago. MiniStack é MIT, gratuito pra sempre, e tem RDS e ElastiCache com containers reais — não mocks. O RDS do MiniStack sobe um PostgreSQL real que você conecta com psql."

---

**Sobre mim**: Desenvolvedor DevOps em evolução, apaixonado por automação e por montar ambientes que realmente funcionam. Esse projeto foi montado, quebrado, consertado e testado no meu próprio WSL2. Cada erro que você encontrar, eu já encontrei antes. 🚀
