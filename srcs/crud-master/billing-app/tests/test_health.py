import os
import sys
import pytest

# Ajouter la racine du projet au PYTHONPATH
PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)

# Fournir des variables d'env minimales pour l'import du module billing
os.environ.setdefault("BILLING_DB_URL", "sqlite:///:memory:")
os.environ.setdefault("RABBITMQ_URL", "amqp://guest:guest@localhost:5672/")
os.environ.setdefault("RABBITMQ_QUEUE", "billing-queue")

from app.server import consume_forever  # vérifie qu'on peut importer le module

def test_import_consumer():
    # Test très simple : le module s'importe et expose consume_forever
    assert callable(consume_forever)
