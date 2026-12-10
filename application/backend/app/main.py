from fastapi import FastAPI
from sqlalchemy import text

from app.core.database import engine
from app.api.auth import router as auth_router
from app.api.tasks import router as tasks_router

app = FastAPI(
    title="TaskHub API",
    description="Task management application backend",
    version="1.0.0"
)


@app.get("/")
def root():
    return {"message": "Welcome to TaskHub API"}


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "application": "TaskHub API"
    }


@app.get("/health/database")
def database_health():
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))

    return {
        "status": "connected",
        "database": "PostgreSQL"
    }


app.include_router(auth_router)
app.include_router(tasks_router)
