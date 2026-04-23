"""
Endpoint de Rotas — calcula ETA e histórico de rotas
"""
from fastapi import APIRouter, Depends
from trackflow.api.v1.endpoints.auth import get_current_user

router = APIRouter()


@router.get("/eta/{vehicle_id}", summary="Calcular ETA")
async def get_eta(
    vehicle_id: str,
    dest_lat: float,
    dest_lon: float,
    current_user: dict = Depends(get_current_user),
):
    """
    Calcula o ETA (Estimated Time of Arrival) baseado na velocidade atual.
    Em produção: integrar com Google Maps Distance Matrix API ou OSRM.
    """
    return {
        "vehicle_id": vehicle_id,
        "destination": {"latitude": dest_lat, "longitude": dest_lon},
        "eta_minutes": 42,  # Placeholder — integrar com serviço de roteamento
        "distance_km": 18.5,
    }
