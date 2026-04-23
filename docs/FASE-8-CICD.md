# Fase 8 — CI/CD: Deploy que Não Depende de Você Estar Acordado

**Por Você** | 📅 Abril 2026 | 🔧 GitHub Actions · Docker · kubectl · GHCR

---

## Por que CI/CD mudou minha vida

Antes de ter CI/CD, deploy era assim: terminar o código, rodar os testes na mão, fazer build da imagem, fazer push, conectar no servidor, atualizar o deployment, torcer pra não ter quebrado nada. Demorava 20 minutos e era estressante.

Com CI/CD, é um `git push`. O resto acontece sozinho — e se quebrar, ele mesmo faz rollback.

Nossa pipeline tem 4 stages em sequência. Se um falha, os próximos não executam. Simples e eficiente.

```
git push → lint → test → build+push → deploy
                                          ↓
                                   rollback automático se falhar
```

---

## Passo 1 — Crie o repositório no GitHub

```bash
cd ~/Infra-as-code
git init
git add .
git commit -m "feat: projeto TrackFlow DevOps completo"

# Com GitHub CLI (recomendo instalar: https://cli.github.com/)
gh repo create trackflow --public --push --source=.
```

Ou manualmente:
1. Crie em github.com
2. `git remote add origin https://github.com/J0wSSilva/Infra-as-code.git`
3. `git push -u origin main`

---

## Passo 2 — Configure o Secret do kubeconfig

Vai em **Settings → Secrets and variables → Actions** e adiciona:

| Secret | Como gerar |
|---|---|
| `KUBECONFIG` | `cat ~/.kube/config \| base64 -w0` |

Esse secret permite que o GitHub Actions se conecte ao seu cluster k3s. Em produção real, você usaria um kubeconfig com permissões limitadas — não o admin.

---

## Passo 3 — Entenda cada stage

**Stage 1: Lint** — falha rápido, não adianta testar código mal formatado:
```yaml
- run: ruff check app/ && ruff format --check app/
```

**Stage 2: Test** — o MiniStack sobe como service container. Os testes rodam com AWS emulada real, não mocks:
```yaml
services:
  ministack:
    image: ministackorg/ministack:latest
    ports: ["4566:4566"]
```

**Stage 3: Build + Push** — publica no GitHub Container Registry com a tag do commit SHA. Rastreabilidade total — você sempre sabe qual commit gerou qual imagem:
```yaml
- uses: docker/build-push-action@v6
  with:
    tags: ghcr.io/.../trackflow-api:sha-${{ github.sha }}
    cache-from: type=gha   # cache entre runs — builds muito mais rápidos
```

**Stage 4: Deploy + Rollback automático**:
```yaml
- name: Atualizar imagem
  run: kubectl set image deployment/trackflow-api ...

- name: Rollback em caso de falha
  if: failure()
  run: kubectl rollout undo deployment/trackflow-api -n trackflow
```

---

## Passo 4 — Primeiro deploy

```bash
echo "# TrackFlow" >> README.md
git add README.md
git commit -m "ci: trigger first pipeline"
git push origin main
```

Acompanhe em: `https://github.com/J0wSSilva/Infra-as-code/actions`

Tempo esperado:
- Lint: ~30s
- Test: ~2min (MiniStack precisa subir)
- Build: ~3min (primeira vez; depois usa cache)
- Deploy: ~1min

---

## Passo 5 — Simule um rollback

```bash
# Introduz um bug proposital
cat >> app/trackflow/api/v1/endpoints/health.py << 'EOF'

raise RuntimeError("Bug intencional")
EOF

git add .
git commit -m "bug: teste de rollback"
git push origin main
```

O que acontece:
1. Lint passa (código Python válido)
2. Test **falha** — o teste de liveness retorna 500
3. Pipeline para — build e deploy não executam
4. Produção continua na versão anterior

Reverte:
```bash
git revert HEAD
git push origin main
```

---

## Passo 6 — Rollback manual de emergência

Se um deploy passou nos testes mas tá com problema em produção:

```bash
kubectl rollout history deployment/trackflow-api -n trackflow
kubectl rollout undo deployment/trackflow-api -n trackflow
kubectl rollout status deployment/trackflow-api -n trackflow
```

---

## ✅ Checkpoint

No GitHub Actions, todos os stages com ✅ verde:
```
✅ Lint      — ~30s
✅ Test      — ~2m
✅ Build     — ~3m
✅ Deploy    — ~1m
```

Confirme localmente qual imagem tá rodando:
```bash
kubectl get deployment trackflow-api -n trackflow \
  -o jsonpath='{.spec.template.spec.containers[0].image}'
# ghcr.io/J0wSSilva/Infra-as-code-api:sha-abc1234
```

---

**Próxima fase**: [Fase 9 — Demo e LinkedIn](./FASE-9-DEMO.md)
