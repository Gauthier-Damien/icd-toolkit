#!/usr/bin/env bash
# local-check.sh — Vérifications rapides avant un push
# Usage : bash scripts/local-check.sh
# Exécuter depuis la racine du projet

set -e

echo "═══════════════════════════════════════════════════════════"
echo " EC03 Toolkit — Vérifications pré-push"
echo "═══════════════════════════════════════════════════════════"

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS="${GREEN}✓${NC}"
FAIL="${RED}✗${NC}"
WARN="${YELLOW}!${NC}"

check_cmd() {
    if command -v "$1" &>/dev/null; then
        echo -e "${PASS} $1 disponible ($(command -v "$1"))"
        return 0
    else
        echo -e "${WARN} $1 non trouvé"
        return 1
    fi
}

echo ""
echo "── Outils système ──────────────────────────────────────────"
check_cmd docker || true
check_cmd git || true
check_cmd python3 || true
check_cmd pip3 || true

echo ""
echo "── Versions ─────────────────────────────────────────────────"
docker --version 2>/dev/null && docker compose version 2>/dev/null || echo -e "${WARN} Docker non disponible"
git --version 2>/dev/null || echo -e "${WARN} Git non disponible"
python3 --version 2>/dev/null || echo -e "${WARN} Python3 non disponible"

echo ""
echo "── Fichiers projet attendus ─────────────────────────────────"
FILES=("Dockerfile" "docker-compose.yml" ".gitlab-ci.yml" "requirements.txt")
for f in "${FILES[@]}"; do
    if [ -f "$f" ]; then
        echo -e "${PASS} $f"
    else
        echo -e "${WARN} $f manquant"
    fi
done

echo ""
echo "── Vérification .env ────────────────────────────────────────"
if [ -f ".env" ]; then
    echo -e "${WARN} .env trouvé — vérifier qu'il est dans .gitignore"
else
    echo -e "${PASS} Pas de .env (ok)"
fi

if [ -f ".gitignore" ]; then
    if grep -q "^\.env" .gitignore; then
        echo -e "${PASS} .env dans .gitignore"
    else
        echo -e "${WARN} .env n'est PAS dans .gitignore — risque de commit de secrets !"
    fi
fi

echo ""
echo "── Syntaxe docker-compose ───────────────────────────────────"
if [ -f "docker-compose.yml" ]; then
    docker compose config > /dev/null 2>&1 && echo -e "${PASS} docker-compose.yml syntaxe OK" || echo -e "${FAIL} docker-compose.yml syntaxe KO"
fi

echo ""
echo "── Test build Docker ─────────────────────────────────────────"
if [ -f "Dockerfile" ]; then
    echo "  Building..."
    docker build -t local-check-test . > /dev/null 2>&1 \
        && echo -e "${PASS} Docker build OK" \
        || echo -e "${FAIL} Docker build FAILED — lancer manuellement : docker build ."
    docker rmi local-check-test > /dev/null 2>&1 || true
fi

echo ""
echo "═══════════════════════════════════════════════════════════"
echo " Vérifications terminées"
echo "═══════════════════════════════════════════════════════════"
