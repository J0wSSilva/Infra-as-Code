# Fase 3 — Terraform

## Como aplicar

```bash
cd terraform

# 1. Inicializar (baixa providers e configura backend S3 no MiniStack)
terraform init

# 2. Ver o que será criado
terraform plan -var-file=environments/dev/terraform.tfvars

# 3. Aplicar (cria VPC, RDS PostgreSQL real, ElastiCache Redis real, S3, SQS)
terraform apply -var-file=environments/dev/terraform.tfvars -auto-approve

# 4. Ver os outputs (endpoints dos serviços)
terraform output
```

## Checkpoint ✅

Após `terraform apply`, o comando `terraform output` deve mostrar:

```
db_endpoint = "trackflow-db-dev.xxxxxx.us-east-1.rds.amazonaws.com:5432"
redis_endpoint = "trackflow-redis-dev.xxxxxx.cache.amazonaws.com:6379"
s3_app_bucket = "trackflow-app-dev"
sqs_events_queue_url = "http://localhost:4566/000000000000/trackflow-events-dev"
```

**No MiniStack, o RDS e ElastiCache sobem containers Docker REAIS:**

```bash
# Ver containers criados pelo MiniStack
docker ps | grep -E 'postgres|redis'

# Conectar no PostgreSQL real
psql -h localhost -p <porta_do_output> -U trackflow_user -d trackflow

# Conectar no Redis real
redis-cli -h localhost -p <porta_do_output>
```

## Destruir tudo

```bash
terraform destroy -var-file=environments/dev/terraform.tfvars -auto-approve
```
