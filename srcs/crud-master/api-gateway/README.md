# inventory-app
# (Remplacer par : billing-app / api-gateway selon le repo)

> Microservice Python — partie du projet Code Keeper.
> CI/CD pipeline automatisé via GitLab CE.

---

## Description

**inventory-app** est un serveur Python Flask qui gère l'inventaire de produits.
Il est connecté à une base de données PostgreSQL et expose une API REST.

<!-- Pour billing-app :
billing-app est un serveur Python qui gère la facturation.
Il est connecté à PostgreSQL et consomme les messages d'une queue RabbitMQ.
-->

<!-- Pour api-gateway :
api-gateway est un serveur Python qui fait office de point d'entrée unique.
Il route les requêtes vers inventory-app et billing-app.
-->

---

## Stack

| Composant | Technologie |
|-----------|-------------|
| Application | Python 3.11 / Flask |
| Base de données | PostgreSQL |
| Containerisation | Docker |
| Registry | AWS ECR |
| Déploiement | AWS ECS |
| Tests | pytest |
| Scan code | Bandit |
| Scan image | Trivy |

---

## CI/CD Pipeline

```
push to main (protected)
       │
       ▼
   BUILD       pip install -r requirements.txt
       │
       ▼
   TEST        pytest tests/ -v
       │
       ▼
   SCAN        bandit -r app/ + trivy image
       │
       ▼
 CONTAINERIZE  docker build + push to ECR
       │
       ▼
DEPLOY STAGING aws ecs update-service (staging)
       │
       ▼
  APPROVAL ✋  Manuel — validation staging
       │
       ▼
 DEPLOY PROD   aws ecs update-service + wait (zero downtime)
```

---

## Variables CI/CD requises

Ces variables sont injectées automatiquement via Ansible (`gitlab_projects.yml`) :

| Variable | Description | Protected | Masked |
|----------|-------------|-----------|--------|
| `AWS_ACCESS_KEY_ID` | AWS access key | ✅ | ✅ |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key | ✅ | ✅ |
| `AWS_DEFAULT_REGION` | AWS region | ✅ | ✅ |
| `AWS_ACCOUNT_ID` | AWS account ID | ✅ | ✅ |
| `IMAGE_TAG` | Docker image tag | ❌ | ❌ |

---

## Structure

```
inventory-app/
├── app/
│   ├── Dockerfile
│   ├── server.py
│   ├── requirements.txt
│   └── healthcheck.py
├── inventory-database/
│   ├── Dockerfile
│   └── entrypoint.sh
├── tests/
│   └── test_health.py
└── .gitlab-ci.yml
```

---

## Lancer localement

```bash
# Build
docker build -t inventory-app app/

# Run
docker run -p 5000:5000 inventory-app

# Test
pytest tests/ -v
```