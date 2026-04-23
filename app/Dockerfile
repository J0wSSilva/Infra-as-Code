# =============================================================================
# TrackFlow — Dockerfile Multi-Stage
# Stage 1 (builder): instala dependências
# Stage 2 (runtime): imagem final mínima sem ferramentas de build
# Resultado: imagem ~150MB vs ~800MB de uma imagem simples
# =============================================================================

# --- Stage 1: Builder ---
FROM python:3.12-slim AS builder

WORKDIR /build

# Instalar dependências de sistema para compilar pacotes Python
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Copiar e instalar dependências Python em um virtualenv isolado
COPY requirements.txt .
RUN python -m venv /opt/venv && \
    /opt/venv/bin/pip install --upgrade pip && \
    /opt/venv/bin/pip install --no-cache-dir -r requirements.txt


# --- Stage 2: Runtime ---
FROM python:3.12-slim AS runtime

# Usuário não-root por segurança (nunca rode como root em produção)
RUN groupadd -r trackflow && useradd -r -g trackflow trackflow

WORKDIR /app

# Copiar apenas o virtualenv do stage anterior (sem gcc, sem cache pip)
COPY --from=builder /opt/venv /opt/venv

# Copiar código da aplicação
COPY --chown=trackflow:trackflow . .

# Usar o Python do virtualenv
ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

USER trackflow

EXPOSE 8000

# Healthcheck interno do Docker (complementa o do Kubernetes)
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health/live')"

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "2"]
