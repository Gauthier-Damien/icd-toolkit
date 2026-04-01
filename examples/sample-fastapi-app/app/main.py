"""
Sample FastAPI application — ICD CI/CD Toolkit
Point d'entrée principal de l'application.
"""
from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI(
    title="Sample FastAPI App",
    description="Exemple d'application FastAPI pour le toolkit ICD CI/CD",
    version="1.0.0",
)


class HealthResponse(BaseModel):
    status: str
    service: str
    version: str


class ItemResponse(BaseModel):
    id: int
    name: str
    description: str | None = None


@app.get("/health", response_model=HealthResponse, tags=["monitoring"])
def health_check() -> HealthResponse:
    """Endpoint de santé — vérifie que l'application est en ligne."""
    return HealthResponse(
        status="ok",
        service="sample-fastapi-app",
        version="1.0.0",
    )


@app.get("/", tags=["general"])
def root() -> dict:
    """Page d'accueil."""
    return {"message": "Bienvenue sur l'API FastAPI ICD Toolkit"}


@app.get("/items/{item_id}", response_model=ItemResponse, tags=["items"])
def get_item(item_id: int) -> ItemResponse:
    """Récupérer un item par son ID (exemple)."""
    return ItemResponse(
        id=item_id,
        name=f"Item {item_id}",
        description=f"Description de l'item {item_id}",
    )
