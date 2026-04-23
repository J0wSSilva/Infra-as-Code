"""
Testes da API TrackFlow — 100% isolados, sem estado compartilhado entre testes
"""
import os
import pytest
from fastapi.testclient import TestClient
from trackflow.app import create_app
from trackflow.api.v1.endpoints import vehicles as vehicles_module
from trackflow.api.v1.endpoints import events as events_module

# Força senhas de teste via env var antes de importar o app
os.environ.setdefault("DEMO_ADMIN_PASSWORD", "test-admin-pass")
os.environ.setdefault("DEMO_VIEWER_PASSWORD", "test-viewer-pass")
os.environ.setdefault("JWT_SECRET_KEY", "test-jwt-secret-key-for-tests-only")
os.environ.setdefault("DB_PASSWORD", "test-db-pass")

app = create_app()
client = TestClient(app)


@pytest.fixture(autouse=True)
def reset_state():
    """Limpa o estado em memória antes de cada teste — garante isolamento total."""
    vehicles_module._reset()
    events_module._reset()
    yield
    vehicles_module._reset()
    events_module._reset()


@pytest.fixture
def auth_token():
    password = os.environ["DEMO_ADMIN_PASSWORD"]
    resp = client.post("/api/v1/auth/token", data={"username": "admin", "password": password})
    assert resp.status_code == 200
    return resp.json()["access_token"]


@pytest.fixture
def auth_headers(auth_token):
    return {"Authorization": f"Bearer {auth_token}"}


@pytest.fixture
def vehicle_id(auth_headers):
    resp = client.post("/api/v1/vehicles/", json={
        "plate": "TST-0001",
        "driver_name": "Test Driver",
    }, headers=auth_headers)
    assert resp.status_code == 201, f"Falhou criar veículo: {resp.json()}"
    return resp.json()["id"]


# --- Health ---
def test_liveness():
    assert client.get("/health/live").status_code == 200

def test_readiness():
    assert client.get("/health/ready").status_code == 200


# --- Auth ---
def test_login_success():
    resp = client.post("/api/v1/auth/token", data={"username": "admin", "password": os.environ["DEMO_ADMIN_PASSWORD"]})
    assert resp.status_code == 200
    assert "access_token" in resp.json()
    assert resp.json()["token_type"] == "bearer"

def test_login_wrong_password():
    resp = client.post("/api/v1/auth/token", data={"username": "admin", "password": "definitely-wrong"})
    assert resp.status_code == 401

def test_protected_endpoint_without_token():
    assert client.get("/api/v1/vehicles/").status_code == 401


# --- Vehicles ---
def test_create_vehicle(auth_headers):
    resp = client.post("/api/v1/vehicles/", json={"plate": "ABC-1234", "driver_name": "João Silva"}, headers=auth_headers)
    assert resp.status_code == 201
    assert resp.json()["plate"] == "ABC-1234"
    assert resp.json()["status"] == "offline"

def test_create_vehicle_duplicate_plate(auth_headers):
    client.post("/api/v1/vehicles/", json={"plate": "DUP-0001", "driver_name": "Driver A"}, headers=auth_headers)
    resp = client.post("/api/v1/vehicles/", json={"plate": "DUP-0001", "driver_name": "Driver B"}, headers=auth_headers)
    assert resp.status_code == 409

def test_list_vehicles(auth_headers, vehicle_id):
    resp = client.get("/api/v1/vehicles/", headers=auth_headers)
    assert resp.status_code == 200
    data = resp.json()
    assert data["total"] >= 1
    assert "items" in data

def test_get_vehicle(auth_headers, vehicle_id):
    resp = client.get(f"/api/v1/vehicles/{vehicle_id}", headers=auth_headers)
    assert resp.status_code == 200
    assert resp.json()["id"] == vehicle_id

def test_get_vehicle_not_found(auth_headers):
    assert client.get("/api/v1/vehicles/nonexistent-id", headers=auth_headers).status_code == 404

def test_update_vehicle(auth_headers, vehicle_id):
    resp = client.patch(f"/api/v1/vehicles/{vehicle_id}", json={"status": "active"}, headers=auth_headers)
    assert resp.status_code == 200
    assert resp.json()["status"] == "active"

def test_delete_vehicle(auth_headers):
    resp = client.post("/api/v1/vehicles/", json={"plate": "DEL-9999", "driver_name": "Del Driver"}, headers=auth_headers)
    vid = resp.json()["id"]
    assert client.delete(f"/api/v1/vehicles/{vid}", headers=auth_headers).status_code == 204
    assert client.get(f"/api/v1/vehicles/{vid}", headers=auth_headers).status_code == 404


# --- Events ---
def test_create_event(auth_headers, vehicle_id):
    resp = client.post("/api/v1/events/", json={
        "vehicle_id": vehicle_id,
        "latitude": -23.5505,
        "longitude": -46.6333,
        "speed_kmh": 60.0,
        "heading": 180.0,
    }, headers=auth_headers)
    assert resp.status_code == 201
    assert resp.json()["vehicle_id"] == vehicle_id

def test_create_event_invalid_latitude(auth_headers, vehicle_id):
    resp = client.post("/api/v1/events/", json={
        "vehicle_id": vehicle_id,
        "latitude": 999.0,
        "longitude": -46.6333,
    }, headers=auth_headers)
    assert resp.status_code == 422

def test_list_events(auth_headers, vehicle_id):
    client.post("/api/v1/events/", json={
        "vehicle_id": vehicle_id, "latitude": -23.5, "longitude": -46.6
    }, headers=auth_headers)
    resp = client.get(f"/api/v1/events/?vehicle_id={vehicle_id}", headers=auth_headers)
    assert resp.status_code == 200
    assert resp.json()["total"] >= 1

def test_latest_position(auth_headers, vehicle_id):
    client.post("/api/v1/events/", json={
        "vehicle_id": vehicle_id, "latitude": -23.5, "longitude": -46.6
    }, headers=auth_headers)
    resp = client.get(f"/api/v1/events/latest/{vehicle_id}", headers=auth_headers)
    assert resp.status_code == 200
    assert "latitude" in resp.json()

def test_latest_position_not_found(auth_headers):
    assert client.get("/api/v1/events/latest/no-vehicle", headers=auth_headers).status_code == 404


# --- Docs ---
def test_swagger_docs_available():
    assert client.get("/docs").status_code == 200

def test_openapi_schema():
    resp = client.get("/openapi.json")
    assert resp.status_code == 200
    assert resp.json()["info"]["title"] == "TrackFlow API"
