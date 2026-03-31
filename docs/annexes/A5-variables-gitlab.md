# Annexe A5 — Variables CI/CD GitLab : création et usage

> Guide complet sur la gestion des variables dans GitLab CI/CD.
> Variables de projet, de groupe, protégées, masquées.

---

## A. Pourquoi les variables CI/CD ?

Les variables permettent de :
- **Ne pas commiter de secrets** dans le dépôt (mots de passe, tokens, clés SSH)
- **Paramétrer les déploiements** (hôtes, chemins, environnements)
- **Réutiliser** des valeurs entre jobs sans répétition

---

## B. Créer une variable dans GitLab

### Niveau projet

1. Aller dans **Project → Settings → CI/CD**
2. Cliquer sur **"Expand"** dans la section **Variables**
3. Cliquer sur **"Add variable"**
4. Remplir :
   - **Key** : nom de la variable (ex: `DEPLOY_HOST`)
   - **Value** : valeur (ex: `192.168.56.101`)
   - **Type** : Variable (ou File pour les clés SSH multi-lignes)
   - **Protected** : cocher si la variable doit être disponible seulement sur les branches/tags protégés
   - **Masked** : cocher pour masquer la valeur dans les logs

---

## C. Types de variables

| Type     | Usage                                    | Exemple                    |
|----------|------------------------------------------|----------------------------|
| Variable | Valeur simple (string)                   | `DEPLOY_HOST=192.168.1.1`  |
| File     | Contenu écrit dans un fichier temporaire | Clé SSH privée (multi-ligne)|

### Quand utiliser le type "File" ?

Pour les clés SSH privées et autres contenus multi-lignes :

1. Créer une variable de type **File**
2. Coller la clé privée complète dans **Value** (incluant `-----BEGIN...` et `-----END...`)
3. Dans le job, utiliser le chemin du fichier :

```yaml
deploy:
  before_script:
    - chmod 600 "$SSH_PRIVATE_KEY"  # $SSH_PRIVATE_KEY = chemin du fichier
    - eval $(ssh-agent -s)
    - ssh-add "$SSH_PRIVATE_KEY"
```

---

## D. Protected vs Masked

### Protected

- La variable est **disponible uniquement** sur les branches/tags protégés (ex: `main`)
- Utiliser pour les secrets de production

```
GitLab → Settings → Repository → Protected Branches → main (cocher Protected)
```

### Masked

- La valeur n'apparaît **pas dans les logs** du pipeline
- Utiliser pour tous les secrets (mots de passe, tokens, clés)

> ⚠️ Une variable masquée doit contenir uniquement des caractères alphanumériques
> et `+`, `/`, `=`. Les clés SSH (avec `\n`) ne peuvent pas être masquées
> → utiliser le type **File** à la place.

---

## E. Variables prédéfinies (automatiques)

GitLab injecte automatiquement ces variables dans chaque job :

| Variable                    | Description                             | Exemple                           |
|-----------------------------|-----------------------------------------|-----------------------------------|
| `CI_PROJECT_NAME`           | Nom du projet                           | `mon-app`                         |
| `CI_PROJECT_PATH`           | Chemin namespace/projet                 | `groupe/mon-app`                  |
| `CI_COMMIT_BRANCH`          | Branche courante                        | `main`                            |
| `CI_COMMIT_SHORT_SHA`       | SHA court du commit                     | `abc1234`                         |
| `CI_COMMIT_TAG`             | Tag si pipeline sur un tag              | `v1.0.0`                          |
| `CI_PIPELINE_ID`            | ID unique du pipeline                   | `12345`                           |
| `CI_JOB_TOKEN`              | Token temporaire pour authentification  | (auto)                            |
| `CI_REGISTRY`               | URL du registry Docker GitLab           | `registry.gitlab.example.com`     |
| `CI_REGISTRY_IMAGE`         | Chemin image dans le registry           | `registry.../groupe/mon-app`      |
| `CI_REGISTRY_USER`          | Utilisateur registry (CI)               | `gitlab-ci-token`                 |
| `CI_REGISTRY_PASSWORD`      | Mot de passe registry (= CI_JOB_TOKEN)  | (auto)                            |
| `CI_SERVER_URL`             | URL du serveur GitLab                   | `http://localhost`                |
| `CI_PROJECT_DIR`            | Répertoire du projet sur le runner      | `/builds/groupe/mon-app`          |
| `CI_PIPELINE_SOURCE`        | Source du déclenchement                 | `push`, `merge_request_event`     |

