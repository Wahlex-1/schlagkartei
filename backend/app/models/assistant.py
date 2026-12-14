"""KI-Assistent (ADR-095): provider, encrypted API key and the usage per request.

Server-only: neither table is synced to the devices, so the API key never leaves
the server except towards the chosen provider.
"""

import uuid
from datetime import datetime
from enum import StrEnum
from typing import Any

from sqlalchemy import ForeignKey, Integer, String, Text, false, func
from sqlalchemy.dialects.postgresql import JSONB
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
    # Connector for Claude and ChatGPT (ADR-098): people connect their own subscription.
    mcp_enabled: Mapped[bool] = mapped_column(default=False, server_default=false())
    mcp_consent_version: Mapped[str | None] = mapped_column(String(32))
    mcp_consented_at: Mapped[datetime | None]
    mcp_consented_by: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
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


class McpClient(Base):
    """An OAuth client that registered itself, e.g. Claude or ChatGPT (ADR-098)."""

    __tablename__ = "mcp_clients"

    client_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    # OAuthClientInformationFull as JSON (redirect URIs, name, secret if any).
    info: Mapped[dict[str, Any]] = mapped_column(JSONB)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())


class McpAuthRequest(Base):
    """A connection waiting for the person to confirm its code in the app (10 minutes)."""

    __tablename__ = "mcp_auth_requests"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    # SHA-256 of the secret in the URL of the waiting page.
    secret_hash: Mapped[str] = mapped_column(String(64), unique=True)
    # Shown on the waiting page and typed into the app.
    user_code: Mapped[str] = mapped_column(String(16), index=True)
    client_id: Mapped[str] = mapped_column(ForeignKey("mcp_clients.client_id"))
    # AuthorizationParams of the request (redirect URI, PKCE challenge, state, …).
    params: Mapped[dict[str, Any]] = mapped_column(JSONB)
    created_at: Mapped[datetime]
    expires_at: Mapped[datetime]
    # Set when someone confirmed (approved) or refused the code in the app.
    decided_by: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    approved: Mapped[bool | None]


class McpGrant(Base):
    """One connection of a person to Claude or ChatGPT; revoked connections stay listed."""

    __tablename__ = "mcp_grants"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    client_id: Mapped[str] = mapped_column(ForeignKey("mcp_clients.client_id"))
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    client_name: Mapped[str] = mapped_column(String(200))
    created_at: Mapped[datetime]
    last_used_at: Mapped[datetime | None]
    revoked_at: Mapped[datetime | None]


class McpToken(Base):
    """Authorization code, access or refresh token of a connection; only its hash is kept."""

    __tablename__ = "mcp_tokens"

    token_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    kind: Mapped[str] = mapped_column(String(16))  # code | access | refresh
    grant_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("mcp_grants.id", ondelete="CASCADE"), index=True
    )
    expires_at: Mapped[datetime]
    # For codes: PKCE challenge, redirect URI, scopes and resource of the request.
    data: Mapped[dict[str, Any]] = mapped_column(JSONB, default=dict)
