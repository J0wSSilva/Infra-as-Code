# TrackFlow — Do Zero ao Kubernetes em Produção Local

**Por Você** | 📅 Abril 2026 | 🔧 FastAPI · Kubernetes · Terraform · Ansible · MiniStack

---

Cansado de ver tutorial de DevOps que funciona só no computador do autor? Eu também.

Esse aqui eu montei, quebrei, consertei e testei no meu próprio WSL2 com 12GB de RAM. Cada erro que você vai encontrar, eu já encontrei antes. Cada "pegadinha" que eu menciono, eu levei na cara.

O projeto é o **TrackFlow** — uma API de rastreamento logístico em tempo real com stack DevOps completa. A ideia é simples: montar localmente o equivalente a ~$300/mês de infraestrutura AWS, de graça, usando MiniStack como emulador.

---

## Por onde começar

Siga as fases em ordem. Sério. Eu sei que você quer pular direto pro Kubernetes, mas se o ambiente não tiver configurado direito, você vai perder 2 horas debugando coisa que não tem nada a ver com k8s.

- [Fase 2 — Setup WSL + MiniStack](./FASE-2-SETUP.md) ← **comece aqui**
- [Fase 3 — Terraform](./FASE-3-TERRAFORM.md)
- [Fase 4 — Ansible](./FASE-4-ANSIBLE.md)
- [Fase 5 — Kubernetes](./FASE-5-KUBERNETES.md)
- [Fase 6 — FastAPI](./FASE-6-FASTAPI.md)
- [Fase 7 — Observabilidade](./FASE-7-OBSERVABILIDADE.md)
- [Fase 8 — CI/CD](./FASE-8-CICD.md)
- [Fase 9 — Demo e LinkedIn](./FASE-9-DEMO.md)

---

## A regra que eu sigo

Cada fase tem um checkpoint no final. **Não avance sem passar nele.** Aprendi isso da pior forma — fui direto pro Kubernetes sem validar o Terraform e passei 3 horas achando que o problema era no k8s quando era o MiniStack que não tinha subido direito.

Checkpoint falhou? Fica na fase. Resolve. Depois avança.

---

**Sobre mim**: Desenvolvedor DevOps em evolução, apaixonado por automação e por montar ambientes que realmente funcionam. Criei esse projeto pra ter algo concreto pra mostrar em entrevista — e acabou virando o projeto que mais aprendi na vida. 🚀
