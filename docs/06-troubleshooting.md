# 06 — Troubleshooting (Erreurs classiques)

> Solutions aux problèmes les plus courants rencontrés avec le pipeline CI/CD.

---

## A. Pipeline "stuck" (jobs en attente, ne démarrent jamais)

### Symptôme
Les jobs restent en état "pending" indéfiniment.

### Causes et solutions

**1. Aucun runner disponible**
```bash
# Vérifier l'état du runner
sudo systemctl status gitlab-runner
sudo gitlab-runner list

# Relancer si arrêté
sudo systemctl restart gitlab-runner
```

**2. Tags non correspondants**
```yaml
# Le job exige un tag que le runner n'a pas
test:
  tags:
    - docker     # ← le runner doit avoir ce tag
```
Solution : retirer les `tags:` du job, ou ajouter le tag au runner.

**3. Runner en mode "protected" uniquement**
```
GitLab → Project → Settings → CI/CD → Runners
→ Décocher "Protected" sur le runner
```

**4. Runner "locked to current project"**
```
GitLab → Admin Area → Runners → [le runner] → Décocher "Lock to current projects"
```

---

## B. Erreur Docker : "Cannot connect to the Docker daemon"

### Runner Docker (DinD)

```yaml
# S'assurer d'avoir les bonnes variables
variables:
  DOCKER_TLS_CERTDIR: "/certs"
  DOCKER_HOST: tcp://docker:2376

services:
  - docker:24-dind
```

Si le problème persiste :
```yaml
# Désactiver TLS (moins sécurisé mais fonctionne)
variables:
  DOCKER_TLS_CERTDIR: ""
  DOCKER_HOST: tcp://docker:2375
```

### Runner Shell

```bash
# L'utilisateur gitlab-runner doit être dans le groupe docker
sudo usermod -aG docker gitlab-runner
sudo systemctl restart gitlab-runner

# Tester
sudo -u gitlab-runner docker ps
```

---

## C. Erreur "Permission denied" dans les jobs Shell

```bash
# Donner les droits nécessaires à gitlab-runner
sudo chown -R gitlab-runner:gitlab-runner /srv/app
sudo chmod -R 755 /srv/app

# Ou ajouter gitlab-runner aux sudoers (non recommandé en prod)
echo "gitlab-runner ALL=(ALL) NOPASSWD: /usr/bin/docker" | sudo tee /etc/sudoers.d/gitlab-runner
```

---

## D. Erreur "ModuleNotFoundError" dans les tests

### Cause
Le code n'est pas dans le PYTHONPATH.

### Solution

```yaml
test:
  script:
    - pip install -e .    # installer le projet en mode éditable
    # OU
    - PYTHONPATH=. pytest tests/
```

Ou dans le Dockerfile / conftest.py :
```python
# conftest.py à la racine
import sys
sys.path.insert(0, ".")
```

---

## E. Docker Compose : "Service 'app' failed to build"

### Vérifier d'abord en local

```bash
docker compose build --no-cache 2>&1 | tail -30
```

### Causes fréquentes

**1. Fichier requirements.txt absent**
```bash
ls requirements.txt   # vérifier qu'il existe
```

**2. Erreur dans les instructions Dockerfile**
```bash
docker build -t test . 2>&1 | grep -E "ERROR|error|Step"
```

**3. Problème réseau (pas accès à PyPI)**
```bash
# Test réseau
docker run --rm python:3.11-slim pip install requests
```

---

## F. Erreur de connexion à la DB dans l'app

### Symptôme
L'app démarre mais crashe avec `Connection refused` ou `FATAL: database "xxx" does not exist`.

### Solutions

**1. La DB met du temps à démarrer**
```yaml
# Ajouter depends_on avec healthcheck
depends_on:
  db:
    condition: service_healthy
```

**2. Vérifier le healthcheck**
```bash
docker compose ps   # vérifier que db est "healthy" et pas "starting"
docker compose logs db
```

**3. Variables d'environnement incorrectes**
```bash
docker compose exec app env | grep DATABASE
```

---

## G. Erreur "Port already in use"

```bash
# Trouver le process qui utilise le port
sudo ss -tlnp | grep 8000
# ou
sudo lsof -i :8000

# Tuer le process
sudo kill -9 <PID>

# Ou arrêter les containers
docker compose down
docker ps -a | grep 8000
```

---

## H. "Image not found" après docker build

```bash
# Lister les images locales
docker images | grep -i <nom-projet>

# Si le build a réussi mais l'image est introuvable
docker images -a   # voir toutes les images, même sans tag

# Retagger si nécessaire
docker tag <image-id> myapp:latest
```

---

## I. SSH : "Host key verification failed" dans le déploiement

```yaml
# Dans le job deploy, scanner les clés AVANT la connexion
before_script:
  - ssh-keyscan -H "$DEPLOY_HOST" >> ~/.ssh/known_hosts
  # OU désactiver la vérification (non recommandé)
  - echo "StrictHostKeyChecking no" > ~/.ssh/config
```

---

## J. GitLab Registry : "unauthorized: authentication required"

```yaml
before_script:
  - docker login -u "$CI_REGISTRY_USER" -p "$CI_REGISTRY_PASSWORD" "$CI_REGISTRY"
```

Variables automatiques GitLab :
- `$CI_REGISTRY` = `registry.gitlab.example.com`
- `$CI_REGISTRY_USER` = `gitlab-ci-token`
- `$CI_REGISTRY_PASSWORD` = token de job (automatique)

---

## K. `pip install` très lent en CI

```yaml
# Configurer le cache pip
variables:
  PIP_CACHE_DIR: "$CI_PROJECT_DIR/.cache/pip"

cache:
  key: "$CI_COMMIT_REF_SLUG"
  paths:
    - .cache/pip/

# OU : utiliser --no-deps si les dépendances sont stables
# OU : utiliser un miroir PyPI interne
```

---

## L. Tests pytest : "No tests ran"

```bash
# Vérifier que pytest trouve les tests
pytest --collect-only

# Vérifier la structure attendue
ls tests/
# Doit contenir : test_*.py ou *_test.py

# Vérifier conftest.py si utilisé
cat conftest.py
```

---

## M. Health check de l'app : "Connection refused"

```bash
# 1. L'app est-elle vraiment démarrée ?
docker compose ps
docker compose logs app | tail -20

# 2. L'app écoute-t-elle sur 0.0.0.0 et non 127.0.0.1 ?
# Dans Dockerfile/CMD :
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
#                                         ↑ obligatoire pour accès externe

# 3. Le port est-il bien mappé ?
docker compose ps   # vérifier la colonne PORTS
```

---

## N. Variables GitLab non injectées dans le job

```yaml
# Dans le job, afficher les variables pour debug (à retirer en prod !)
script:
  - env | sort | grep -E "DATABASE|SECRET|DEPLOY"
```

Vérifier dans GitLab → Settings → CI/CD → Variables :
- La variable est "enabled" (cocher)
- Pour un runner Shell, vérifier que la variable n'est pas "protected" si la branche n'est pas protégée
