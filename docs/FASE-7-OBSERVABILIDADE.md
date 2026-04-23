# Fase 7 — Observabilidade: Saber o que Tá Acontecendo Antes que Alguém Reclame

**Por Você** | 📅 Abril 2026 | 🔧 Prometheus · Grafana · Loki · Alertmanager

---

## Por que observabilidade não é opcional

Já coloquei código em produção sem monitoramento. Funcionou por semanas. Aí um dia a latência subiu, os usuários reclamaram, e eu fiquei olhando pra logs tentando entender o que tinha acontecido. Sem métricas históricas, sem como saber quando começou, sem como saber o impacto.

Observabilidade tem três pilares:
- **Métricas** (Prometheus) — números ao longo do tempo: req/s, latência, CPU
- **Logs** (Loki) — eventos textuais: erros, warnings, o que o código printou
- **Alertas** (Alertmanager) — notificações quando algo sai do normal

O Grafana é a camada de visualização que une os três.

---

## Passo 1 — Confirme que o stack tá rodando

Se você rodou o Ansible na Fase 4, o kube-prometheus-stack já tá instalado:

```bash
kubectl get pods -n monitoring
```

```
alertmanager-kube-prometheus-stack-alertmanager-0   2/2   Running
kube-prometheus-stack-grafana-xxx                   3/3   Running
kube-prometheus-stack-prometheus-xxx                2/2   Running
loki-0                                              1/1   Running
loki-promtail-xxx                                   1/1   Running
```

Se não estiver instalado, instale manualmente:
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --set grafana.adminPassword=trackflow123 \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30300 \
  --set prometheus.service.type=NodePort \
  --set prometheus.service.nodePort=30090 \
  --wait
```

---

## Passo 2 — Acesse o Grafana

Abre: **http://localhost:30300**

- Usuário: `admin`
- Senha: `trackflow123`

---

## Passo 3 — Importe o dashboard do TrackFlow

1. No Grafana: **Dashboards → Import**
2. **Upload JSON file**
3. Selecione `observability/grafana/dashboards/trackflow.json`
4. **Import**

O dashboard tem 8 painéis: req/s, latência P95, taxa de erros 5xx, pods ativos, requisições por endpoint, latência por endpoint, CPU e memória. Tudo ao vivo.

---

## Passo 4 — Confirme que o Prometheus tá coletando métricas da API

```bash
# Descubra o nome exato do serviço (varia com a versão do chart)
kubectl get svc -n monitoring | grep prometheus

# Port-forward — use o nome que aparecer na listagem acima
kubectl port-forward svc/kube-prometheus-stack-prometheus 9090:9090 -n monitoring &
# ou
# kubectl port-forward svc/kube-prometheus-stack-prometheus-prometheus 9090:9090 -n monitoring &
```

Abre **http://localhost:9090** e busca:
```
http_requests_total{job="trackflow-api"}
```

Se não aparecer dados, confirma que as annotations estão no Deployment:
```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8000"
  prometheus.io/path: "/metrics"
```

---

## Passo 5 — Gere tráfego pra ver os gráficos ao vivo

```bash
TOKEN=$(curl -s -X POST http://trackflow.local:30080/api/v1/auth/token \
  -d "username=admin&password=trackflow123" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

for i in $(seq 1 100); do
  curl -s "http://trackflow.local:30080/api/v1/vehicles/" \
    -H "Authorization: Bearer $TOKEN" > /dev/null
  sleep 0.1
done

echo "100 requisições enviadas — veja o Grafana!"
```

---

## Passo 6 — Os 4 alertas configurados

Abre `observability/prometheus/alerts.yml`:

| Alerta | Condição | Severidade |
|---|---|---|
| HighCPUUsage | CPU > 80% por 5min | warning |
| HighLatency | P95 > 500ms por 2min | warning |
| HighErrorRate | Erros 5xx > 5% por 2min | critical |
| PodDown | Pod indisponível por 1min | critical |

Pra simular o alerta `PodDown`:
```bash
kubectl delete pod -l app=trackflow-api -n trackflow --wait=false
# O k8s recria automaticamente, mas por ~1 minuto o alerta dispara
# Veja em: http://localhost:9090/alerts
```

---

## Passo 7 — Logs no Grafana (Loki)

1. No Grafana: **Explore**
2. Fonte de dados: **Loki**
3. Query:
   ```
   {namespace="trackflow", app="trackflow-api"}
   ```
4. **Run query**

Logs de todos os pods da API em tempo real.

---

## ✅ Checkpoint

```bash
# Prometheus coletando métricas
curl -s "http://localhost:30090/api/v1/query?query=up" \
  | python3 -c "import sys,json; r=json.load(sys.stdin); print('Targets ativos:', len(r['data']['result']))"

# Grafana respondendo
curl -s -o /dev/null -w "%{http_code}" http://localhost:30300
# 302 (redirect pro login — tá funcionando)
```

---

**Próxima fase**: [Fase 8 — CI/CD](./FASE-8-CICD.md)
