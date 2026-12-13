"""KI-Assistent (ADR-095): provider, encrypted API key and the usage per request.

Server-only: neither table is synced to the devices, so the API key never leaves
the server except towards the chosen provider.
"""

import uuid
from datetime import datetime
from enum import StrEnum

from sqlalchemy import ForeignKey, Integer, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column

from app.ids import uuid7
from app.models.base import Base, str_enum


class AssistantProvider(StrEnum):
    anthropic = "anthropic"
    openai = "openai"


class AssistantConfig(Base):
    """The farm's one configuration; no row while nothing is set up."""

    __tablename__ = "assistant_config"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    provider: Mapped[AssistantProvider] = mapped_column(str_enum(AssistantProvider, "provider"))
    model: Mapped[str] = mapped_column(String(100))
    # Fernet token of the API key (app.assistant.secrets); null = no key entered.
    api_key_encrypted: Mapped[str | None] = mapped_column(Text)
    # Last four characters, shown instead of the key.
    api_key_hint: Mapped[str | None] = mapped_column(String(8))
    allow_staff: Mapped[bool] = mapped_column(default=True)
    allow_seasonal: Mapped[bool] = mapped_column(default=False)
    monthly_limit: Mapped[int] = mapped_column(Integer, default=500)
    # Notice on the data transfer, confirmed for this provider (version of its text).
    consent_version: Mapped[str | None] = mapped_column(String(32))
    consent_provider: Mapped[AssistantProvider | None] = mapped_column(
        str_enum(AssistantProvider, "consent_provider")
    )
    consented_at: Mapped[datetime | None]
    consented_by: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    updated_at: Mapped[datetime] = mapped_column(server_default=func.now(), onupdate=func.now())


class AssistantUsage(Base):
    """One request to the assistant; never its content (ADR-095)."""

    __tablename__ = "assistant_usage"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    at: Mapped[datetime] = mapped_column(index=True)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    provider: Mapped[AssistantProvider] = mapped_column(str_enum(AssistantProvider, "provider"))
    model: Mapped[str] = mapped_column(String(100))
    input_tokens: Mapped[int] = mapped_column(Integer, default=0)
    output_tokens: Mapped[int] = mapped_column(Integer, default=0)
    # Model calls within the request, tool rounds included.
    calls: Mapped[int] = mapped_column(Integer, default=1)
    # Null on success, otherwise the error code shown to the person.
    error: Mapped[str | None] = mapped_column(String(64))
