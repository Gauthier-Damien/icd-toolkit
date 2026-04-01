#!/usr/bin/env bash
# test.sh — Lancer les tests pytest avec couverture et rapport JUnit
# Usage : bash scripts/test.sh [chemin-tests]
# Par défaut : tests/ (relatif au répertoire courant)

set -e

TESTS_DIR="${1:-tests/}"

echo "═══════════════════════════════════════════════════════════"
echo " Tests Python — pytest"
echo "═══════════════════════════════════════════════════════════"

# Vérifier les dépendances de test
if ! command -v pytest &>/dev/null; then
    echo "Installation de pytest et pytest-cov..."
    pip install pytest pytest-cov --quiet
fi

echo ""
echo "Tests dans : $TESTS_DIR"
echo ""

# Lancer pytest avec couverture et rapport XML
pytest "$TESTS_DIR" \
    -v \
    --junit-xml=report.xml \
    --cov=app \
    --cov-report=xml:coverage.xml \
    --cov-report=html:htmlcov/ \
    --cov-report=term-missing

EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo "✓ Tous les tests passent"
    echo ""
    echo "Rapports générés :"
    echo "  - report.xml     (JUnit, pour GitLab CI)"
    echo "  - coverage.xml   (Cobertura, pour GitLab CI)"
    echo "  - htmlcov/       (HTML, lisible dans un navigateur)"
else
    echo "✗ Des tests ont échoué"
    exit $EXIT_CODE
fi
