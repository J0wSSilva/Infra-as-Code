# Fase 3 — Terraform: Infraestrutura como Código (de verdade)

**Por Você** | 📅 Abril 2026 | 🔧 Terraform 1.7 · AWS Provider · MiniStack

---

## Por que Terraform e não só subir na mão?

Já fiz isso. Subi banco, fila, bucket na mão, funcionou, fui embora. Voltei 3 semanas depois e não lembrava mais o que tinha criado, em qual porta, com qual configuração. Terraform resolve isso: você descreve o que quer ter, ele cria, e o estado fica salvo. É como um `git` pra infraestrutura.

O mais legal aqui: o mesmo código que roda no MiniStack local funciona na AWS real. Pra migrar, você só remove o bloco `endpoints {}` e as flags `skip_*`. Isso é o que eu chamo de portabilidade de verdade.

---

## Como os arquivos estão organizados

```
terraform/
├── main.tf                    # Provider + chamada dos módulos
├── variables.tf               # Declaração das variáveis
├── outputs.tf                 # O que mostrar após o apply
├── environments/
│   ├── dev/terraform.tfvars   # Valores pra dev
│   ├── staging/terraform.tfvars
│   └── prod/terraform.tfvars
└── modules/
    ├── network/               # VPC, subnets, security groups
    ├── compute/               # RDS PostgreSQL + ElastiCache Redis
    └── storage/               # S3 buckets + SQS queues
```

Usei módulos porque reutilização importa. O módulo `network` cria VPC em dev, staging e prod sem duplicar uma linha. É o mesmo princípio de funções em programação — se você tá copiando e colando, tá fazendo errado.

---

## O provider apontando pro MiniStack

Abre o `terraform/main.tf` e vê esse bloco:

```hcl
provider "aws" {
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3  = "http://localhost:4566"
    rds = "http://localhost:4566"
    # todos os serviços apontam pro MiniStack
  }
}
```

As flags `skip_*` existem porque o MiniStack não tem endpoint de metadados como a AWS real. Na AWS, você apaga essas flags e o bloco `endpoints {}` inteiro. Pronto — mesmo código, ambiente diferente.

---

## Passo 1 — Init

```bash
cd ~/Infra-as-code/terraform
terraform init
```

Isso baixa o provider `hashicorp/aws` (~50MB) e configura o backend S3 no MiniStack. Se der erro aqui, confirma que o MiniStack tá rodando:

```bash
curl http://localhost:4566/_ministack/health
```

---

## Passo 2 — Plan (leia antes de aplicar)

```bash
terraform plan -var-file=environments/dev/terraform.tfvars
```

O plan mostra **o que vai ser criado** sem criar nada. É um dry-run. Eu sempre leio antes de aplicar — um `destroy` acidental em prod é um incidente de verdade.

Você vai ver algo assim:
```
+ aws_vpc.main                    will be created
+ aws_db_instance.postgres        will be created
+ aws_elasticache_cluster.redis   will be created
+ aws_s3_bucket.app               will be created
+ aws_sqs_queue.events            will be created
...
Plan: 18 to add, 0 to change, 0 to destroy.
```

---

## Passo 3 — Apply

```bash
terraform apply -var-file=environments/dev/terraform.tfvars -auto-approve
```

O `-auto-approve` pula a confirmação. Em produção real, **nunca use isso** — deixa o humano confirmar o que vai ser criado.

O MiniStack vai subir containers Docker reais pra RDS e ElastiCache:
```bash
docker ps | grep -E 'postgres|redis'
# você vai ver containers reais rodando
```

---

## Passo 4 — Veja os outputs

```bash
terraform output
```

```
db_endpoint      = "localhost:15432"
redis_endpoint   = "localhost:16379"
s3_app_bucket    = "trackflow-app-dev"
sqs_events_queue_url = "http://localhost:4566/000000000000/trackflow-events-dev"
```

Esses valores vão ser usados nas próximas fases.

---

## Passo 5 — Teste os recursos

```bash
# Buckets S3
aws s3 ls

# Filas SQS
aws sqs list-queues

# Conectar no PostgreSQL real
DB_ENDPOINT=$(terraform output -raw db_endpoint)
DB_HOST=$(echo "$DB_ENDPOINT" | cut -d: -f1)
DB_PORT=$(echo "$DB_ENDPOINT" | cut -d: -f2)
psql -h "$DB_HOST" -p "$DB_PORT" -U trackflow_user -d trackflow
# Senha: trackflow_dev_pass
```

Sim, é um PostgreSQL real. Você pode criar tabelas, inserir dados, tudo. O MiniStack sobe um container Postgres de verdade.

---

## Múltiplos ambientes

```bash
terraform workspace new staging
terraform apply -var-file=environments/staging/terraform.tfvars -auto-approve

# Voltar pro dev
terraform workspace select dev
```

Cada workspace tem seu próprio state. Dev e staging nunca se misturam.

---

## Pegadinha que encontrei aqui

O `force_path_style` que você vê em tutoriais antigos de Terraform + LocalStack está **deprecated**. O correto agora é `use_path_style = true` no backend S3. Já corrigi isso no código — mas se você copiar de tutorial antigo, vai tomar warning.

---

## ✅ Checkpoint

```bash
terraform output
```

Deve mostrar endpoints reais. Confirme o PostgreSQL:
```bash
DB_ENDPOINT=$(terraform output -raw db_endpoint)
DB_HOST=$(echo "$DB_ENDPOINT" | cut -d: -f1)
DB_PORT=$(echo "$DB_ENDPOINT" | cut -d: -f2)
pg_isready -h "$DB_HOST" -p "$DB_PORT"
# localhost:PORTA - accepting connections
```

---

## Destruir tudo (quando quiser recomeçar do zero)

```bash
terraform destroy -var-file=environments/dev/terraform.tfvars -auto-approve
```

---

**Próxima fase**: [Fase 4 — Ansible](./FASE-4-ANSIBLE.md)
