# Sample FastAPI App — EC03 CI/CD Toolkit

Application FastAPI minimale servant d'exemple pour valider les templates CI/CD.

## Lancer en local

```bash
# Avec Docker Compose
docker compose up --build

# Tester
curl http://localhost:8000/health
curl http://localhost:8000/
curl http://localhost:8000/items/1
```

## Lancer les tests

```bash
pip install -r requirements.txt pytest pytest-cov
pytest tests/ -v --cov=app --cov-report=term-missing
```

## Endpoints

| Méthode | URL            | Description              |
|---------|----------------|--------------------------|
| GET     | `/health`      | Santé de l'application   |
| GET     | `/`            | Page d'accueil           |
| GET     | `/items/{id}`  | Récupérer un item        |

## Documentation interactive

Une fois l'app lancée :
- Swagger UI : http://localhost:8000/docs
- ReDoc : http://localhost:8000/redoc
