"""
Sample Flask application — ICD CI/CD Toolkit
Point d'entrée principal de l'application.
"""
import json

from flask import Flask, Response, jsonify

app = Flask(__name__)


@app.get("/health")
def health_check() -> Response:
    """Endpoint de santé — vérifie que l'application est en ligne."""
    return jsonify(
        {
            "status": "ok",
            "service": "sample-flask-app",
            "version": "1.0.0",
        }
    )


@app.get("/")
def root() -> Response:
    """Page d'accueil."""
    return jsonify({"message": "Bienvenue sur l'API Flask ICD Toolkit"})


@app.get("/items/<int:item_id>")
def get_item(item_id: int) -> Response:
    """Récupérer un item par son ID (exemple)."""
    return jsonify(
        {
            "id": item_id,
            "name": f"Item {item_id}",
            "description": f"Description de l'item {item_id}",
        }
    )


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000, debug=False)
