"""
Schemas Pydantic — validação de entrada e serialização de saída
"""
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field, field_validator, ConfigDict
from trackflow.models.models import VehicleStatus


# --- Vehicle ---
class VehicleCreate(BaseModel):
    plate: str = Field(..., min_length=7, max_length=10)
    driver_name: str = Field(..., min_length=1, max_length=100)

class VehicleResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    plate: str
    driver_name: str
    status: VehicleStatus
    created_at: datetime

class VehicleUpdate(BaseModel):
    driver_name: Optional[str] = None
    status: Optional[VehicleStatus] = None


# --- Location Event ---
class LocationEventCreate(BaseModel):
    vehicle_id: str
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    speed_kmh: float = Field(default=0.0, ge=0, le=300)
    heading: float = Field(default=0.0, ge=0, le=360)

    @field_validator("latitude")
    @classmethod
    def validate_brazil_bounds(cls, v: float) -> float:
        if not (-33.75 <= v <= 5.27):
            raise ValueError("Latitude fora dos limites do Brasil")
        return v

class LocationEventResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    vehicle_id: str
    latitude: float
    longitude: float
    speed_kmh: float
    heading: float
    timestamp: datetime


# --- Paginação ---
class PaginatedResponse(BaseModel):
    items: list
    total: int
    page: int
    size: int
    pages: int


# --- Auth ---
class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int

class LoginRequest(BaseModel):
    username: str
    password: str
