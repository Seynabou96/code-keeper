FROM python:3.11-slim AS base

# Empêcher Python de créer des .pyc et activer les logs non bufferisés
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Répertoire de travail
WORKDIR /usr/src/app

# Dépendances système minimales pour Postgres (libpq)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Copier les dépendances Python en premier pour optimiser le cache
COPY requirements.txt ./

RUN pip install --no-cache-dir -r requirements.txt

# Copier le reste du code
COPY . .

# Pas besoin d'exposer de port ici : c'est un worker RabbitMQ, pas une API HTTP

# Commande de démarrage : ton consumer
CMD ["python", "server.py"]
