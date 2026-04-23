"""
Endpoint de Veículos — CRUD completo com paginação e filtros
"""
import uuid
from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, HTTPException, Depends, Query

from trackflow.schemas.schemas import VehicleCreate, VehicleResponse, VehicleUpdate, PaginatedResponse
from trackflow.api.v1.endpoints.auth import get_current_user
from trackflow.models.models import VehicleStatus

router = APIRouter()

# Estado em memória — exposto para permitir reset nos testes
_vehicles: dict[str, dict] = {}


def _reset():
    """Limpa o estado — usado nos testes para isolamento."""
    _vehicles.clear()


@router.post("/", response_model=VehicleResponse, status_code=201, summary="Cadastrar veículo")
async def create_vehicle(data: VehicleCreate, current_user: dict = Depends(get_current_user)):
    if any(v["plate"] == data.plate for v in _vehicles.values()):
        raise HTTPException(status_code=409, detail=f"Placa {data.plate} já cadastrada")
    vehicle = {
        "id": str(uuid.uuid4()),
        "plate": data.plate,
        "driver_name": data.driver_name,
        "status": VehicleStatus.OFFLINE,
        "created_at": datetime.now(timezone.utc),
    }
    _vehicles[vehicle["id"]] = vehicle
    return vehicle


@router.get("/", response_model=PaginatedResponse, summary="Listar veículos")
async def list_vehicles(
    page: int = Query(default=1, ge=1),
    size: int = Query(default=20, ge=1, le=100),
    status: Optional[VehicleStatus] = Query(default=None),
    current_user: dict = Depends(get_current_user),
):
    items = list(_vehicles.values())
    if status:
        items = [v for v in items if v["status"] == status]
    total = len(items)
    start = (page - 1) * size
    return {"items": items[start: start + size], "total": total, "page": page, "size": size,
            "pages": max(1, (total + size - 1) // size)}


@router.get("/{vehicle_id}", response_model=VehicleResponse, summary="Buscar veículo")
async def get_vehicle(vehicle_id: str, current_user: dict = Depends(get_current_user)):
    vehicle = _vehicles.get(vehicle_id)
    if not vehicle:
        raise HTTPException(status_code=404, detail="Veículo não encontrado")
    return vehicle


@router.patch("/{vehicle_id}", response_model=VehicleResponse, summary="Atualizar veículo")
async def update_vehicle(vehicle_id: str, data: VehicleUpdate, current_user: dict = Depends(get_current_user)):
    vehicle = _vehicles.get(vehicle_id)
    if not vehicle:
        raise HTTPException(status_code=404, detail="Veículo não encontrado")
    if data.driver_name is not None:
        vehicle["driver_name"] = data.driver_name
    if data.status is not None:
        vehicle["status"] = data.status
    return vehicle


@router.delete("/{vehicle_id}", status_code=204, summary="Remover veículo")
async def delete_vehicle(vehicle_id: str, current_user: dict = Depends(get_current_user)):
    if vehicle_id not in _vehicles:
        raise HTTPException(status_code=404, detail="Veículo não encontrado")
    del _vehicles[vehicle_id]
