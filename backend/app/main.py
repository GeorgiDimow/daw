from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, HTTPException, status
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app import auth
from app.config import get_settings
from app.db import get_session


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    get_settings()  # fail at startup, not on the first request, if config is wrong
    yield


app = FastAPI(title="DAW API", lifespan=lifespan)
app.include_router(auth.router)


@app.get("/healthz")
async def healthz() -> dict[str, str]:
    """Liveness: the process is up. Deliberately does not touch the database.

    Async, so it answers even while every worker thread is busy with logins.
    """
    return {"status": "ok"}


@app.get("/readyz")
def readyz(session: Session = Depends(get_session)) -> dict[str, str]:
    """Readiness: the database is reachable, so this pod can take traffic."""
    try:
        session.execute(text("SELECT 1"))
    except SQLAlchemyError:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "Database unavailable") from None
    return {"status": "ready"}
