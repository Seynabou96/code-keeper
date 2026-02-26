FROM python:3.11-slim AS base

# Bonnes pratiques Python dans un container
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Répertoire de travail
WORKDIR /usr/src/app

# Dépendances système minimales (si besoin de libpq pour d'éventuels drivers DB)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Créer le répertoire de logs attendu par l'app
RUN mkdir -p /var/lib/api_gateway_app/logs

# Copier les dépendances Python en premier pour optimiser le cache
COPY requirements.txt ./

RUN pip install --no-cache-dir -r requirements.txt

# Copier le reste du code
COPY . .

# Port HTTP par défaut (même si Flask lit EXPOSED_PORT via env)
EXPOSE 3000

# Commande de démarrage
CMD ["python", "server.py"]
