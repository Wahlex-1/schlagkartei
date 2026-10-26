from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime configuration, read from environment variables or `.env`."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str
    jwt_secret: str = Field(min_length=32)
    public_base_url: str
    log_level: str = "info"

    access_token_ttl_s: int = 15 * 60
    enrollment_token_ttl_s: int = 10 * 60
    # Requests per client IP and endpoint within one minute on /auth/*
    auth_rate_limit_per_minute: int = 20
    # Web refresh cookie; disable `Secure` only for local development over plain HTTP
    refresh_cookie_secure: bool = True
    # Flutter web build served under / (same origin as the api, ADR-013)
    web_dir: str | None = None


@lru_cache
def get_settings() -> Settings:
    return Settings()
