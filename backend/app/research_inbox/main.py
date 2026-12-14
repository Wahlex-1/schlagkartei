"""Research inbox: receives the datasets that farms donate (ADR-058).

A separate small service of the researcher, without database and without access
to any farm's data. Every farm registers with a random id and secret; only that
secret can upload datasets for the id or have them deleted.

Storage under `RESEARCH_INBOX_DIR`:
    participants/<id>/secret.sha256   hash of the farm's secret
    participants/<id>/<quarter>.zip   one dataset per quarter
    deletions.log                     id and time of every deletion
"""

import hashlib
import hmac
import io
import re
import shutil
import uuid
import zipfile
from datetime import UTC, date, datetime
from functools import lru_cache
from pathlib import Path
from typing import Annotated, Any

from fastapi import FastAPI, Header, HTTPException, Request, Response, status
from pydantic import BaseModel, Field
from pydantic_settings import BaseSettings, SettingsConfigDict

from app.auth.rate_limit import RateLimiter, client_ip
from app.research_inbox.benchmark import APPROVED, MIN_FARMS, benchmarks
from app.security_headers import SecurityHeaders

QUARTER = re.compile(r"^\d{4}-Q[1-4]$")
MAX_DATASET_BYTES = 25 * 1024 * 1024
# Unpacked, all files of one dataset together; CSV packs about tenfold, so real
# datasets stay far below. Guards the benchmark calculation against zip bombs.
MAX_UNPACKED_BYTES = 200 * 1024 * 1024
# All datasets of one farm together, and the space that must stay free on the disk.
MAX_PARTICIPANT_BYTES = 300 * 1024 * 1024
MIN_FREE_BYTES = 2 * 1024 * 1024 * 1024
FIRST_YEAR = 2000
ALLOWED_FILES = {
    "meta.json", "README.md", "plots.csv", "plot_crops.csv", "plot_seasons.csv", "work.csv",
}  # fmt: skip


class InboxSettings(BaseSettings):
    model_config = SettingsConfigDict(env_prefix="RESEARCH_", extra="ignore")

    inbox_dir: str = "/srv/research"
    # Shown to the farms before they decide.
    researcher: str = ""
    institution: str = ""
    contact: str = ""
    purpose: str = ""
    max_participants: int = 5000
    # Datasets are for finished quarters; tests send quarters far ahead.
    max_future_years: int = 0
    registrations_per_hour: int = 30


@lru_cache
def get_inbox_settings() -> InboxSettings:
    return InboxSettings()


class Registration(BaseModel):
    participant_id: uuid.UUID
    secret: str = Field(min_length=32, max_length=128)


def _hash(secret: str) -> str:
    return hashlib.sha256(secret.encode()).hexdigest()


def create_app(settings: InboxSettings | None = None) -> FastAPI:
    settings = settings or get_inbox_settings()
    root = Path(settings.inbox_dir)
    participants = root / "participants"
    participants.mkdir(parents=True, exist_ok=True)
    limiter = RateLimiter(settings.registrations_per_hour, window_s=3600)
    app = FastAPI(title="Forschungs-Eingang", docs_url=None, redoc_url=None, openapi_url=None)
    app.add_middleware(SecurityHeaders)

    def folder(participant_id: uuid.UUID) -> Path:
        return participants / str(participant_id)

    def authorise(participant_id: uuid.UUID, authorization: str | None) -> Path:
        path = folder(participant_id)
        stored = path / "secret.sha256"
        if not stored.is_file():
            raise HTTPException(status.HTTP_404_NOT_FOUND, "unknown participant")
        given = (authorization or "").removeprefix("Bearer ").strip()
        if not hmac.compare_digest(_hash(given), stored.read_text().strip()):
            raise HTTPException(status.HTTP_403_FORBIDDEN, "wrong secret")
        return path

    @app.get("/health")
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    @app.get("/v1/info")
    async def info() -> dict[str, Any]:
        return {
            "researcher": settings.researcher,
            "institution": settings.institution,
            "contact": settings.contact,
            "purpose": settings.purpose,
        }

    cache: dict[str, Any] = {}

    @app.get("/v1/benchmarks")
    async def get_benchmarks(
        participant: uuid.UUID, authorization: Annotated[str | None, Header()] = None
    ) -> dict[str, Any]:
        """Only for farms that donate data themselves and were approved (ADR-059)."""
        path = authorise(participant, authorization)
        if not (path / APPROVED).is_file():
            return {"approved": False, "min_farms": MIN_FARMS, "seasons": {}}
        stamp = max((p.stat().st_mtime for p in participants.glob("*/*.zip")), default=0.0) + sum(
            1 for _ in participants.iterdir()
        )
        if cache.get("stamp") != stamp:
            cache["stamp"], cache["value"] = stamp, benchmarks(participants)
        return {"approved": True, "min_farms": MIN_FARMS, "seasons": cache["value"]}

    @app.post("/v1/participants", status_code=status.HTTP_201_CREATED)
    async def register(body: Registration, request: Request, response: Response) -> None:
        path = folder(body.participant_id)
        stored = path / "secret.sha256"
        if stored.is_file():
            if not hmac.compare_digest(stored.read_text().strip(), _hash(body.secret)):
                raise HTTPException(status.HTTP_409_CONFLICT, "participant exists")
            response.status_code = status.HTTP_200_OK
            return
        if not limiter.allow(client_ip(request)):
            raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "too many registrations")
        if sum(1 for _ in participants.iterdir()) >= settings.max_participants:
            raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "inbox full")
        path.mkdir()
        stored.write_text(_hash(body.secret))

    @app.put("/v1/participants/{participant_id}/datasets/{quarter}", status_code=204)
    async def upload(
        participant_id: uuid.UUID,
        quarter: str,
        request: Request,
        authorization: Annotated[str | None, Header()] = None,
    ) -> None:
        if (
            not QUARTER.match(quarter)
            or not FIRST_YEAR <= int(quarter[:4]) <= date.today().year + settings.max_future_years
        ):
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "bad quarter")
        path = authorise(participant_id, authorization)
        if shutil.disk_usage(root).free < MIN_FREE_BYTES:
            raise HTTPException(status.HTTP_507_INSUFFICIENT_STORAGE, "inbox full")
        used = sum(p.stat().st_size for p in path.glob("*.zip") if p.name != f"{quarter}.zip")
        data = bytearray()
        async for chunk in request.stream():
            data.extend(chunk)
            if len(data) > MAX_DATASET_BYTES or used + len(data) > MAX_PARTICIPANT_BYTES:
                raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "dataset too large")
        try:
            with zipfile.ZipFile(io.BytesIO(bytes(data))) as archive:
                names = set(archive.namelist())
                unpacked = sum(info.file_size for info in archive.infolist())
        except zipfile.BadZipFile as e:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "not a zip") from e
        if unpacked > MAX_UNPACKED_BYTES:
            raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "dataset too large")
        if not names <= ALLOWED_FILES or "meta.json" not in names:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "unexpected files")
        target = path / f"{quarter}.zip"
        partial = target.with_suffix(".part")
        partial.write_bytes(data)
        partial.replace(target)

    @app.delete("/v1/participants/{participant_id}", status_code=204)
    async def delete(
        participant_id: uuid.UUID, authorization: Annotated[str | None, Header()] = None
    ) -> None:
        path = authorise(participant_id, authorization)
        shutil.rmtree(path)
        with (root / "deletions.log").open("a") as log:
            log.write(f"{participant_id}\t{datetime.now(UTC).isoformat(timespec='seconds')}\n")

    return app
