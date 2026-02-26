FROM python:3.11-slim AS base

# Empêcher Python de générer des .pyc et activer un logging non bufferisé
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Répertoire de travail
WORKDIR /usr/src/app

# Installer dépendances système minimales (libpq pour Postgres)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Copier uniquement requirements pour profiter du cache Docker
COPY requirements.txt ./

# Installer les dépendances Python sans cache
RUN pip install --no-cache-dir -r requirements.txt

# Copier le reste du code de l'application
COPY . .

# Exposer le port de l’app Flask
EXPOSE 8080

# Commande de démarrage (version simple, Flask en debug désactivé dans ton code)
CMD ["python", "server.py"]
