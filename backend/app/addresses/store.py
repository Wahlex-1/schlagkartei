"""The names and who may change them, in one SQLite file (ADR-101).

Only hashes of the claim codes and tokens are stored. A reservation from the website
holds a name for a week until the farm's server takes it with the claim code.
"""

import hashlib
import sqlite3
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path

SCHEMA = """
CREATE TABLE IF NOT EXISTS names (
    name TEXT PRIMARY KEY,
    key TEXT NOT NULL UNIQUE,
    state TEXT NOT NULL CHECK (state IN ('reserved', 'active', 'blocked')),
    claim_hash TEXT,
    token_hash TEXT,
    reserved_until TEXT,
    ipv4 TEXT,
    ipv6 TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
)
"""


def digest(secret: str) -> str:
    return hashlib.sha256(secret.encode()).hexdigest()


@dataclass
class Entry:
    name: str
    key: str
    state: str
    claim_hash: str | None
    token_hash: str | None
    reserved_until: datetime | None
    ipv4: str | None
    ipv6: str | None
    created_at: datetime
    updated_at: datetime


def _time(value: str | None) -> datetime | None:
    return datetime.fromisoformat(value) if value else None


class Store:
    def __init__(self, path: str) -> None:
        if path != ":memory:":
            Path(path).parent.mkdir(parents=True, exist_ok=True)
        self._db = sqlite3.connect(path, isolation_level=None, check_same_thread=False)
        self._db.row_factory = sqlite3.Row
        self._db.execute("PRAGMA journal_mode=WAL")
        self._db.execute(SCHEMA)

    def by_key(self, key: str) -> Entry | None:
        row = self._db.execute("SELECT * FROM names WHERE key = ?", (key,)).fetchone()
        if row is None:
            return None
        return Entry(
            name=row["name"],
            key=row["key"],
            state=row["state"],
            claim_hash=row["claim_hash"],
            token_hash=row["token_hash"],
            reserved_until=_time(row["reserved_until"]),
            ipv4=row["ipv4"],
            ipv6=row["ipv6"],
            created_at=datetime.fromisoformat(row["created_at"]),
            updated_at=datetime.fromisoformat(row["updated_at"]),
        )

    def all(self) -> list[Entry]:
        keys = [r["key"] for r in self._db.execute("SELECT key FROM names ORDER BY name")]
        return [e for k in keys if (e := self.by_key(k)) is not None]

    def count(self) -> int:
        return int(self._db.execute("SELECT count(*) FROM names").fetchone()[0])

    def drop_expired(self, now: datetime) -> None:
        self._db.execute(
            "DELETE FROM names WHERE state = 'reserved' AND reserved_until <= ?",
            (now.isoformat(),),
        )

    def put(self, entry: Entry) -> None:
        """Insert or replace by key; the name may change spelling (weingutmueller)."""
        self._db.execute("BEGIN IMMEDIATE")
        try:
            self._db.execute("DELETE FROM names WHERE key = ?", (entry.key,))
            self._db.execute(
                "INSERT INTO names VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                (
                    entry.name,
                    entry.key,
                    entry.state,
                    entry.claim_hash,
                    entry.token_hash,
                    entry.reserved_until.isoformat() if entry.reserved_until else None,
                    entry.ipv4,
                    entry.ipv6,
                    entry.created_at.isoformat(),
                    entry.updated_at.isoformat(),
                ),
            )
            self._db.execute("COMMIT")
        except BaseException:
            self._db.execute("ROLLBACK")
            raise

    def delete(self, key: str) -> None:
        self._db.execute("DELETE FROM names WHERE key = ?", (key,))


def now() -> datetime:
    return datetime.now(UTC)