---

## F. Variables d'environnement recommandées à créer

### Pour le déploiement

```
DEPLOY_HOST         = 192.168.56.101     (ou localhost)
DEPLOY_USER         = debian             (utilisateur SSH)
DEPLOY_DIR          = /srv/app           (dossier de déploiement)
SSH_PRIVATE_KEY     = [clé privée]       (type: File, protected, masked)
```

### Pour la base de données (si présente)

```
DATABASE_URL        = postgresql://user:pass@db:5432/mydb   (masked)
POSTGRES_USER       = myuser                                 (masked)
POSTGRES_PASSWORD   = mypassword                             (masked)
POSTGRES_DB         = mydb
```

### Pour l'application

```
SECRET_KEY          = une-clef-tres-longue-et-aleatoire      (masked)
DEBUG               = false
ALLOWED_HOSTS       = localhost,192.168.56.101
```

---

## G. Utiliser les variables dans .gitlab-ci.yml

```yaml
# Déclaration de variables globales (non secrètes)
variables:
  PIP_CACHE_DIR: "$CI_PROJECT_DIR/.cache/pip"
  DOCKER_IMAGE: "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA"
  APP_PORT: "8000"

# Utilisation dans un job
deploy:
  script:
    - echo "Deploying to $DEPLOY_HOST"
    - ssh "$DEPLOY_USER@$DEPLOY_HOST" "cd $DEPLOY_DIR && docker compose up -d"
```

### Overrider une variable dans un job

```yaml
variables:
  ENV_NAME: "staging"   # valeur globale

deploy-prod:
  variables:
    ENV_NAME: "production"   # override pour ce job
  script:
    - echo $ENV_NAME  # affiche "production"
```

---

## H. Variables dans docker-compose.yml

Dans le job CI, créer un fichier `.env` depuis les variables GitLab :

```yaml
deploy:
  script:
    - |
      cat > .env << EOF
      DATABASE_URL=$DATABASE_URL
      SECRET_KEY=$SECRET_KEY
      DEBUG=false
      EOF
    - docker compose --env-file .env up -d
```

---

## I. Déboguer les variables

```yaml
# TEMPORAIRE — afficher les variables disponibles (ne pas commiter !)
debug-vars:
  script:
    - env | sort | grep -v "CI_JOB_TOKEN\|PRIVATE_KEY\|PASSWORD"  # exclure les secrets
```

> ⚠️ Ne jamais afficher les variables secrètes dans les logs.
> Retirer ce job de debug avant de pousser en production.

---

## J. Bonnes pratiques

1. **Ne jamais commiter de secrets** dans le code ou le `.gitlab-ci.yml`
2. **Toujours masquer** les mots de passe, tokens, clés
3. **Protéger** les variables de production (branche `main` uniquement)
4. **Créer un `.env.example`** dans le repo avec les noms de variables (sans les valeurs)
5. **Documenter** quelles variables sont nécessaires (dans README ou ce fichier)

### Exemple de .env.example à commiter

```bash
# Fichier .env.example (commiter dans git, sans les vraies valeurs)
DATABASE_URL=postgresql://user:password@db:5432/dbname
SECRET_KEY=changeme
DEBUG=false
DEPLOY_HOST=192.168.X.X
DEPLOY_USER=debian
DEPLOY_DIR=/srv/app
```
