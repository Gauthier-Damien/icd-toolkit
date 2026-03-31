# 05 — Déploiement sur la VM (docker compose)

> Stratégies de déploiement sur une VM Debian avec GitLab self-hosted.
> Deux approches : runner Shell (déploiement direct) et runner Docker (via SSH).

---

## A. Stratégie générale

Sur une VM d'examen avec GitLab self-hosted :
- L'application doit tourner en containers Docker
- Le déploiement = `docker compose up -d` sur la VM
- La VM joue à la fois le rôle de **serveur GitLab**, **runner CI/CD** et **serveur d'application**

```
┌─────────────────────────────────────────┐
│              VM Debian x64              │
│                                         │
│  ┌──────────┐   ┌──────────────────┐   │
│  │  GitLab  │   │   App (compose)  │   │
│  │  :80     │   │   :8000          │   │
│  └──────────┘   └──────────────────┘   │
│                                         │
│  ┌──────────────────────────────────┐  │
│  │       GitLab Runner              │  │
│  │  (docker executor ou shell)      │  │
│  └──────────────────────────────────┘  │
└─────────────────────────────────────────┘
```

---

## B. Déploiement avec runner Shell

### Principe

Le runner exécute les jobs directement sur la VM → pas de SSH nécessaire.

### Configuration du dossier de déploiement

```bash
# Créer le dossier de déploiement
sudo mkdir -p /srv/app
sudo chown gitlab-runner:gitlab-runner /srv/app

# Ou utiliser le dossier du projet cloné par le runner
# (CI_PROJECT_DIR est automatiquement défini)
```

### Job deploy dans .gitlab-ci.yml

```yaml
deploy:
  stage: deploy
  script:
    # Copier les fichiers vers le dossier de déploiement
    - mkdir -p "$DEPLOY_DIR"
    - cp docker-compose.yml "$DEPLOY_DIR/"
    - cp -r app/ "$DEPLOY_DIR/" 2>/dev/null || true

    # Créer/mettre à jour le .env
    - |
      cat > "$DEPLOY_DIR/.env" << EOF
      DATABASE_URL=$DATABASE_URL
      SECRET_KEY=$SECRET_KEY
      DEBUG=false
      EOF

    # Déployer
    - cd "$DEPLOY_DIR"
    - docker compose pull 2>/dev/null || docker compose build
    - docker compose up -d --remove-orphans
    - docker compose ps

    # Health check
    - sleep 5
    - curl -f http://localhost:8000/health || (docker compose logs && exit 1)
  environment:
    name: production
    url: http://localhost:8000
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

### Variables GitLab à définir

```
DEPLOY_DIR     = /srv/app
DATABASE_URL   = postgresql://user:pass@db:5432/mydb
SECRET_KEY     = une-clef-secrete-longue
```

---

## C. Déploiement avec runner Docker (SSH)

### Principe

Les jobs tournent dans des containers Docker → connexion SSH pour déployer.

### Prérequis sur la VM

```bash
# 1. Générer une paire de clés SSH dédiée au déploiement
ssh-keygen -t ed25519 -C "gitlab-deploy" -f ~/.ssh/deploy_key -N ""

# 2. Ajouter la clé publique dans authorized_keys
cat ~/.ssh/deploy_key.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys

# 3. Récupérer la clé privée (à copier dans GitLab)
cat ~/.ssh/deploy_key
```

### Variables GitLab à définir

```
SSH_PRIVATE_KEY  = (contenu de ~/.ssh/deploy_key)
DEPLOY_HOST      = 192.168.56.101  (ou localhost)
DEPLOY_USER      = debian
DEPLOY_DIR       = /srv/app
```

### Job deploy dans .gitlab-ci.yml

```yaml
deploy:
  stage: deploy
  image: alpine:latest
  before_script:
    # Installer SSH
    - apk add --no-cache openssh-client curl

    # Configurer la clé SSH
    - eval $(ssh-agent -s)
    - echo "$SSH_PRIVATE_KEY" | tr -d '\r' | ssh-add -
    - mkdir -p ~/.ssh && chmod 700 ~/.ssh
    - ssh-keyscan -H "$DEPLOY_HOST" >> ~/.ssh/known_hosts
    - chmod 644 ~/.ssh/known_hosts

  script:
    # Copier les fichiers sur la VM
    - scp docker-compose.yml "$DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_DIR/"
    - scp -r app/ "$DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_DIR/" 2>/dev/null || true

    # Déployer via SSH
    - |
      ssh "$DEPLOY_USER@$DEPLOY_HOST" << 'ENDSSH'
        set -e
        cd $DEPLOY_DIR
        docker compose pull 2>/dev/null || docker compose build
        docker compose up -d --remove-orphans
        docker compose ps
        sleep 5
        curl -f http://localhost:8000/health || (docker compose logs && exit 1)
      ENDSSH
  environment:
    name: production
    url: http://$DEPLOY_HOST:8000
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

---

## D. Préparer le dossier de déploiement

```bash
# Sur la VM, créer la structure
sudo mkdir -p /srv/app
sudo chown $USER:$USER /srv/app

# Créer un .env de base (sera écrasé par le pipeline)
cat > /srv/app/.env << 'EOF'
DATABASE_URL=sqlite:///./app.db
SECRET_KEY=change-me-in-gitlab-variables
DEBUG=false
EOF
```

---

## E. Vérification post-déploiement

```bash
# Vérifier que l'app tourne
docker compose -f /srv/app/docker-compose.yml ps

# Logs en temps réel
docker compose -f /srv/app/docker-compose.yml logs -f app

# Test endpoint
curl -s http://localhost:8000/health | python3 -m json.tool

# Test complet avec statut HTTP
curl -sv http://localhost:8000/health 2>&1 | grep "< HTTP"
```

---

## F. Rollback rapide

```bash
# Revenir à la version précédente (tag précédent)
cd /srv/app
docker compose down
docker compose up -d --no-build  # utilise l'image déjà pullée

# Ou rebuilder depuis le code précédent
git checkout HEAD~1
docker compose build
docker compose up -d
```

---

## G. Environnement GitLab (CI/CD Environments)

Dans `.gitlab-ci.yml`, définir l'environnement pour avoir un suivi dans GitLab :

```yaml
deploy:
  # ...
  environment:
    name: production
    url: http://localhost:8000
    on_stop: stop_app
  when: on_success

stop_app:
  stage: deploy
  script:
    - cd "$DEPLOY_DIR"
    - docker compose down
  environment:
    name: production
    action: stop
  when: manual
```

Cela permet dans GitLab → **Deployments → Environments** de voir :
- l'historique des déploiements
- un bouton "Stop" pour arrêter l'app
- l'URL de l'application
