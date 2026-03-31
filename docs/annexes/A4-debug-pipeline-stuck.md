# Annexe A4 — Déboguer un pipeline "stuck" ou en erreur

> Guide de diagnostic pas-à-pas quand le pipeline GitLab ne démarre pas
> ou reste bloqué en "pending".

---

## A. Diagnostic en 5 étapes

### Étape 1 : Vérifier l'état du runner

```bash
# Sur la VM
sudo gitlab-runner status
# Attendu : "gitlab-runner: Service is running"

sudo gitlab-runner list
# Attendu : voir au moins un runner avec "Alive=yes"

sudo systemctl status gitlab-runner
# Attendu : "active (running)"
```

Si le runner n'est pas actif :
```bash
sudo systemctl restart gitlab-runner
sudo journalctl -u gitlab-runner -n 50 --no-pager  # voir les erreurs
```

---

### Étape 2 : Vérifier dans GitLab

1. Aller sur **Projet → Settings → CI/CD → Runners**
2. Vérifier qu'au moins un runner a un **rond vert** ✅
3. Si rond gris : le runner n'a pas contacté GitLab récemment → redémarrer

```bash
sudo systemctl restart gitlab-runner
# Attendre ~30 secondes puis vérifier dans GitLab
```

---

### Étape 3 : Vérifier les tags

Un job avec `tags:` n'est pris en charge que par un runner ayant ces tags.

```yaml
# Si ton job a :
test:
  tags:
    - docker
```

Soit :
- Le runner doit avoir le tag `docker`
- Soit supprimer les `tags:` du job

**Voir les tags d'un runner :**
- GitLab → Settings → CI/CD → Runners → [nom runner]

---

### Étape 4 : Vérifier le .gitlab-ci.yml

```bash
# Valider la syntaxe directement dans GitLab :
# CI/CD → Editor → Validate

# Ou via l'API GitLab
curl --header "PRIVATE-TOKEN: ton-token" \
  --data @- \
  "http://localhost/api/v4/ci/lint" << 'EOF'
{"content": "$(cat .gitlab-ci.yml)"}
EOF
```

Erreurs fréquentes de syntaxe :
- Stage non déclaré dans `stages:`
- Indentation YAML incorrecte
- Guillemets manquants sur les variables

---

### Étape 5 : Lancer un job manuellement (debug)

```bash
# Runner Shell : exécuter un job localement
sudo gitlab-runner exec shell nom-du-job

# Runner Docker : exécuter avec une image
sudo gitlab-runner exec docker nom-du-job

# Exemple
sudo gitlab-runner exec shell test
```

> Cette commande exécute le job localement sans passer par GitLab.
> Utile pour tester que le job fonctionne avant de pousser.

---

## B. Le runner Docker ne peut pas accéder à GitLab

### Symptôme

```
ERROR: Job failed: Failed to clone repository
fatal: unable to access 'http://localhost/groupe/projet.git/': Failed to connect
```

### Cause

Les containers du runner Docker ne peuvent pas accéder à `localhost` de la VM.

### Solutions

**Solution 1 : network_mode = "host"** (recommandé sur VM)

Dans `/etc/gitlab-runner/config.toml` :
```toml
[runners.docker]
  network_mode = "host"
```

**Solution 2 : utiliser l'IP de la VM**

```bash
# Trouver l'IP principale de la VM
ip addr show | grep "inet " | grep -v 127.0.0.1
# exemple : 192.168.56.101
```

Dans GitLab → Settings → CI/CD → Variables :
```
CI_SERVER_URL = http://192.168.56.101/
```

Ou dans `.gitlab-ci.yml` :
```yaml
variables:
  GIT_STRATEGY: clone
```

---

## C. Logs détaillés du runner

```bash
# Logs en temps réel
sudo journalctl -u gitlab-runner -f

# Derniers 100 logs
sudo journalctl -u gitlab-runner -n 100 --no-pager

# Depuis le dernier démarrage
sudo journalctl -u gitlab-runner --since today --no-pager

# Activer les logs debug du runner (TEMPORAIRE)
sudo gitlab-runner --debug run &
```

### Lire les logs d'un job spécifique dans GitLab

GitLab → CI/CD → Pipelines → [pipeline] → [job] → **Voir les logs complets**

---

## D. Erreurs courantes dans les logs

### "ERROR: Preparation failed"

```
ERROR: Preparation failed: Error response from daemon: pull access denied
```

→ L'image Docker n'est pas accessible. Vérifier :
- Le nom de l'image (typo ?)
- La connectivité réseau du container
- Les credentials si image privée

### "ERROR: Job failed (system failure): creating error group"

→ Problème Docker interne. Solutions :
```bash
sudo systemctl restart docker
sudo systemctl restart gitlab-runner
```

### "fatal: repository 'http://localhost/...' not found"

→ Le projet n'existe pas ou l'accès est refusé :
- Vérifier l'URL du projet dans GitLab
- Vérifier que le projet est accessible (public ou token)
- Vérifier `GIT_STRATEGY` et `CI_SERVER_URL`

---

## E. Variables de debug utiles

Ajouter temporairement dans `.gitlab-ci.yml` :

```yaml
variables:
  CI_DEBUG_TRACE: "true"    # logs très verbeux (tout afficher)
```

> ⚠️ `CI_DEBUG_TRACE` expose toutes les variables (y compris secrets) dans les logs.
> À utiliser UNIQUEMENT pour le debug, puis retirer.

---

## F. Pipeline "failed" sur le stage lint/test

```bash
# Reproduire en local exactement comme le CI
# Runner Shell :
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
pip install ruff pytest pytest-cov
ruff check .
pytest tests/

# Runner Docker :
docker run --rm -v $(pwd):/app -w /app python:3.11-slim \
  bash -c "pip install -r requirements.txt && pip install pytest && pytest tests/"
```

---

## G. Checklist de debug complète

```
□ 1. gitlab-runner status → "running"
□ 2. GitLab → Settings → CI/CD → Runners → rond vert
□ 3. Tags du job = tags du runner (ou aucun tag)
□ 4. Syntaxe .gitlab-ci.yml valide (CI/CD → Editor → Validate)
□ 5. Stages déclarés dans `stages:` pour chaque job
□ 6. Docker accessible depuis les containers (network_mode = "host")
□ 7. Variables GitLab définies et non protégées (si branche non protégée)
□ 8. Espace disque suffisant (docker system df)
□ 9. Logs du runner sans erreurs (journalctl -u gitlab-runner -n 50)
□ 10. Reproduire le job en local (gitlab-runner exec shell job-name)
```
