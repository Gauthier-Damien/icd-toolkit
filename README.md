# EC03 — Toolkit CI/CD GitLab (Debian x64 + VM VirtualBox)

Ce dépôt est un **kit de préparation à l'épreuve EC03** (CI/CD avec GitLab sur VM Debian).  
Il contient : documentation, templates, scripts, exemples d'applications (FastAPI & Flask), checklist Jour J.

---

## Arborescence

```
icd-toolkit/
  README.md                        ← ce fichier
  docs/
    00-checklist-jour-j.md         ← procédure pas-à-pas le Jour J
    01-setup-vm-gitlab-runner.md   ← préparation VM Debian + runner
    02-remise-en-ordre-fichiers.md ← remettre Dockerfile/compose/CI en ordre
    03-pipeline-gitlab-ci-reference.md ← pipeline de référence (stages/jobs)
    04-devsecops.md                ← sécurité (SAST, dépendances, image)
    05-deploiement-sur-vm.md       ← déploiement sur la VM via compose
    06-troubleshooting.md          ← erreurs classiques et solutions
    annexes/
      A1-install-docker-debian.md  ← installer Docker sur Debian
      A2-install-git-basics.md     ← Git : bases et commandes utiles
      A3-install-gitlab-runner.md  ← installer et enregistrer un runner GitLab
      A4-debug-pipeline-stuck.md   ← pipeline bloqué : diagnostic
      A5-variables-gitlab.md       ← variables CI/CD GitLab : création et usage
  templates/
    docker/
      Dockerfile.python.template   ← Dockerfile Python propre
      docker-compose.yml.template  ← Compose propre
      .dockerignore.template       ← .dockerignore standard
    gitlab/
      .gitlab-ci.yml.docker.template ← pipeline pour runner Docker (DinD)
      .gitlab-ci.yml.shell.template  ← pipeline pour runner Shell
  scripts/
    local-check.sh                 ← vérifications avant push
    lint.sh                        ← linter (ruff/flake8)
    test.sh                        ← tests pytest avec rapport
    build-image.sh                 ← build image Docker
    deploy-local-compose.sh        ← déploiement via docker compose
  examples/
    sample-fastapi-app/            ← exemple complet FastAPI + pipeline
    sample-flask-app/              ← exemple complet Flask + pipeline
```

---

## Utilisation rapide

### Cloner ce toolkit sur la VM d'examen

```bash
git clone https://github.com/Gauthier-Damien/icd-toolkit.git ~/toolkit
```

### Copier un template dans ton projet

```bash
cp ~/toolkit/templates/docker/Dockerfile.python.template ./Dockerfile
cp ~/toolkit/templates/docker/docker-compose.yml.template ./docker-compose.yml
cp ~/toolkit/templates/gitlab/.gitlab-ci.yml.shell.template ./.gitlab-ci.yml
```

### Lancer les scripts localement

```bash
bash ~/toolkit/scripts/local-check.sh
bash ~/toolkit/scripts/lint.sh
bash ~/toolkit/scripts/test.sh
```

---

## Contexte de l'épreuve

| Élément            | Valeur                          |
|--------------------|----------------------------------|
| VM                 | Debian x64 (VirtualBox)          |
| GitLab             | Self-hosted sur la VM            |
| Runner mode        | Docker (recommandé) ou Shell     |
| App Python         | FastAPI ou Flask                 |
| Déploiement        | `docker compose` sur la VM       |
| Sécurité           | bandit + pip-audit + trivy       |

---

## Documents clés (ordre de lecture conseillé)

1. [`docs/00-checklist-jour-j.md`](docs/00-checklist-jour-j.md) — **lire en premier**
2. [`docs/01-setup-vm-gitlab-runner.md`](docs/01-setup-vm-gitlab-runner.md)
3. [`docs/02-remise-en-ordre-fichiers.md`](docs/02-remise-en-ordre-fichiers.md)
4. [`docs/03-pipeline-gitlab-ci-reference.md`](docs/03-pipeline-gitlab-ci-reference.md)
5. [`docs/annexes/`](docs/annexes/)

---

## Exemples fonctionnels

- [`examples/sample-fastapi-app/`](examples/sample-fastapi-app/) — API FastAPI avec `/health`, tests pytest, Dockerfile, Compose, `.gitlab-ci.yml`
- [`examples/sample-flask-app/`](examples/sample-flask-app/) — API Flask avec `/health`, tests pytest, Dockerfile, Compose, `.gitlab-ci.yml`
