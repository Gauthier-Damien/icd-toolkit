#!/usr/bin/env bash
# lint.sh — Lint du code Python avec ruff
# Usage : bash scripts/lint.sh [chemin]
# Par défaut lint sur le répertoire courant

set -e

PATH_TO_LINT="${1:-.}"

echo "═══════════════════════════════════════════════════════════"
echo " Lint Python — ruff"
echo "═══════════════════════════════════════════════════════════"

# Vérifier que ruff est disponible
if ! command -v ruff &>/dev/null; then
    echo "Installation de ruff..."
    pip install ruff --quiet
fi

echo ""
echo "Vérification de : $PATH_TO_LINT"
echo ""

# Lint avec ruff
ruff check "$PATH_TO_LINT" --output-format=text

EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo "✓ Lint OK — aucune erreur"
else
    echo "✗ Lint FAILED — corriger les erreurs ci-dessus"
    exit $EXIT_CODE
fi
