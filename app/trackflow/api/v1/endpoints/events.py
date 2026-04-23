"""
Endpoint de Eventos de Localização
Recebe coordenadas GPS e publica na fila SQS (MiniStack/AWS)
"""
import uuid
import json
from datetime import datetime, timezone
from fastapi import APIRouter, HTTPException, Depends, Query

from trackflow.schemas.schemas import LocationEventCreate, LocationEventResponse, PaginatedResponse
from trackflow.api.v1.endpoints.auth import get_current_user
from trackflow.core.config import settings

router = APIRouter()

_events: list[dict] = []


def _reset():
    _events.clear()


def _get_sqs_client():
    try:
        import boto3
        return boto3.client(
            "sqs",
            endpoint_url=settings.AWS_ENDPOINT_URL,
            region_name=settings.AWS_DEFAULT_REGION,
            aws_access_key_id=settings.AWS_ACCESS_KEY_ID,
            aws_secret_access_key=settings.AWS_SECRET_ACCESS_KEY,
        )
    except Exception:
        return None


@router.post("/", response_model=LocationEventResponse, status_code=201,
             summary="Registrar evento de localização")
async def create_event(data: LocationEventCreate, current_user: dict = Depends(get_current_user)):
    event = {
        "id": str(uuid.uuid4()),
        "vehicle_id": data.vehicle_id,
        "latitude": data.latitude,
        "longitude": data.longitude,
        "speed_kmh": data.speed_kmh,
        "heading": data.heading,
        "timestamp": datetime.now(timezone.utc),
    }
    _events.append(event)

    # Publicar no SQS — falha silenciosa se MiniStack não estiver disponível
    try:
        sqs = _get_sqs_client()
        if sqs:
            queue_url = sqs.get_queue_url(QueueName=settings.SQS_QUEUE_NAME)["QueueUrl"]
            sqs.send_message(
                QueueUrl=queue_url,
                MessageBody=json.dumps({**event, "timestamp": event["timestamp"].isoformat()}),
            )
    except Exception:
        pass

    return event


@router.get("/", response_model=PaginatedResponse, summary="Listar eventos")
async def list_events(
    vehicle_id: str = Query(..., description="ID do veículo"),
    page: int = Query(default=1, ge=1),
    size: int = Query(default=50, ge=1, le=200),
    current_user: dict = Depends(get_current_user),
):
    items = sorted(
        [e for e in _events if e["vehicle_id"] == vehicle_id],
        key=lambda x: x["timestamp"], reverse=True
    )
    total = len(items)
    start = (page - 1) * size
    return {"items": items[start: start + size], "total": total, "page": page, "size": size,
            "pages": max(1, (total + size - 1) // size)}


@router.get("/latest/{vehicle_id}", response_model=LocationEventResponse,
            summary="Última posição do veículo")
async def get_latest_position(vehicle_id: str, current_user: dict = Depends(get_current_user)):
    vehicle_events = [e for e in _events if e["vehicle_id"] == vehicle_id]
    if not vehicle_events:
        raise HTTPException(status_code=404, detail="Nenhum evento encontrado para este veículo")
    return max(vehicle_events, key=lambda x: x["timestamp"])
