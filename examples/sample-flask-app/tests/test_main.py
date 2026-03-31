"""
Tests de l'application Flask — EC03 CI/CD Toolkit
Tests unitaires et tests d'intégration API via Flask test client.
"""
import pytest

from app.main import app as flask_app


@pytest.fixture
def client():
    """Fixture : client de test Flask."""
    flask_app.config["TESTING"] = True
    with flask_app.test_client() as client:
        yield client


class TestHealth:
    """Tests de l'endpoint /health."""

    def test_health_returns_200(self, client):
        """L'endpoint /health doit retourner HTTP 200."""
        response = client.get("/health")
        assert response.status_code == 200

    def test_health_status_ok(self, client):
        """L'endpoint /health doit retourner status='ok'."""
        data = client.get("/health").get_json()
        assert data["status"] == "ok"

    def test_health_service_name(self, client):
        """L'endpoint /health doit retourner le bon nom de service."""
        data = client.get("/health").get_json()
        assert data["service"] == "sample-flask-app"

    def test_health_response_structure(self, client):
        """L'endpoint /health doit retourner les champs attendus."""
        data = client.get("/health").get_json()
        assert "status" in data
        assert "service" in data
        assert "version" in data


class TestRoot:
    """Tests de l'endpoint /."""

    def test_root_returns_200(self, client):
        """L'endpoint / doit retourner HTTP 200."""
        response = client.get("/")
        assert response.status_code == 200

    def test_root_has_message(self, client):
        """L'endpoint / doit retourner un message."""
        data = client.get("/").get_json()
        assert "message" in data


class TestItems:
    """Tests de l'endpoint /items/<item_id>."""

    def test_get_item_returns_200(self, client):
        """L'endpoint /items/1 doit retourner HTTP 200."""
        response = client.get("/items/1")
        assert response.status_code == 200

    def test_get_item_structure(self, client):
        """L'item retourné doit avoir les bons champs."""
        data = client.get("/items/42").get_json()
        assert data["id"] == 42
        assert "name" in data

    def test_get_item_id_in_name(self, client):
        """Le nom de l'item doit contenir l'ID."""
        data = client.get("/items/7").get_json()
        assert "7" in data["name"]
