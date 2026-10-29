"""Declarative base and common columns (docs/SPEC.md §4).

Every synced table gets `id`, `created_at` and `server_seq`. Master data adds
`updated_at`, `version` and `active`; movement data adds `created_by`,
`device_id`, `corrects_id` and `is_reversal`.
"""

import uuid
from datetime import datetime
from enum import StrEnum

from sqlalchemy import (
    BigInteger,
    DateTime,
    Enum,
    ForeignKey,
    MetaData,
    Sequence,
    event,
    func,
    text,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, declared_attr, mapped_column

from app.ids import uuid7

NAMING_CONVENTION = {
    "ix": "ix_%(column_0_label)s",
    "uq": "uq_%(table_name)s_%(column_0_name)s",
    "ck": "ck_%(table_name)s_%(constraint_name)s",
    "fk": "fk_%(table_name)s_%(column_0_name)s_%(referred_table_name)s",
    "pk": "pk_%(table_name)s",
}

# Key for pg_advisory_xact_lock that serialises all writes assigning server_seq (ADR-016).
SERVER_SEQ_LOCK_KEY = 0x5C4A_0001


class Base(DeclarativeBase):
    metadata = MetaData(naming_convention=NAMING_CONVENTION)
    type_annotation_map = {datetime: DateTime(timezone=True)}  # noqa: RUF012  # SQLAlchemy API


# One global sequence for all synced tables; created in the initial migration.
server_seq = Sequence("server_seq", metadata=Base.metadata)


def str_enum(enum: type[StrEnum], name: str) -> Enum:
    """Enum stored as text with a CHECK constraint, so new values need no type migration."""
    return Enum(
        enum,
        name=name,
        native_enum=False,
        create_constraint=True,
        values_callable=lambda e: [m.value for m in e],
    )


class SyncedMixin:
    # Clients send their own UUIDv7; the default only covers rows created on the server.
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    server_seq: Mapped[int] = mapped_column(
        BigInteger,
        server_default=server_seq.next_value(),
        unique=True,
    )


class MasterDataMixin(SyncedMixin):
    updated_at: Mapped[datetime] = mapped_column(server_default=func.now(), onupdate=func.now())
    version: Mapped[int] = mapped_column(server_default=text("1"), onupdate=text("version + 1"))
    active: Mapped[bool] = mapped_column(server_default=text("true"))

    # A changed master data row must be pulled again, so it gets a new server_seq.
    server_seq: Mapped[int] = mapped_column(
        BigInteger,
        server_default=server_seq.next_value(),
        onupdate=server_seq.next_value(),
        unique=True,
    )


class MovementMixin(SyncedMixin):
    is_reversal: Mapped[bool] = mapped_column(server_default=text("false"))

    @declared_attr
    def created_by(cls) -> Mapped[uuid.UUID]:
        return mapped_column(ForeignKey("users.id"))

    @declared_attr
    def device_id(cls) -> Mapped[uuid.UUID | None]:
        return mapped_column(ForeignKey("devices.id"))

    @declared_attr
    def corrects_id(cls) -> Mapped[uuid.UUID | None]:
        return mapped_column(ForeignKey(f"{cls.__tablename__}.id"))  # type: ignore[attr-defined]


@event.listens_for(Session, "before_flush")
def _lock_server_seq(session: Session, *_: object) -> None:
    """Serialise transactions that assign server_seq, so commit order equals seq order.

    Without this a client could pull seq 6 while seq 5 is still uncommitted and
    then skip 5 forever (ADR-016). Writes via raw SQL must take the lock themselves.
    """
    if session.info.get("server_seq_locked"):
        return
    if any(isinstance(obj, SyncedMixin) for obj in (*session.new, *session.dirty)):
        session.execute(text("SELECT pg_advisory_xact_lock(:key)"), {"key": SERVER_SEQ_LOCK_KEY})
        session.info["server_seq_locked"] = True


@event.listens_for(Session, "after_transaction_end")
def _reset_server_seq_lock(session: Session, transaction: object) -> None:
    session.info.pop("server_seq_locked", None)
