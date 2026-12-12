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
    # BVL authorisation data (ADR-024): nightly check at this hour, Europe/Berlin
    bvl_api_url: str = "https://psm-api.bvl.bund.de/ords/psm/api-v1"
    # Load districts named in an uploaded application from the ALKIS WFS of RLP (ADR-071)
    cadastre_auto_fetch: bool = True
    bvl_sync_enabled: bool = True
    bvl_sync_hour: int = Field(default=3, ge=0, le=23)
    # GPS raw points are deleted after this many days (docs/SPEC.md §12, ADR-035)
    track_retention_days: int = Field(default=90, ge=1)
    # Shown on exports, e.g. the plant protection record (ADR-029)
    farm_name: str = ""
    # Alert photos, stored by their SHA-256 (ADR-038); a volume in production
    photo_dir: str = "/srv/photos"
    # Scans and photos of lease and swap agreements (ADR-089); a volume in production
    document_dir: str = "/srv/documents"
    # Copies of Weingut.db sent by the iMac, kept this many days (ADR-045)
    weingut_dir: str = "/srv/weingut"
    weingut_keep_days: int = Field(default=90, ge=1)
    # Written by infra/backup.sh after each nightly backup (ADR-078); missing = no backup set up.
    backup_status_file: str = "/srv/state/backup.json"
    # Server helper on the host (ADR-092): requests go here, its state and the backup
    # password come back in infra/state.
    helper_request_dir: str = "/srv/requests"
    helper_state_file: str = "/srv/state/helfer.json"
    helper_emergency_file: str = "/srv/state/notfall.json"
    # Demo server with made-up data (ADR-062); allows app.demo to seed and hand out codes.
    demo_mode: bool = False
    # /docs, /redoc and /openapi.json; off in production, they map the whole API.
    api_docs: bool = False
    # Research inbox for the voluntary data donation (ADR-058); empty switches it off.
    research_url: str = "https://forschung.open-schlagkartei.de"


@lru_cache
def get_settings() -> Settings:
    return Settings()
