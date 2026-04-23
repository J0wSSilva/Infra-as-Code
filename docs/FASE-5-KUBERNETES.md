# Fase 5 — Kubernetes: Onde a Mágica Acontece

**Por Você** | 📅 Abril 2026 | 🔧 k3s · NGINX Ingress · HPA · kubectl

---

## Por que Kubernetes e não só Docker Compose?

Docker Compose é ótimo pra dev local. Mas ele não reinicia seu container se ele morrer às 3 da manhã. Não distribui carga entre múltiplas instâncias. Não escala automaticamente quando o tráfego aumenta. Não faz deploy sem downtime.

Kubernetes resolve tudo isso. A analogia que uso: Docker é "rodar um container". Kubernetes é "garantir que sempre haja N containers rodando, saudáveis, com tráfego distribuído entre eles" — mesmo que um nó caia, mesmo que a memória estoure, mesmo que você faça deploy de uma versão nova.

---

## O que temos nos manifests

```
kubernetes/base/
├── namespace.yml          # Isolamento: tudo fica em "trackflow"
├── secret.yml             # Credenciais sensíveis (base64)
├── deployment.yml         # Como rodar os pods da API
├── service-ingress-hpa.yml # Exposição + roteamento + auto-scaling
└── storage.yml            # PostgreSQL + Redis + PersistentVolumes
```

---

## Passo 1 — Build e importação da imagem

O k3s usa `containerd` internamente, não o Docker daemon. São dois runtimes separados. Se você só fizer `docker build`, o k3s não vai encontrar a imagem e o pod vai ficar em `ImagePullBackOff`.

```bash
cd ~/Infra-as-code/app

# Build normal
docker build -t trackflow-api:latest .

# Importar pro containerd do k3s — essa é a ponte entre os dois
docker save trackflow-api:latest | sudo k3s ctr images import -

# Confirmar que chegou
sudo k3s ctr images ls | grep trackflow
```

---

## Passo 2 — Aplicar os manifests

```bash
cd ~/Infra-as-code

kubectl apply -f kubernetes/base/namespace.yml
kubectl apply -f kubernetes/base/secret.yml
kubectl apply -f kubernetes/base/storage.yml
kubectl apply -f kubernetes/base/deployment.yml
kubectl apply -f kubernetes/base/service-ingress-hpa.yml
```

Ou usa o script que faz tudo:
```bash
./scripts/04-deploy-k8s.sh
```

---

## Passo 3 — Acompanhe o deploy em tempo real

```bash
kubectl get pods -n trackflow -w
```

```
NAME                            READY   STATUS              RESTARTS
postgres-xxx                    0/1     ContainerCreating   0
postgres-xxx                    1/1     Running             0
redis-xxx                       1/1     Running             0
trackflow-api-xxx               0/1     Init:0/1            0
trackflow-api-xxx               1/1     Running             0
trackflow-api-yyy               1/1     Running             0
```

Se um pod ficar em `Pending` ou `CrashLoopBackOff`:
```bash
kubectl describe pod <nome> -n trackflow  # mostra o motivo
kubectl logs <nome> -n trackflow          # mostra o que o container printou
```

---

## Os três detalhes do Deployment que mais importam

**Liveness probe** — Kubernetes reinicia o pod se isso falhar 3x seguidas:
```yaml
livenessProbe:
  httpGet:
    path: /health/live
    port: 8000
  periodSeconds: 20
  failureThreshold: 3
```

**Readiness probe** — pod só recebe tráfego quando isso passar. Sem isso, o Kubernetes manda requisição pra um pod que ainda tá inicializando:
```yaml
readinessProbe:
  httpGet:
    path: /health/ready
    port: 8000
  initialDelaySeconds: 10
```

**Resources** — sem `requests.cpu` definido, o HPA não consegue calcular a porcentagem de uso e fica mostrando `<unknown>`:
```yaml
resources:
  requests:
    cpu: "100m"
  limits:
    cpu: "500m"
```

---

## Passo 4 — Configure o acesso local

```bash
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[0].address}')
echo "$NODE_IP trackflow.local" | sudo tee -a /etc/hosts

curl http://trackflow.local:30080/health/live
# {"status":"ok","version":"1.0.0"}
```

---

## Passo 5 — Demo do HPA ao vivo (esse é o momento do LinkedIn 🎬)

Abre dois terminais.

**Terminal 1** — observa o HPA:
```bash
kubectl get hpa -n trackflow -w
# NAME                 MINPODS   MAXPODS   REPLICAS   CPU
# trackflow-api-hpa    2         10        2          0%
```

**Terminal 2** — gera carga (precisa estar no namespace `trackflow` pra resolver o DNS interno):
```bash
kubectl run load-test \
  --image=busybox \
  --rm -it \
  --restart=Never \
  --namespace=trackflow \
  -- sh -c 'while true; do
    wget -q -O- http://trackflow-api.trackflow.svc.cluster.local/health/live
  done'
```

Após ~1 minuto você vai ver isso no Terminal 1:
```
trackflow-api-hpa    2    10    2    0%
trackflow-api-hpa    2    10    2    74%   ← CPU subiu
trackflow-api-hpa    2    10    4    74%   ← escalou pra 4 pods!
trackflow-api-hpa    2    10    6    71%   ← escalou pra 6!
```

Para o load-test (Ctrl+C) e aguarda 5 minutos — o HPA reduz de volta pra 2. O `stabilizationWindowSeconds: 300` evita que ele fique oscilando.

---

## Passo 6 — Rolling update sem downtime

```bash
kubectl set image deployment/trackflow-api \
  trackflow-api=trackflow-api:latest \
  -n trackflow

kubectl rollout status deployment/trackflow-api -n trackflow
kubectl rollout history deployment/trackflow-api -n trackflow
```

Como funciona o zero downtime: o Deployment tem `maxUnavailable: 0`. Ele sobe o pod novo, espera ficar `Ready`, aí derruba o antigo. Nunca há momento sem pods disponíveis.

---

## Passo 7 — Rollback

```bash
# Versão anterior
kubectl rollout undo deployment/trackflow-api -n trackflow

# Versão específica
kubectl rollout undo deployment/trackflow-api -n trackflow --to-revision=2
```

---

## ✅ Checkpoint

```bash
kubectl get all -n trackflow
```

```
NAME                                READY   STATUS    RESTARTS
pod/postgres-xxx                    1/1     Running   0
pod/redis-xxx                       1/1     Running   0
pod/trackflow-api-xxx               1/1     Running   0
pod/trackflow-api-yyy               1/1     Running   0

NAME                       TYPE        CLUSTER-IP
service/trackflow-api      ClusterIP   10.43.x.x
service/trackflow-postgres ClusterIP   10.43.x.x
service/trackflow-redis    ClusterIP   10.43.x.x

NAME                           READY   UP-TO-DATE   AVAILABLE
deployment.apps/trackflow-api  2/2     2            2

NAME                                        TARGETS   MINPODS   MAXPODS   REPLICAS
horizontalpodautoscaler.apps/trackflow-api  5%/70%    2         10        2
```

---

**Próxima fase**: [Fase 6 — FastAPI](./FASE-6-FASTAPI.md)
