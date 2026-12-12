from functools import lru_cache

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Configuration comes from environment variables, so the same image runs everywhere."""

    database_url: str
    # No default on purpose: the app must not start with a guessable secret.
    jwt_secret: SecretStr = Field(min_length=32)
    access_token_expire_minutes: int = 30


@lru_cache
def get_settings() -> Settings:
    return Settings()
