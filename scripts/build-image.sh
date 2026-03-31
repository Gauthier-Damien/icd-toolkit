#!/usr/bin/env bash
# build-image.sh — Construire l'image Docker du projet
# Usage : bash scripts/build-image.sh [tag]
# Par défaut : utilise le nom du dossier courant comme tag

set -e

# Tag de l'image (par défaut : nom du dossier courant)
PROJECT_NAME=$(basename "$(pwd)")
TAG="${1:-latest}"
FULL_TAG="${PROJECT_NAME}:${TAG}"

echo "═══════════════════════════════════════════════════════════"
echo " Build Docker — $FULL_TAG"
echo "═══════════════════════════════════════════════════════════"

# Vérifier que Docker est disponible
if ! command -v docker &>/dev/null; then
    echo "✗ Docker non disponible"
    exit 1
fi

# Vérifier que le Dockerfile existe
if [ ! -f "Dockerfile" ]; then
    echo "✗ Dockerfile non trouvé dans $(pwd)"
    exit 1
fi

echo ""
echo "Building : $FULL_TAG"
echo ""

# Build
docker build \
    --tag "$FULL_TAG" \
    --tag "${PROJECT_NAME}:latest" \
    --file Dockerfile \
    .

EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo "✓ Build OK : $FULL_TAG"
    echo ""
    echo "Images disponibles :"
    docker images | grep "$PROJECT_NAME"
    echo ""
    echo "Pour tester :"
    echo "  docker run --rm -p 8000:8000 $FULL_TAG"
else
    echo "✗ Build FAILED"
    exit $EXIT_CODE
fi
