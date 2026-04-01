# Annexe A3 — Installer et configurer GitLab Runner

> Procédure complète pour installer et enregistrer un GitLab Runner
> sur Debian x64 (VM VirtualBox), en mode Docker ou Shell.

---

## A. Installation de GitLab Runner

### Méthode officielle (dépôt GitLab)

```bash
# 1. Télécharger et ajouter le dépôt GitLab Runner
curl -L "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.deb.sh" | sudo bash

# 2. Installer
sudo apt-get install -y gitlab-runner

# 3. Vérifier
gitlab-runner --version
sudo systemctl status gitlab-runner
```

### Méthode alternative (binaire direct)

```bash
# Télécharger le binaire
sudo curl -L --output /usr/local/bin/gitlab-runner \
  "https://gitlab-runner-downloads.s3.amazonaws.com/latest/binaries/gitlab-runner-linux-amd64"

# Rendre exécutable
sudo chmod +x /usr/local/bin/gitlab-runner

# Créer un utilisateur système
sudo useradd --comment 'GitLab Runner' --create-home gitlab-runner --shell /bin/bash

# Installer et démarrer le service
sudo gitlab-runner install --user=gitlab-runner --working-directory=/home/gitlab-runner
sudo gitlab-runner start

# Vérifier
sudo gitlab-runner status
```

---

## B. Enregistrer un runner

### Récupérer le token d'enregistrement

1. GitLab → Projet → **Settings → CI/CD → Runners**
2. Cliquer sur **"New project runner"** (ou voir la section "Set up a project runner")
3. Copier le **Registration token**

> Ou pour un runner partagé (admin) :
> GitLab → **Admin Area → Runners → New instance runner**

### Enregistrement interactif

```bash
sudo gitlab-runner register
```

Répondre aux questions :

```
Enter the GitLab instance URL:
→ http://localhost/

Enter the registration token:
→ [coller le token]

Enter a description for the runner:
→ vm-debian-runner

Enter tags for the runner (comma-separated):
→ debian,shell  (ou laisser vide)

Enter optional maintenance note for the runner:
→ [Entrée]

Enter an executor:
→ shell   (ou docker)

# Si docker :
Enter the default Docker image:
→ python:3.11-slim
```

### Enregistrement non-interactif (script)

```bash
# Runner Shell
sudo gitlab-runner register \
  --non-interactive \
  --url "http://localhost/" \
  --registration-token "TON_TOKEN_ICI" \
  --description "vm-debian-runner-shell" \
  --executor "shell" \
  --tag-list "debian,shell"

# Runner Docker
sudo gitlab-runner register \
  --non-interactive \
  --url "http://localhost/" \
  --registration-token "TON_TOKEN_ICI" \
  --description "vm-debian-runner-docker" \
  --executor "docker" \
  --docker-image "python:3.11-slim" \
  --docker-privileged \
  --docker-volumes "/cache" \
  --tag-list "debian,docker"
```

---

## C. Configuration du runner (/etc/gitlab-runner/config.toml)

### Runner Shell

```toml
concurrent = 2
check_interval = 0

[[runners]]
  name = "vm-debian-runner-shell"
  url = "http://localhost/"
  token = "TOKEN_AUTOMATIQUE"
  executor = "shell"
  [runners.cache]
    MaxUploadedArchiveSize = 0
```

### Runner Docker (avec accès Docker socket)

```toml
concurrent = 2
check_interval = 0

[[runners]]
  name = "vm-debian-runner-docker"
  url = "http://localhost/"
  token = "TOKEN_AUTOMATIQUE"
  executor = "docker"
  [runners.docker]
    tls_verify = false
    image = "python:3.11-slim"
    privileged = true
    disable_entrypoint_overwrite = false
    oom_kill_disable = false
    disable_cache = false
    volumes = ["/cache", "/var/run/docker.sock:/var/run/docker.sock"]
    shm_size = 0
    network_mode = "host"   # permet d'accéder à localhost:80 (GitLab)
  [runners.cache]
    MaxUploadedArchiveSize = 0
```

> **`network_mode = "host"`** : important si GitLab est sur `localhost` — sans ça,
> les containers CI ne peuvent pas accéder à GitLab pour cloner le code.

### Appliquer la configuration

```bash
sudo systemctl restart gitlab-runner
sudo gitlab-runner verify   # vérifier que le runner contacte GitLab
```

---

## D. Runner Shell — configuration des permissions

```bash
# L'utilisateur gitlab-runner doit pouvoir utiliser docker
sudo usermod -aG docker gitlab-runner

# Vérifier
sudo -u gitlab-runner docker ps

# Redémarrer le runner
sudo systemctl restart gitlab-runner
```

---

## E. Vérifier que le runner fonctionne

### Dans GitLab

1. Projet → **Settings → CI/CD → Runners**
2. Le runner doit apparaître avec un **rond vert** ✅

### Test minimal

Créer un fichier `.gitlab-ci.yml` dans le projet :

```yaml
test-runner:
  script:
    - echo "Runner OK"
    - hostname
    - whoami
    - docker --version || echo "Docker non disponible"
```

Push → vérifier dans **CI/CD → Pipelines** que le job passe.

---

## F. Commandes de gestion du runner

```bash
# Voir l'état
sudo systemctl status gitlab-runner
sudo gitlab-runner status

# Démarrer / Arrêter / Redémarrer
sudo systemctl start gitlab-runner
sudo systemctl stop gitlab-runner
sudo systemctl restart gitlab-runner

# Voir les runners enregistrés
sudo gitlab-runner list

# Voir les logs en temps réel
sudo journalctl -u gitlab-runner -f

# Désinscrire un runner
sudo gitlab-runner unregister --name "vm-debian-runner-shell"

# Désinscrire tous les runners
sudo gitlab-runner unregister --all-runners
```

---

## G. Activer le runner pour un projet spécifique

Par défaut, un runner "spécifique" n'est lié qu'au projet pour lequel il a été créé.

Pour un runner "partagé" (admin), l'activer sur un projet :
1. Projet → **Settings → CI/CD → Runners**
2. Section "Other available runners"
3. Cliquer sur **Enable** pour le runner souhaité

---

## H. Résolution de problèmes

### Runner enregistré mais jobs "pending"

```bash
# Vérifier que le runner tourne
sudo gitlab-runner status

# Vérifier la connectivité avec GitLab
curl -s http://localhost/-/health   # doit retourner "GitLab OK"

# Vérifier le token (peut expirer ou être révoqué)
sudo gitlab-runner verify
```

### Erreur "FATAL: Failed to load config"

```bash
# Vérifier la syntaxe du config.toml
sudo cat /etc/gitlab-runner/config.toml

# Réenregistrer si le fichier est corrompu
sudo gitlab-runner unregister --all-runners
sudo gitlab-runner register
```

### Jobs "shell" en erreur "bash: command not found"

```bash
# Vérifier les PATH disponibles pour gitlab-runner
sudo -u gitlab-runner bash -c 'echo $PATH'

# Ajouter dans config.toml si nécessaire
[runners.custom_build_dir]
[runners.cache]
[runners.env]
  PATH = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
```
