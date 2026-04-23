# Fase 4 — Ansible: Configuração que Não Quebra na Segunda Vez

**Por Você** | 📅 Abril 2026 | 🔧 Ansible · k3s · Helm · Prometheus

---

## A diferença entre Terraform e Ansible (que eu demorei pra entender)

Terraform cria a infraestrutura — a VM, a rede, o banco. Ansible configura o que tá dentro dessas VMs — instala pacotes, configura serviços, garante que o estado desejado seja mantido.

A propriedade que mais me impressionou no Ansible é a **idempotência**. Você pode rodar o mesmo playbook 10 vezes e o resultado é sempre o mesmo. Se o Docker já tá instalado, ele não reinstala. Se o k3s já tá rodando, ele não toca. Isso é fundamental pra automação confiável — você pode rodar o playbook a qualquer momento pra garantir que o servidor tá no estado correto.

No nosso caso, como tamos no WSL local, o Ansible configura a própria máquina (`localhost`). Sem SSH, sem chave, sem complicação.

---

## Como as roles estão organizadas

```
ansible/
├── site.yml              # Playbook principal — orquestra tudo
├── inventory/
│   └── hosts.yml         # Define quais máquinas configurar
└── roles/
    ├── base/             # Pacotes base, timezone, limites de SO
    ├── docker/           # Instala Docker CE
    ├── k8s-node/         # Instala k3s + NGINX Ingress + Metrics Server
    └── monitoring/       # Instala Prometheus + Grafana + Loki via Helm
```

Usei roles porque separação de responsabilidades importa. A role `docker` pode ser reutilizada em qualquer projeto. É o mesmo princípio de bibliotecas em programação.

---

## Passo 1 — Confirme que o Ansible consegue se conectar

```bash
cd ~/Infra-as-code/ansible
ansible all -i inventory/hosts.yml -m ping
```

```
trackflow-master | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
```

Se não aparecer isso, algo tá errado com o inventário ou com o Python do sistema.

---

## Passo 2 — Rode o playbook completo

```bash
ansible-playbook -i inventory/hosts.yml site.yml
```

O Ansible executa as roles em ordem:
1. `base` — atualiza pacotes, configura timezone, desabilita swap (requisito do k8s)
2. `docker` — instala Docker CE com configuração otimizada pro k8s
3. `k8s-node` — instala k3s, configura kubeconfig, instala NGINX Ingress e Metrics Server
4. `monitoring` — instala kube-prometheus-stack e Loki via Helm

Tempo estimado: 10-20 minutos dependendo da internet.

---

## Passo 3 — Leia a saída com atenção

O Ansible mostra o status de cada task:
- `ok` — já tava no estado desejado, nada mudou
- `changed` — fez uma alteração
- `skipped` — condição não atendida, pulou
- `failed` — erro ← esse é o que você não quer ver

No final, o `PLAY RECAP` resume tudo:
```
trackflow-master : ok=24  changed=8  unreachable=0  failed=0
```

`failed=0` é o que importa.

---

## Passo 4 — Demonstre a idempotência (vale mostrar no LinkedIn)

Rode o playbook de novo:
```bash
ansible-playbook -i inventory/hosts.yml site.yml
```

Dessa vez quase tudo vai mostrar `ok` em vez de `changed`:
```
trackflow-master : ok=24  changed=0  unreachable=0  failed=0
```

Isso é poderoso. Você pode rodar o playbook a qualquer momento pra garantir que o servidor tá no estado correto, mesmo depois de alguém ter feito mudanças manuais. É tipo um "git checkout" pro estado do servidor.

---

## Passo 5 — Rode só uma parte (com tags)

As roles têm tags definidas no `site.yml`. Pra rodar só o monitoramento:
```bash
ansible-playbook -i inventory/hosts.yml site.yml --tags monitoring

# Outras tags disponíveis:
# --tags base       → só configuração base do SO
# --tags docker     → só instalação do Docker
# --tags k8s-node   → só k3s + Ingress + Metrics Server
# --tags monitoring → só Prometheus + Grafana + Loki
```

---

## Pegadinha que encontrei aqui

Se você usar `--tags` sem ter as tags definidas no `site.yml`, o Ansible vai rodar **tudo** mesmo assim e mostrar um warning. Já corrigi isso — as tags estão definidas em cada play do `site.yml`.

---

## ✅ Checkpoint

```bash
# k3s rodando
kubectl get nodes
# trackflow-master   Ready    control-plane,master

# NGINX Ingress instalado
kubectl get pods -n ingress-nginx
# ingress-nginx-controller-xxx   Running

# Metrics Server (necessário pro HPA funcionar)
kubectl get pods -n kube-system | grep metrics-server
# metrics-server-xxx   Running

# Prometheus + Grafana
kubectl get pods -n monitoring
# alertmanager-xxx   Running
# grafana-xxx        Running
# prometheus-xxx     Running
```

Se algum pod estiver `Pending` ou `CrashLoopBackOff`:
```bash
kubectl describe pod <nome-do-pod> -n <namespace>
kubectl logs <nome-do-pod> -n <namespace>
```

---

**Próxima fase**: [Fase 5 — Kubernetes](./FASE-5-KUBERNETES.md)
