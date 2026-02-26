import os
import sys
import pytest

# Ajouter la racine du projet au PYTHONPATH
PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)

# Forcer une URL de DB valide pour la CI, mais sans l'utiliser
os.environ.setdefault("INVENTORY_DB_URL", "sqlite:///:memory:")

from app.server import app  # import de l'app seulement

@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client

def test_health_ok(client):
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.data == b"OK"
