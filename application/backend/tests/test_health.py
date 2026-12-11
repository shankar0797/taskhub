import os

# Set a test-only database URL before importing the application.
os.environ.setdefault(
    "DATABASE_URL",
    "postgresql://test:test@localhost:5432/test_db"
)

from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_health_endpoint():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"
