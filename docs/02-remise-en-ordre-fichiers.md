# 02 — Remise en ordre des fichiers fournis

> Le jour J, les fichiers Dockerfile, docker-compose.yml et .gitlab-ci.yml
> seront "en désordre" (instructions mélangées). Ce guide te montre comment
> les remettre dans un ordre professionnel et fonctionnel.

---

## A. Dockerfile Python — Ordre standard

### ❌ Exemple désordonné (piège classique)

```dockerfile
COPY . .
RUN pip install -r requirements.txt
WORKDIR /app
ENV PYTHONUNBUFFERED=1
FROM python:3.11-slim
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
COPY requirements.txt .
ENV PYTHONDONTWRITEBYTECODE=1
```

### ✅ Ordre correct

```dockerfile
# 1. Image de base
FROM python:3.11-slim

# 2. Variables d'environnement
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# 3. Répertoire de travail
WORKDIR /app

# 4. Dépendances système (si nécessaires)
# RUN apt-get update && apt-get install -y --no-install-recommends gcc && rm -rf /var/lib/apt/lists/*

# 5. Copier les fichiers de dépendances AVANT le code (cache Docker)
COPY requirements.txt .

# 6. Installer les dépendances Python
RUN pip install --no-cache-dir -r requirements.txt

# 7. Copier le code applicatif
COPY . .

# 8. Utilisateur non-root (bonne pratique sécurité)
RUN adduser --disabled-password --gecos '' appuser
USER appuser

# 9. Port exposé (documentation)
EXPOSE 8000

# 10. Commande de démarrage
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### Règles mémo

| Ordre | Instruction | Pourquoi |
|-------|-------------|----------|
| 1     | `FROM`      | Toujours en premier |
| 2     | `ENV`       | Avant toute installation |
| 3     | `WORKDIR`   | Définir le contexte |
| 4     | `RUN apt-get` | Deps système avant Python |
| 5     | `COPY requirements.txt` | Avant le code → cache |
| 6     | `RUN pip install` | Juste après les requirements |
| 7     | `COPY . .` | Le code en dernier (changements fréquents) |
| 8     | `USER` | Non-root avant CMD |
| 9     | `EXPOSE` | Documentation uniquement |
| 10    | `CMD`/`ENTRYPOINT` | Toujours en dernier |

> **Piège le plus courant :** `COPY . .` avant `pip install` → rebuild complet
> à chaque modification de code (perd le cache Docker sur les dépendances).

---

## B. docker-compose.yml — Ordre standard

### ❌ Exemple désordonné

```yaml
services:
  app:
    ports:
      - "8000:8000"
    build: .
    volumes:
      - ./logs:/app/logs
    depends_on:
      - db
    environment:
      - DATABASE_URL=postgresql://user:pass@db:5432/mydb
  db:
    volumes:
      - pg_data:/var/lib/postgresql/data
    image: postgres:15-alpine
    environment:
      - POSTGRES_DB=mydb
      - POSTGRES_USER=user
      - POSTGRES_PASSWORD=pass

volumes:
pg_data:
```

### ✅ Ordre correct

```yaml
services:
  app:
    build: .                          # 1. Image/build
    image: myapp:latest               # 2. Nom image (optionnel)
    container_name: myapp             # 3. Nom container
    restart: unless-stopped           # 4. Politique de redémarrage
    depends_on:                       # 5. Dépendances
      db:
        condition: service_healthy
    environment:                      # 6. Variables d'env
      DATABASE_URL: postgresql://user:pass@db:5432/mydb
      PYTHONUNBUFFERED: "1"
    ports:                            # 7. Ports
      - "8000:8000"
    volumes:                          # 8. Volumes
      - ./logs:/app/logs
    networks:                         # 9. Réseaux
      - app-network

  db:
    image: postgres:15-alpine         # 1. Image
    container_name: mydb              # 2. Nom container
    restart: unless-stopped           # 3. Politique
    environment:                      # 4. Variables
      POSTGRES_DB: mydb
      POSTGRES_USER: user
      POSTGRES_PASSWORD: pass
    volumes:                          # 5. Volumes
      - pg_data:/var/lib/postgresql/data
    healthcheck:                      # 6. Health check
      test: ["CMD-SHELL", "pg_isready -U user -d mydb"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:                         # 7. Réseaux
      - app-network

volumes:
  pg_data:

networks:
  app-network:
    driver: bridge
```

### Règles mémo

- `build/image` → toujours en haut du service
- `depends_on` → avant `environment` (logique de démarrage)
- `environment` en format `KEY: value` (plus lisible que `- KEY=value`)
- `healthcheck` sur la DB → obligatoire avec `depends_on: condition: service_healthy`
- Volumes et réseaux **nommés** → persistance et lisibilité
- `restart: unless-stopped` → relance auto si crash

---

## C. .gitlab-ci.yml — Ordre des stages

### ❌ Exemple désordonné

```yaml
deploy:
  stage: deploy
  script:
    - docker compose up -d

lint:
  stage: lint
  script:
    - pip install ruff && ruff check .

stages:
  - test
  - deploy
  - lint

test:
  stage: test
  script:
    - pytest

build:
  stage: build
  script:
    - docker build -t app .
```

### ✅ Ordre correct

```yaml
# 1. Stages (en premier, ordre logique)
stages:
  - lint
  - test
  - build
  - security
  - deploy

# 2. Variables globales
variables:
  PIP_CACHE_DIR: "$CI_PROJECT_DIR/.cache/pip"
  DOCKER_IMAGE: "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA"

# 3. Cache global
cache:
  paths:
    - .cache/pip/

# 4. Jobs dans l'ordre des stages
lint:
  stage: lint
  # ...

test:
  stage: test
  # ...

build:
  stage: build
  # ...

security:
  stage: security
  # ...

deploy:
  stage: deploy
  # ...
```

### Règles mémo

| Ordre | Élément | Pourquoi |
|-------|---------|----------|
| 1     | `stages:` | Définir l'ordre global |
| 2     | `variables:` | Disponibles dans tous les jobs |
| 3     | `cache:` | Réduire les durées de build |
| 4     | Jobs | Dans l'ordre des stages |

> **Règle d'or :** les `stages:` doivent contenir TOUS les stages utilisés dans les jobs.
> Un job avec un stage non déclaré dans `stages:` provoque une erreur.

---

## D. Checklist rapide avant commit

```bash
# Valider Dockerfile
docker build -t test-build .
docker run --rm test-build python -c "import app"

# Valider docker-compose.yml
docker compose config   # vérifie la syntaxe YAML
docker compose up --build -d
docker compose ps       # tous les services UP
docker compose down

# Valider .gitlab-ci.yml (syntaxe)
# GitLab → CI/CD → Editor → Validate
# Ou en ligne : https://gitlab.com/-/ci/lint
```
