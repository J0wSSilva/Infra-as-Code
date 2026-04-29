<div align="center">

# 🚛 TrackFlow

### Plataforma de Rastreamento Logístico em Tempo Real

*Stack DevOps enterprise completa rodando 100% local — equivalente a ~$300/mês na AWS, de graça.*

<br/>

[![CI/CD](https://img.shields.io/github/actions/workflow/status/J0wSSilva/Infra-as-code/ci-cd.yml?branch=main&label=CI%2FCD&logo=github-actions&logoColor=white&style=for-the-badge)](https://github.com/J0wSSilva/Infra-as-code/actions)
[![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://python.org)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.136-009688?style=for-the-badge&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.29-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)](https://kubernetes.io)
[![Terraform](https://img.shields.io/badge/Terraform-1.7-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)](https://terraform.io)

<br/>

[![Docker](https://img.shields.io/badge/Docker-✓-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://docker.com)
[![Ansible](https://img.shields.io/badge/Ansible-✓-EE0000?style=for-the-badge&logo=ansible&logoColor=white)](https://ansible.com)
[![Prometheus](https://img.shields.io/badge/Prometheus-✓-E6522C?style=for-the-badge&logo=prometheus&logoColor=white)](https://prometheus.io)
[![Grafana](https://img.shields.io/badge/Grafana-✓-F46800?style=for-the-badge&logo=grafana&logoColor=white)](https://grafana.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](https://postgresql.org)
[![Redis](https://img.shields.io/badge/Redis-7-DC382D?style=for-the-badge&logo=redis&logoColor=white)](https://redis.io)

<br/>

[![Tests](https://img.shields.io/badge/Tests-19%20passed-brightgreen?style=for-the-badge&logo=pytest&logoColor=white)](./app/tests)
[![Coverage](https://img.shields.io/badge/Coverage-94%25-brightgreen?style=for-the-badge&logo=codecov&logoColor=white)](./app/tests)
[![License](https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge)](./LICENSE)
[![WSL2](https://img.shields.io/badge/WSL2-Ubuntu%2022.04-orange?style=for-the-badge&logo=ubuntu&logoColor=white)](https://ubuntu.com)

</div>

---

## 📋 Sobre o Projeto

API de rastreamento de frotas que processa eventos de localização GPS, calcula ETAs e expõe métricas operacionais em tempo real. O diferencial está na **infraestrutura**: toda a stack AWS (VPC, RDS, ElastiCache, SQS) é emulada localmente com MiniStack, provisionada com Terraform, configurada com Ansible e orquestrada em Kubernetes.

> O mesmo código Terraform funciona na AWS real — basta remover os endpoints locais.

---

## 🏗️ Arquitetura

```
┌─────────────────────────────────────────────────────────────────┐
│                    WSL2 / Ubuntu 22.04                          │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              MiniStack  (AWS Emulator :4566)            │   │
│  │   S3 · RDS PostgreSQL · ElastiCache Redis · SQS · IAM  │   │
│  └─────────────────────────────────────────────────────────┘   │
│                         ↑ Terraform                             │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                  k3s Cluster (Kubernetes)               │   │
│  │                                                         │   │
│  │   NGINX Ingress ──► trackflow-api (2-10 pods, HPA)     │   │
│  │                          │                             │   │
│  │              PostgreSQL ─┤─ Redis                      │   │
│  │                                                         │   │
│  │   Prometheus · Grafana · Loki · Alertmanager           │   │
│  └─────────────────────────────────────────────────────────┘   │
│                         ↑ Ansible                               │
└─────────────────────────────────────────────────────────────────┘
                          ↑ GitHub Actions (CI/CD)
```

---

## 🛠️ Stack Completa

| Camada | Tecnologia | Equivalente AWS |
|:---|:---|:---|
| 🐍 Aplicação | FastAPI 0.136 + Python 3.12 | — |
| 🗄️ Banco de dados | PostgreSQL 15 (container real) | RDS |
| ⚡ Cache | Redis 7 (container real) | ElastiCache |
| 📨 Mensageria | SQS via MiniStack | SQS |
| ☁️ AWS Emulator | MiniStack (40+ serviços, MIT) | AWS |
| ☸️ Orquestração | Kubernetes k3s 1.29 | EKS |
| 🏗️ IaC | Terraform 1.7 + AWS Provider | — |
| ⚙️ Configuração | Ansible (4 roles) | — |
| 📊 Observabilidade | Prometheus + Grafana + Loki | CloudWatch |
| 🔄 CI/CD | GitHub Actions (4 stages) | CodePipeline |

---

## 🚀 Início Rápido

```bash
# Clone e entre na pasta
git clone https://github.com/J0wSSilva/Infra-as-code
cd trackflow/Infra-as-code

# 1. Setup do ambiente (Docker, kubectl, k3s, Terraform, Ansible)
chmod +x scripts/*.sh && ./scripts/01-setup-wsl.sh

# 2. Subir MiniStack (emulador AWS local)
./scripts/02-setup-ministack.sh

# 3. Validar que tudo está OK
./scripts/03-validate-ministack.sh

# 4. Provisionar infraestrutura com Terraform
cd terraform && terraform init
terraform apply -var-file=environments/dev/terraform.tfvars -auto-approve
terraform output  # mostra endpoints do RDS e Redis

# 5. Configurar Kubernetes com Ansible
cd ../ansible && ansible-playbook -i inventory/hosts.yml site.yml

# 6. Deploy da aplicação
cd .. && ./scripts/04-deploy-k8s.sh

# 7. Testar
curl http://trackflow.local:30080/health/live
# {"status":"ok","version":"1.0.0"}
```

---

## 💻 Desenvolvimento Local

```bash
cd app
docker compose up -d          # API + PostgreSQL + Redis + MiniStack

# Testes
pip install -r requirements.txt
pytest tests/ --cov=trackflow -v
# 19 passed · coverage: 94%

# Acesso
# Swagger UI:  http://localhost:8000/docs
# Métricas:    http://localhost:8000/metrics
# Grafana:     http://localhost:30300  (admin / trackflow123)
```

---

## 📡 Endpoints da API

| Método | Endpoint | Auth | Descrição |
|:---:|:---|:---:|:---|
| `POST` | `/api/v1/auth/token` | ❌ | Login JWT |
| `GET` | `/api/v1/vehicles/` | ✅ | Listar veículos (paginado + filtros) |
| `POST` | `/api/v1/vehicles/` | ✅ | Cadastrar veículo |
| `PATCH` | `/api/v1/vehicles/{id}` | ✅ | Atualizar veículo |
| `POST` | `/api/v1/events/` | ✅ | Registrar posição GPS → publica no SQS |
| `GET` | `/api/v1/events/latest/{id}` | ✅ | Última posição conhecida |
| `GET` | `/api/v1/routes/eta/{id}` | ✅ | Calcular ETA |
| `GET` | `/health/live` | ❌ | Liveness probe (Kubernetes) |
| `GET` | `/health/ready` | ❌ | Readiness probe (Kubernetes) |
| `GET` | `/metrics` | ❌ | Métricas Prometheus |

---

## 📈 Demo: Auto-Scaling ao Vivo

```bash
# Terminal 1 — observar o HPA escalando em tempo real
kubectl get hpa -n trackflow -w

# Terminal 2 — gerar carga
kubectl run load-test --image=busybox --rm -it \
  --restart=Never --namespace=trackflow \
  -- sh -c 'while true; do wget -q -O- http://trackflow-api.trackflow.svc.cluster.local/health/live; done'

# Resultado: pods escalam automaticamente de 2 → 10
```

---

## 📁 Estrutura do Projeto

```
Infra-as-code/
├── 📜 scripts/           Setup, validação e deploy
├── 🏗️  terraform/         IaC: VPC, RDS, Redis, S3, SQS
│   └── modules/          network · compute · storage
├── ⚙️  ansible/           Roles: base · docker · k8s-node · monitoring
├── ☸️  kubernetes/        Deployment · Service · Ingress · HPA · PVC
├── 🐍 app/               FastAPI · Pydantic · SQLAlchemy · pytest
├── 📊 observability/     Prometheus · Grafana · Alertmanager · Loki
└── 📚 docs/              Tutorial completo fase a fase
```

---

## 🧠 Por que essas tecnologias?

| Decisão | Motivo |
|:---|:---|
| **MiniStack** em vez de LocalStack | MIT, gratuito para sempre, RDS e ElastiCache com containers reais |
| **k3s** em vez de minikube | 75MB, API 100% compatível com k8s prod, ideal para WSL2 |
| **FastAPI** em vez de Flask | Async nativo, OpenAPI automático, Pydantic = validação sem código extra |
| **Loki** em vez de EFK | ~50MB vs ~4GB do Elasticsearch — viável com 12GB de RAM |

---

## 📚 Documentação

O tutorial completo está em [`docs/`](./docs/TUTORIAL.md) — cada fase explicada passo a passo com contexto real, pegadinhas e checkpoints.

---

## 👤 Autor

<div align="center">

**Jonathan Santos Silva**

[![LinkedIn](https://img.shields.io/badge/LinkedIn-jonathansilva-devops-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/jonathansilva-devops/)
[![GitHub](https://img.shields.io/badge/GitHub-J0wSSilva-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/J0wSSilva)

*Desenvolvedor DevOps apaixonado por automação e infraestrutura como código.*

</div>

---

<div align="center">

*Infraestrutura equivalente a ~$300/mês na AWS · Rodando 100% local · Gratuito*

</div>
