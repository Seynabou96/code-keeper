import os
import sys
import pytest

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)

# Variables d'env minimales pour l'import
os.environ.setdefault("INVENTORY_API_URL", "http://inventory-app")
os.environ.setdefault("RABBITMQ_QUEUE", "billing-queue")
os.environ.setdefault("EXPOSED_PORT", "8080")
os.environ.setdefault("RABBITMQ_USER", "guest")
os.environ.setdefault("RABBITMQ_PASSWORD", "guest")
os.environ.setdefault("RABBITMQ_HOST", "localhost")

from app.server import app  # import de l'app

@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client

def test_health_ok(client):
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.get_json() == {"status": "ok"}
