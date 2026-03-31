# Annexe A2 — Git : bases et commandes utiles

> Référence rapide Git pour l'épreuve EC03.  
> Focus sur les commandes nécessaires pour travailler avec GitLab.

---

## Configuration initiale (à faire une fois)

```bash
git config --global user.name "Ton Nom"
git config --global user.email "ton.email@example.com"
git config --global init.defaultBranch main
git config --global core.editor nano    # éditeur par défaut

# Vérifier
git config --list
```

---

## Workflow typique (Jour J)

### 1. Cloner un projet depuis GitLab

```bash
# HTTP (plus simple sur VM locale)
git clone http://localhost/groupe/projet.git

# Si GitLab est sur une IP spécifique
git clone http://192.168.56.101/groupe/projet.git

# Se placer dans le dossier
cd projet
```

### 2. Créer une branche feature

```bash
git checkout -b feature/mon-changement
# ou Git moderne
git switch -c feature/mon-changement
```

### 3. Faire des modifications puis commiter

```bash
# Voir l'état
git status

# Voir les modifications
git diff

# Ajouter des fichiers
git add .                        # tout
git add fichier.py               # un fichier spécifique
git add src/                     # un dossier

# Commiter
git commit -m "feat: ajouter endpoint health"

# Ajouter et commiter en une commande
git commit -am "fix: corriger le Dockerfile"
```

### 4. Pousser vers GitLab

```bash
# Premier push (créer la branche distante)
git push -u origin feature/mon-changement

# Push suivants
git push
```

---

## Initialiser un dépôt local et le lier à GitLab

```bash
# Dans le dossier du projet fourni
cd /chemin/vers/projet

# Initialiser git
git init

# Définir la branche principale
git branch -M main

# Ajouter le remote
git remote add origin http://localhost/groupe/projet.git

# Vérifier
git remote -v

# Premier commit
git add .
git commit -m "feat: initial commit"

# Push
git push -u origin main
```

---

## Commandes de consultation

```bash
# Voir l'historique
git log --oneline -10
git log --oneline --graph --all

# Voir les branches
git branch           # locales
git branch -r        # distantes
git branch -a        # toutes

# Voir les remotes
git remote -v

# Voir le statut
git status
git status -s        # format court

# Voir les modifications
git diff                    # non stagés
git diff --staged           # stagés (dans l'index)
git diff HEAD~1             # par rapport au commit précédent
```

---

## Annuler des modifications

```bash
# Annuler modifications non stagées (IRREVERSIBLE)
git restore fichier.py       # un fichier
git restore .                # tout

# Désindexer un fichier (unstage)
git restore --staged fichier.py

# Annuler le dernier commit (garder les modifications)
git reset --soft HEAD~1

# Annuler le dernier commit (perdre les modifications - ATTENTION)
git reset --hard HEAD~1

# Voir ce que ferait un reset
git reset --dry-run HEAD~1
```

---

## Mettre à jour depuis GitLab

```bash
# Récupérer sans merger
git fetch origin

# Récupérer et merger (pull = fetch + merge)
git pull

# Pull avec rebase (historique plus propre)
git pull --rebase
```

---

## Gestion des tags

```bash
# Créer un tag
git tag v1.0.0
git tag -a v1.0.0 -m "Release 1.0.0"

# Pousser un tag
git push origin v1.0.0
git push origin --tags   # tous les tags

# Voir les tags
git tag -l
```

---

## .gitignore — Fichiers à ignorer

Créer un `.gitignore` à la racine du projet :

```gitignore
# Python
__pycache__/
*.pyc
*.pyo
.pytest_cache/
.coverage
htmlcov/
*.egg-info/
dist/
build/
.eggs/

# Environnements virtuels
.venv/
venv/
env/

# Docker
.dockerignore

# Variables d'environnement (JAMAIS dans git)
.env
.env.local
.env.production
*.env

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Logs
*.log
logs/
```

---

## Authentification Git avec GitLab (HTTP)

### Option 1 : mémoriser les credentials

```bash
# Mémoriser en mémoire (session courante)
git config --global credential.helper cache

# Mémoriser sur disque (persistant)
git config --global credential.helper store

# Puis faire un push/pull → saisir une fois
git push  # → saisir nom + token/mot de passe
```

### Option 2 : inclure dans l'URL

```bash
# Format : http://user:password@host/group/repo.git
git clone http://admin:mot_de_passe@localhost/groupe/projet.git

# ATTENTION : mot de passe visible dans l'historique bash
```

### Option 3 : SSH (si configuré)

```bash
# Générer une clé SSH
ssh-keygen -t ed25519 -C "ton.email@example.com"

# Afficher la clé publique (à coller dans GitLab → Settings → SSH Keys)
cat ~/.ssh/id_ed25519.pub

# Tester la connexion
ssh -T git@localhost   # (ou git@192.168.56.101)

# Cloner en SSH
git clone git@localhost:groupe/projet.git
```

---

## Résoudre les conflits

```bash
# 1. Pull → conflit détecté
git pull
# CONFLICT (content): Merge conflict in fichier.py

# 2. Ouvrir le fichier et choisir la version
# Marqueurs de conflit :
# <<<<<<< HEAD
# ta version
# =======
# version distante
# >>>>>>> origin/main

# 3. Éditer le fichier, supprimer les marqueurs

# 4. Marquer comme résolu et commiter
git add fichier.py
git commit -m "fix: résoudre conflit merge"
```

---

## Commandes d'urgence

```bash
# Sauvegarder les modifications en cours sans commiter
git stash
git stash pop    # récupérer

# Annuler tous les changements non commités (DANGER)
git checkout -- .

# Revenir à l'état d'un commit précis
git checkout <sha> -- fichier.py

# Voir un fichier à un commit précédent
git show HEAD~2:app/main.py
```
