"""
Factory da aplicação — cria e configura a instância FastAPI
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded
from prometheus_fastapi_instrumentator import Instrumentator

from trackflow.api.v1.endpoints import vehicles, events, routes, auth, health
from trackflow.core.config import settings


def create_app() -> FastAPI:
    app = FastAPI(
        title="TrackFlow API",
        description="""
## API de Rastreamento Logístico em Tempo Real

Processa eventos de localização de frotas, calcula ETAs e expõe métricas operacionais.

### Funcionalidades
- 🚛 Rastreamento de veículos em tempo real
- 📍 Histórico de rotas com paginação
- ⚡ Cache Redis para última posição conhecida
- 🔐 Autenticação JWT + OAuth2
- 📊 Métricas Prometheus em `/metrics`
        """,
        version="1.0.0",
        docs_url="/docs",
        redoc_url="/redoc",
        openapi_url="/openapi.json",
    )

    # Rate limiting — 100 requests/minuto por IP
    limiter = Limiter(key_func=get_remote_address, default_limits=["100/minute"])
    app.state.limiter = limiter
    app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

    # CORS
    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_methods=["*"],
        allow_headers=["*"],
    )

    # Prometheus metrics — expõe /metrics automaticamente
    Instrumentator(
        should_group_status_codes=True,
        should_ignore_untemplated=True,
        should_respect_env_var=True,
        should_instrument_requests_inprogress=True,
        excluded_handlers=["/metrics", "/health/live", "/health/ready"],
    ).instrument(app).expose(app)

    # Routers
    app.include_router(auth.router,     prefix="/api/v1/auth",     tags=["auth"])
    app.include_router(vehicles.router, prefix="/api/v1/vehicles", tags=["vehicles"])
    app.include_router(events.router,   prefix="/api/v1/events",   tags=["events"])
    app.include_router(routes.router,   prefix="/api/v1/routes",   tags=["routes"])
    app.include_router(health.router,   prefix="/health",          tags=["health"])

    return app
