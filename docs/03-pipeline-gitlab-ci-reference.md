# 03 — Pipeline GitLab CI — Référence complète

> Pipeline de référence pour une application Python sur GitLab self-hosted
> (VM Debian x64). Deux variantes : runner Docker et runner Shell.

---

## A. Vue d'ensemble du pipeline

```
lint ──► test ──► build ──► security ──► deploy
```

| Stage    | Objectif                              | Artefacts             |
|----------|---------------------------------------|-----------------------|
| lint     | Qualité du code (ruff/flake8)         | rapport lint          |
| test     | Tests unitaires + couverture          | junit.xml, coverage/  |
| build    | Construire l'image Docker             | image dans registry   |
| security | SAST + deps + scan image              | rapports JSON/HTML    |
| deploy   | Déploiement docker compose sur la VM  | —                     |

---

## B. Variables GitLab à configurer

Aller dans **Project → Settings → CI/CD → Variables** et créer :

| Variable              | Valeur exemple              | Protected | Masked |
|-----------------------|-----------------------------|-----------|--------|
| `CI_REGISTRY_USER`    | `gitlab-ci-token`           | non       | non    |
| `CI_REGISTRY_PASSWORD`| `$CI_JOB_TOKEN` (auto)      | non       | oui    |
| `DEPLOY_HOST`         | `192.168.56.101`            | non       | non    |
| `DEPLOY_USER`         | `debian`                    | non       | non    |
| `DEPLOY_DIR`          | `/srv/app`                  | non       | non    |
| `SSH_PRIVATE_KEY`     | clé SSH privée              | oui       | oui    |

> Sur la même VM : `DEPLOY_HOST` peut être `localhost` ou `127.0.0.1`  
> `SSH_PRIVATE_KEY` : uniquement si déploiement via SSH (runner docker)

---

## C. Pipeline runner Docker (`.gitlab-ci.yml.docker.template`)

Voir le fichier complet : [`templates/gitlab/.gitlab-ci.yml.docker.template`](../templates/gitlab/.gitlab-ci.yml.docker.template)

### Points clés

- Chaque job tourne dans un container Python ou Docker
- Le build image utilise Docker-in-Docker (`docker:dind`)
- Le déploiement se fait via SSH vers la VM

```yaml
# Exemple de job test (runner docker)
test:
  stage: test
  image: python:3.11-slim
  script:
    - pip install -r requirements.txt pytest pytest-cov
    - pytest --junit-xml=report.xml --cov=app --cov-report=xml
  artifacts:
    reports:
      junit: report.xml
      coverage_report:
        coverage_format: cobertura
        path: coverage.xml
  coverage: '/TOTAL.*\s+(\d+%)$/'
```

---

## D. Pipeline runner Shell (`.gitlab-ci.yml.shell.template`)

Voir le fichier complet : [`templates/gitlab/.gitlab-ci.yml.shell.template`](../templates/gitlab/.gitlab-ci.yml.shell.template)

### Points clés

- Tous les jobs tournent directement sur la VM (bash)
- Pas besoin de SSH pour le déploiement (même machine)
- Nécessite Python, pip, docker disponibles sur la VM

```yaml
# Exemple de job test (runner shell)
test:
  stage: test
  before_script:
    - python3 -m venv .venv
    - source .venv/bin/activate
    - pip install -r requirements.txt pytest pytest-cov
  script:
    - pytest --junit-xml=report.xml --cov=app --cov-report=xml
  after_script:
    - deactivate || true
  artifacts:
    reports:
      junit: report.xml
```

---

## E. Stage lint — détails

### Outils recommandés

| Outil    | Usage                           | Commande              |
|----------|---------------------------------|-----------------------|
| `ruff`   | Lint Python rapide (moderne)    | `ruff check .`        |
| `flake8` | Lint Python classique           | `flake8 .`            |
| `black`  | Formatage (vérif seulement)     | `black --check .`     |
| `isort`  | Ordre des imports               | `isort --check-only .`|

