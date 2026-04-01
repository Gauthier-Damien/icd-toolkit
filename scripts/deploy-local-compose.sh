#!/usr/bin/env bash
# deploy-local-compose.sh — Déployer l'application via docker compose
# Usage : bash scripts/deploy-local-compose.sh [up|down|restart|status|logs]
# Par défaut : up (démarrer/redémarrer)

set -e

ACTION="${1:-up}"
COMPOSE_FILE="${COMPOSE_FILE:-docker-compose.yml}"
APP_PORT="${APP_PORT:-8000}"
HEALTH_ENDPOINT="${HEALTH_ENDPOINT:-http://localhost:${APP_PORT}/health}"

echo "═══════════════════════════════════════════════════════════"
echo " Docker Compose — $ACTION"
echo "═══════════════════════════════════════════════════════════"

if ! command -v docker &>/dev/null; then
    echo "✗ Docker non disponible"
    exit 1
fi

if [ ! -f "$COMPOSE_FILE" ]; then
    echo "✗ $COMPOSE_FILE non trouvé dans $(pwd)"
    exit 1
fi

case "$ACTION" in
    up)
        echo ""
        echo "Démarrage de l'application..."
        docker compose -f "$COMPOSE_FILE" up -d --build --remove-orphans

        echo ""
        echo "État des services :"
        docker compose -f "$COMPOSE_FILE" ps

        echo ""
        echo "Attente du démarrage (5 secondes)..."
        sleep 5

        echo ""
        echo "Health check : $HEALTH_ENDPOINT"
        if curl -sf "$HEALTH_ENDPOINT" > /dev/null; then
            echo "✓ Application disponible sur $HEALTH_ENDPOINT"
        else
            echo "✗ Health check échoué"
            echo ""
            echo "Logs de l'application :"
            docker compose -f "$COMPOSE_FILE" logs --tail=30 app
            exit 1
        fi
        ;;

    down)
        echo ""
        echo "Arrêt et suppression des containers..."
        docker compose -f "$COMPOSE_FILE" down
        echo "✓ Arrêté"
        ;;

    restart)
        echo ""
        echo "Redémarrage..."
        docker compose -f "$COMPOSE_FILE" down
        sleep 2
        docker compose -f "$COMPOSE_FILE" up -d --build --remove-orphans
        echo ""
        docker compose -f "$COMPOSE_FILE" ps
        echo "✓ Redémarré"
        ;;

    status)
        echo ""
        docker compose -f "$COMPOSE_FILE" ps
        ;;

    logs)
        docker compose -f "$COMPOSE_FILE" logs --tail=50 -f
        ;;

    *)
        echo "Usage: $0 [up|down|restart|status|logs]"
        exit 1
        ;;
esac
