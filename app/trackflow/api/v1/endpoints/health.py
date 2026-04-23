"""
Health checks — usados pelo Kubernetes para liveness e readiness probes
/health/live  → liveness:  "o processo está vivo?"
/health/ready → readiness: "o processo está pronto para receber tráfego?"
"""
from fastapi import APIRouter
from pydantic import BaseModel

router = APIRouter()


class HealthResponse(BaseModel):
    status: str
    version: str = "1.0.0"


@router.get("/live", response_model=HealthResponse, summary="Liveness probe")
async def liveness():
    """Kubernetes chama isso a cada 20s. Se retornar 200, o pod está vivo."""
    return {"status": "ok"}


@router.get("/ready", response_model=HealthResponse, summary="Readiness probe")
async def readiness():
    """
    Kubernetes chama isso antes de enviar tráfego.
    Aqui você pode checar conexão com DB, Redis, etc.
    """
    # TODO: adicionar checagem real de DB e Redis
    return {"status": "ready"}