```yaml
lint:
  stage: lint
  script:
    - pip install ruff
    - ruff check . --output-format=junit > ruff-report.xml
  artifacts:
    reports:
      junit: ruff-report.xml
    when: always
```

---

## F. Stage test — détails

```yaml
test:
  stage: test
  script:
    - pytest tests/ -v
        --junit-xml=report.xml
        --cov=app
        --cov-report=xml:coverage.xml
        --cov-report=html:htmlcov/
        --cov-fail-under=70
  coverage: '/TOTAL.*\s+(\d+%)$/'
  artifacts:
    when: always
    reports:
      junit: report.xml
      coverage_report:
        coverage_format: cobertura
        path: coverage.xml
    paths:
      - htmlcov/
    expire_in: 1 week
```

---

## G. Stage build — détails

### Avec runner Docker (DinD)

```yaml
build:
  stage: build
  image: docker:24
  services:
    - docker:24-dind
  variables:
    DOCKER_TLS_CERTDIR: "/certs"
  before_script:
    - docker login -u "$CI_REGISTRY_USER" -p "$CI_REGISTRY_PASSWORD" "$CI_REGISTRY"
  script:
    - docker build -t "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA" .
    - docker build -t "$CI_REGISTRY_IMAGE:latest" .
    - docker push "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA"
    - docker push "$CI_REGISTRY_IMAGE:latest"
```

### Avec runner Shell

```yaml
build:
  stage: build
  script:
    - docker build -t "$CI_PROJECT_NAME:$CI_COMMIT_SHORT_SHA" .
    - docker tag "$CI_PROJECT_NAME:$CI_COMMIT_SHORT_SHA" "$CI_PROJECT_NAME:latest"
```

---

## H. Stage security — détails

```yaml
bandit:
  stage: security
  script:
    - pip install bandit
    - bandit -r app/ -f json -o bandit-report.json || true
  artifacts:
    paths:
      - bandit-report.json
    when: always

pip-audit:
  stage: security
  script:
    - pip install pip-audit
    - pip-audit -r requirements.txt -f json -o pip-audit-report.json || true
  artifacts:
    paths:
      - pip-audit-report.json
    when: always

trivy:
  stage: security
  script:
    - trivy image --format json --output trivy-report.json "$CI_PROJECT_NAME:latest" || true
  artifacts:
    paths:
      - trivy-report.json
    when: always
```

> `|| true` = ne pas faire échouer le pipeline sur les résultats de sécurité
> (stratégie "informative"). Retirer `|| true` pour un comportement bloquant.

---

## I. Stage deploy — détails

### Runner Shell (même VM)

```yaml
deploy:
  stage: deploy
  script:
    - cd "$DEPLOY_DIR"
    - docker compose pull || docker compose build
    - docker compose up -d --remove-orphans
    - docker compose ps
    - sleep 5
    - curl -f http://localhost:8000/health
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

### Runner Docker (SSH vers la VM)

```yaml
deploy:
  stage: deploy
  image: alpine:latest
  before_script:
    - apk add --no-cache openssh-client
    - eval $(ssh-agent -s)
    - echo "$SSH_PRIVATE_KEY" | ssh-add -
    - mkdir -p ~/.ssh && chmod 700 ~/.ssh
    - ssh-keyscan "$DEPLOY_HOST" >> ~/.ssh/known_hosts
  script:
    - ssh "$DEPLOY_USER@$DEPLOY_HOST" "
        cd $DEPLOY_DIR &&
        docker compose pull &&
        docker compose up -d --remove-orphans &&
        docker compose ps
      "
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

---

## J. Règles `rules:` fréquentes

```yaml
# Seulement sur main
rules:
  - if: $CI_COMMIT_BRANCH == "main"

# Seulement sur les MR
rules:
  - if: $CI_PIPELINE_SOURCE == "merge_request_event"

# Toutes les branches sauf main
rules:
  - if: $CI_COMMIT_BRANCH != "main"

# Toujours (défaut)
rules:
  - when: always

# Manuel sur main
rules:
  - if: $CI_COMMIT_BRANCH == "main"
    when: manual
```
