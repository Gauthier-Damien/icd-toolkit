"""
Tests de l'application FastAPI — EC03 CI/CD Toolkit
Tests unitaires et tests d'intégration API via TestClient.
"""
import pytest
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


class TestHealth:
    """Tests de l'endpoint /health."""

    def test_health_returns_200(self):
        """L'endpoint /health doit retourner HTTP 200."""
        response = client.get("/health")
        assert response.status_code == 200

    def test_health_status_ok(self):
        """L'endpoint /health doit retourner status='ok'."""
        response = client.get("/health")
        data = response.json()
        assert data["status"] == "ok"

    def test_health_service_name(self):
        """L'endpoint /health doit retourner le bon nom de service."""
        response = client.get("/health")
        data = response.json()
        assert data["service"] == "sample-fastapi-app"

    def test_health_response_structure(self):
        """L'endpoint /health doit retourner les champs attendus."""
        response = client.get("/health")
        data = response.json()
        assert "status" in data
        assert "service" in data
        assert "version" in data


class TestRoot:
    """Tests de l'endpoint /."""

    def test_root_returns_200(self):
        """L'endpoint / doit retourner HTTP 200."""
        response = client.get("/")
        assert response.status_code == 200

    def test_root_has_message(self):
        """L'endpoint / doit retourner un message."""
        response = client.get("/")
        data = response.json()
        assert "message" in data


class TestItems:
    """Tests de l'endpoint /items/{item_id}."""

    def test_get_item_returns_200(self):
        """L'endpoint /items/1 doit retourner HTTP 200."""
        response = client.get("/items/1")
        assert response.status_code == 200

    def test_get_item_structure(self):
        """L'item retourné doit avoir les bons champs."""
        response = client.get("/items/42")
        data = response.json()
        assert data["id"] == 42
        assert "name" in data

    def test_get_item_id_in_name(self):
        """Le nom de l'item doit contenir l'ID."""
        response = client.get("/items/7")
        data = response.json()
        assert "7" in data["name"]
