# 00 — Checklist de démarrage CI/CD

> Procédure chronologique pour démarrer un projet CI/CD.  
> Objectif : pipeline vert + déploiement fonctionnel.

---

## Phase 1 — Prise en main (15 min)

- [ ] Lire le `README` du projet  
  - Identifier le framework (FastAPI / Flask / Django)  
  - Identifier le port exposé  
  - Identifier la commande de démarrage  
  - Identifier les dépendances (`requirements.txt` ou `pyproject.toml`)  
  - Vérifier la présence de tests (`pytest`, `tests/`)

- [ ] Vérifier les outils disponibles sur la VM :
  ```bash
  docker --version
  docker compose version
  git --version
  gitlab-runner --version   # ou : sudo gitlab-runner status
  ```

- [ ] Accéder à GitLab (interface web) et vérifier :
  - Le projet est visible et accessible
  - Un runner est **en ligne** (Settings → CI/CD → Runners)

---

## Phase 2 — Remise en ordre des fichiers (20–30 min)

### A. Dockerfile

1. Ouvrir le Dockerfile
2. Appliquer l'ordre standard (voir [`docs/02-remise-en-ordre-fichiers.md`](02-remise-en-ordre-fichiers.md)) :
   ```
   FROM → ENV → WORKDIR → COPY requirements → RUN pip install → COPY . → EXPOSE → CMD
   ```
3. Vérifier le `.dockerignore` (créer si absent)
4. Tester en local :
   ```bash
   docker build -t app-test .
   docker run --rm -p 8000:8000 app-test
   curl http://localhost:8000/health
   ```

### B. docker-compose.yml

1. Remettre les sections dans l'ordre : `services` → `environment` → `ports` → `volumes` → `networks`
2. Nommer les volumes et réseaux explicitement
3. Tester :
   ```bash
   docker compose up --build -d
   docker compose ps
   curl http://localhost:8000/health
   docker compose down
   ```

### C. .gitlab-ci.yml

1. Vérifier les `stages:` (ordre : lint → test → build → security → deploy)
2. Vérifier que chaque job a un `stage:` correct
3. Choisir le bon template selon le runner :
   - Runner docker → [`templates/gitlab/.gitlab-ci.yml.docker.template`](../templates/gitlab/.gitlab-ci.yml.docker.template)
   - Runner shell → [`templates/gitlab/.gitlab-ci.yml.shell.template`](../templates/gitlab/.gitlab-ci.yml.shell.template)

---

## Phase 3 — Premier push et pipeline (30 min)

- [ ] Initialiser git dans le projet :
  ```bash
  cd /chemin/projet
  git init
  git remote add origin http://localhost/groupe/projet.git
  git add .
  git commit -m "feat: initial commit"
  git push -u origin main
  ```

- [ ] Aller dans GitLab → CI/CD → Pipelines
- [ ] Attendre/analyser les résultats de chaque stage
- [ ] Corriger les erreurs une par une (voir [`docs/06-troubleshooting.md`](06-troubleshooting.md))

---

## Phase 4 — Stage deploy (20 min)

- [ ] S'assurer que le job `deploy` est activé (règle `only: main` ou `when: manual`)
- [ ] Variables GitLab nécessaires définies (Settings → CI/CD → Variables)
- [ ] Vérifier que le déploiement tourne :
  ```bash
  docker compose ps
  curl http://localhost:<PORT>/health
  ```

---

## Phase 5 — Mise à jour du README (optionnel)

- [ ] Mettre à jour le `README.md` du projet pour refléter :
  - Les prérequis (Docker, Python, etc.)
  - Les commandes de lancement (`docker compose up`, `pytest`, etc.)
  - La structure du pipeline (stages, jobs)
  - Les variables CI/CD à définir
- [ ] Vérifier que les badges GitLab CI passent au vert (pipeline status)

---

## Commandes de secours (si problème)

```bash
# Voir les logs d'un container
docker compose logs app

# Relancer proprement
docker compose down -v && docker compose up --build -d

# Voir les jobs runner
sudo gitlab-runner list

# Relancer un runner
sudo gitlab-runner restart
```

---

## Temps indicatif

| Phase                  | Durée indicative |
|------------------------|-----------------|
| Prise en main          | 15 min           |
| Remise en ordre        | 25 min           |
| Push + pipeline vert   | 30 min           |
| Deploy                 | 20 min           |
| Mise à jour README     | 15 min           |
| **Total**              | **~1h45**        |
