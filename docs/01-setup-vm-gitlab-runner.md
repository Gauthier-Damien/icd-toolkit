# 01 — Setup VM Debian x64 + GitLab Runner

> Ce guide décrit comment préparer la VM Debian (VirtualBox) pour faire tourner
> un pipeline GitLab CI/CD avec runner Docker ou Shell.

---

## A. Vérifications initiales (sanity checks)

Ouvrir un terminal sur la VM et vérifier :

```bash
# Système
uname -a              # doit afficher : Linux ... x86_64 GNU/Linux
lsb_release -a        # doit afficher : Debian GNU/Linux ...

# Docker
docker --version      # ex: Docker version 24.x.x
docker compose version  # ex: Docker Compose version v2.x.x
docker info           # doit afficher des infos (pas d'erreur)

# Git
git --version         # ex: git version 2.x.x

# GitLab Runner
sudo gitlab-runner status   # doit afficher : gitlab-runner: Service is running
gitlab-runner --version     # ex: Version: 16.x.x
```

> Si Docker ou GitLab Runner n'est pas installé, voir les annexes :
> - [`annexes/A1-install-docker-debian.md`](annexes/A1-install-docker-debian.md)
> - [`annexes/A3-install-gitlab-runner.md`](annexes/A3-install-gitlab-runner.md)

---

## B. Vérifier GitLab (interface web)

1. Ouvrir Firefox sur la VM → `http://localhost` (ou l'IP de la VM)
2. Se connecter (compte créé à l'avance ou root)
3. Aller dans **Settings → CI/CD → Runners**
4. Vérifier qu'au moins un runner apparaît avec un **rond vert** (en ligne)

Si aucun runner n'est en ligne → voir [`annexes/A3-install-gitlab-runner.md`](annexes/A3-install-gitlab-runner.md)

---

## C. Runner mode : Docker vs Shell

### Mode Docker (recommandé, plus "propre")

Chaque job CI s'exécute dans un conteneur Docker dédié.

**Avantages :**
- Isolation complète (pas de pollution entre jobs)
- Correspond aux standards industrie

**Inconvénients :**
- Nécessite Docker-in-Docker (DinD) pour builder des images
- Plus complexe à configurer (privileged mode, réseau)

**Vérifier que le runner docker est enregistré :**
```bash
sudo gitlab-runner list
# doit afficher un runner avec executor=docker
```

**Configuration type runner Docker (`/etc/gitlab-runner/config.toml`) :**
```toml
[[runners]]
  name = "docker-runner"
  url = "http://localhost/"
  token = "TOKEN"
  executor = "docker"
  [runners.docker]
    image = "python:3.11-slim"
    privileged = true          # nécessaire pour DinD
    volumes = ["/cache", "/var/run/docker.sock:/var/run/docker.sock"]
```

> `privileged = true` ou le montage de `/var/run/docker.sock` est requis pour
> que les jobs puissent lancer des commandes `docker build`.

---

### Mode Shell (alternatif, plus simple)

Chaque job CI s'exécute directement sur la VM (bash).

**Avantages :**
- Aucune configuration complexe
- `docker` et `docker compose` directement disponibles
- Déploiement ultra-simple (juste `docker compose up`)

**Inconvénients :**
- Jobs non isolés (risque de pollution entre exécutions)
- Dépendances Python à gérer (venv ou pip system)

**Vérifier que le runner shell est enregistré :**
```bash
sudo gitlab-runner list
# doit afficher un runner avec executor=shell
```

**L'utilisateur `gitlab-runner` doit être dans le groupe docker :**
```bash
sudo usermod -aG docker gitlab-runner
# Puis redémarrer le service :
sudo systemctl restart gitlab-runner
```

---

## D. Enregistrer un runner (si nécessaire)

```bash
sudo gitlab-runner register
```

Répondre aux questions :
1. **GitLab URL** : `http://localhost/`
2. **Registration token** : (copier depuis GitLab → Settings → CI/CD → Runners → New runner)
3. **Description** : `vm-runner`
4. **Tags** : `debian` (optionnel)
5. **Executor** : `docker` ou `shell`
6. **Image Docker par défaut** (si docker) : `python:3.11-slim`

Voir aussi : [`annexes/A3-install-gitlab-runner.md`](annexes/A3-install-gitlab-runner.md)

---

## E. Tester le runner

Créer un projet test sur GitLab avec ce `.gitlab-ci.yml` minimal :

```yaml
test-runner:
  script:
    - echo "Runner OK"
    - echo "Hostname: $(hostname)"
```

Pusher → vérifier que le job passe au vert.

---

## F. Accès réseau entre containers (runner Docker + GitLab)

Si le runner Docker ne peut pas accéder à GitLab (ex: `http://localhost` depuis un container) :

```bash
# Trouver l'IP de la VM (interface principale)
ip addr show | grep "inet " | grep -v 127.0.0.1
# exemple : 192.168.56.101

# Dans .gitlab-ci.yml, utiliser cette IP pour les services :
# GIT_STRATEGY: clone
# DOCKER_HOST: tcp://docker:2376
```

Ou configurer la variable dans GitLab :
- `CI_SERVER_URL` → `http://192.168.56.101/`

---

## G. Résumé des commandes utiles runner

```bash
# Voir les runners enregistrés
sudo gitlab-runner list

# Statut du service
sudo systemctl status gitlab-runner

# Redémarrer le service
sudo systemctl restart gitlab-runner

# Voir les logs du runner
sudo journalctl -u gitlab-runner -f

# Lancer un job manuellement (debug)
sudo gitlab-runner exec shell nom-du-job
```
